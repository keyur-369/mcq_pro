import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:mcq_test_app/core/services/reaction_diagram_service.dart';
import 'package:mcq_test_app/core/utils/scientific_formatter.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfExtractionResult {
  final List<Question> questions;
  final List<Uint8List> pageImages;
  const PdfExtractionResult({
    required this.questions,
    required this.pageImages,
  });
}

/// Represents a distinct concept in the Layer 1 concept outline.
class ConceptItem {
  final int id;
  final String concept;

  const ConceptItem({required this.id, required this.concept});

  factory ConceptItem.fromMap(Map<String, dynamic> map) {
    return ConceptItem(
      id: (map['id'] is num)
          ? (map['id'] as num).toInt()
          : int.tryParse(map['id']?.toString() ?? '0') ?? 0,
      concept: (map['concept'] ?? map['description'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toMap() => {'id': id, 'concept': concept};
}

class AiGeneratorService {
  static const int _batchSize = 10;
  static const int _maxRetries = 2;

  int _estimatedTokensUsed = 0;
  int get estimatedTokensUsed => _estimatedTokensUsed;
  void resetTokenCount() => _estimatedTokensUsed = 0;

  /// Determines whether to route calls to OpenAI or Google Gemini.
  /// Keys starting with 'AIza' are strictly Google Gemini keys.
  /// Keys starting with 'sk-' are strictly OpenAI keys.
  static bool shouldUseOpenAi({
    required String apiKey,
    required String modelName,
  }) {
    final cleanKey = apiKey.trim();
    if (cleanKey.startsWith('AIza')) {
      return false; // Strictly Google Gemini
    }
    if (cleanKey.startsWith('sk-')) {
      return true; // Strictly OpenAI
    }
    if (modelName.toLowerCase().contains('gemini')) {
      return false; // Gemini model selected
    }
    return modelName.toLowerCase().startsWith('gpt');
  }

  Future<bool> verifyApiKey(
    String apiKey, {
    String modelName = 'gemini-2.5-flash',
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) return false;

    if (shouldUseOpenAi(apiKey: cleanKey, modelName: modelName)) {
      try {
        final url = Uri.parse('https://api.openai.com/v1/models');
        final res = await http
            .get(url, headers: {'Authorization': 'Bearer $cleanKey'})
            .timeout(const Duration(seconds: 10));
        return res.statusCode == 200;
      } catch (_) {
        return false;
      }
    }

    final geminiModel = modelName.toLowerCase().contains('gemini')
        ? modelName
        : 'gemini-2.5-flash';
    for (final candidate in _modelFallbackChain(geminiModel)) {
      try {
        final model = GenerativeModel(model: candidate, apiKey: cleanKey);
        final response = await model
            .generateContent([Content.text('Hi')])
            .timeout(const Duration(seconds: 10));
        if (response.text != null && response.text!.isNotEmpty) {
          return true;
        }
      } catch (e) {
        if (!_shouldTryNextModel(e)) {
          return false;
        }
      }
    }
    return false;
  }

  // ── Error Helpers ──────────────────────────────────────────────────────────

  bool _isModelNotAvailableError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('not found') ||
        msg.contains('404') ||
        msg.contains('unsupported') ||
        msg.contains('is not found');
  }

  bool _isQuotaOrRateLimitError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('quota exceeded') ||
        msg.contains('rate limit') ||
        msg.contains('resource_exhausted') ||
        msg.contains('429');
  }

  bool _isTransientError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('503') ||
        msg.contains('unavailable') ||
        msg.contains('500') ||
        msg.contains('internal') ||
        msg.contains('overloaded');
  }

  bool _shouldTryNextModel(Object error) =>
      _isModelNotAvailableError(error) ||
      _isQuotaOrRateLimitError(error) ||
      _isTransientError(error);

  List<String> _modelFallbackChain(String preferred) => <String>[
    preferred,
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
  ].toSet().toList();

  // ── JSON Helpers ───────────────────────────────────────────────────────────

  static dynamic decodeJsonObjectOrArray(String raw) {
    var text = raw.trim();
    text = text.replaceAll(
      RegExp(r'^```(?:json)?\s*', caseSensitive: false),
      '',
    );
    text = text.replaceAll(RegExp(r'\s*```$'), '').trim();

    try {
      return jsonDecode(text);
    } catch (_) {
      final sArr = text.indexOf('['), eArr = text.lastIndexOf(']');
      final sObj = text.indexOf('{'), eObj = text.lastIndexOf('}');
      if (sObj != -1 && eObj > sObj && (sArr == -1 || sObj < sArr)) {
        try {
          return jsonDecode(text.substring(sObj, eObj + 1));
        } catch (_) {}
      }
      if (sArr != -1 && eArr > sArr) {
        try {
          return jsonDecode(text.substring(sArr, eArr + 1));
        } catch (_) {}
      }
    }
    throw const FormatException('AI model did not return valid JSON.');
  }

  List<dynamic> _decodeQuestionsJson(String raw) {
    final decoded = decodeJsonObjectOrArray(raw);
    if (decoded is List) return decoded;
    if (decoded is Map) {
      if (decoded['questions'] is List) {
        return decoded['questions'] as List;
      }
      return [decoded];
    }
    throw const FormatException(
      'Expected a JSON array or object with a "questions" key.',
    );
  }

  // ── Text Helpers & Normalization (Language-Safe) ────────────────────────────

  String _compactText(String input) => input
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  List<String> _splitTextIntoChunks(String text, int batchCount) {
    if (batchCount <= 1) return [text];
    final chunkSize = (text.length / batchCount).ceil();
    final chunks = <String>[];
    for (int i = 0; i < batchCount; i++) {
      final start = i * chunkSize;
      if (start >= text.length) break;
      chunks.add(
        text.substring(start, (start + chunkSize).clamp(0, text.length)),
      );
    }
    return chunks;
  }

  /// LAYER 3(a): Unicode-safe text normalization.
  /// Converts Latin characters to lowercase, strips question prefixes and punctuation
  /// (including Gujarati danda '।' and double danda '॥'),
  /// while STRICTLY PRESERVING Gujarati letters (\u0A80-\u0AFF), Gujarati digits (\u0AE6-\u0AEF),
  /// Devanagari (\u0900-\u097F), and Latin alphanumeric characters.
  static String normalizeText(String text) {
    if (text.isEmpty) return '';
    var s = text.trim();
    // Lowercase Latin text
    s = s.toLowerCase();
    // Strip leading question labels like "1. ", "Q1: ", "પ્રશ્ન 1: "
    s = s.replaceAll(
      RegExp(
        r'^(?:q\s*\d+[\.\:\)]|\d+[\.\:\)]|પ્રશ્ન\s*\d+[\.\:\)]|प्रश्न\s*\d+[\.\:\)])\s*',
        caseSensitive: false,
      ),
      '',
    );
    // Explicitly remove Gujarati danda (\u0964, \u0965) and abbreviation signs
    s = s.replaceAll(RegExp(r'[\u0964\u0965\u0AF0]'), ' ');
    // Keep letters (Latin, Gujarati U+0A80-U+0AFF, Devanagari U+0900-U+097F), digits, and spaces,
    // removing all punctuation and symbols without stripping non-ASCII characters
    s = s.replaceAll(
      RegExp(r'[^\w\s\u0A80-\u0AFF\u0900-\u097F]+', unicode: true),
      ' ',
    );
    // Collapse multi-spaces
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Backward-compatible alias for question text normalization.
  static String normalizeQuestionText(String text) => normalizeText(text);

  /// Calculates word-overlap Jaccard similarity between two normalized strings.
  static double calculateJaccardSimilarity(String text1, String text2) {
    final words1 = text1.split(' ').where((w) => w.trim().isNotEmpty).toSet();
    final words2 = text2.split(' ').where((w) => w.trim().isNotEmpty).toSet();
    if (words1.isEmpty || words2.isEmpty) return 0.0;

    final intersection = words1.intersection(words2).length;
    final union = words1.union(words2).length;
    if (union == 0) return 0.0;
    return intersection / union;
  }

  /// Cosine similarity calculation between two float embedding vectors.
  static double cosineSimilarity(List<double> v1, List<double> v2) {
    if (v1.length != v2.length || v1.isEmpty) return 0.0;
    double dot = 0.0;
    double norm1 = 0.0;
    double norm2 = 0.0;
    for (int i = 0; i < v1.length; i++) {
      dot += v1[i] * v2[i];
      norm1 += v1[i] * v1[i];
      norm2 += v2[i] * v2[i];
    }
    if (norm1 <= 0.0 || norm2 <= 0.0) return 0.0;
    return dot / (math.sqrt(norm1) * math.sqrt(norm2));
  }

  // ── Gujarati & Unicode Sanitizer ───────────────────────────────────────────

  static String _sanitizeGeneratedText(String input) {
    if (input.isEmpty) return input;
    var s = input
        // Remove replacement / box / dotted-circle characters
        .replaceAll('\uFFFD', '')
        .replaceAll('\u25A1', '')
        .replaceAll('\u25CC', '');
    // Collapse duplicate Gujarati virama (halant)
    s = s.replaceAll(RegExp(r'\u0ACD{2,}'), '\u0ACD');
    // Virama cannot follow a vowel sign (matra), anusvara/visarga, or whitespace
    s = s.replaceAllMapped(
      RegExp(r'([\u0ABE-\u0ACC\u0A81-\u0A83\s])\u0ACD+'),
      (m) => m.group(1)!,
    );
    return s.trim();
  }

  // ── Model → Question ───────────────────────────────────────────────────────

  Question _mapToQuestion(dynamic item, String testId) {
    Map<String, dynamic>? options;
    if (item['options'] is Map) {
      options = Map<String, dynamic>.from(item['options']);
    }
    final qText = _sanitizeGeneratedText(
      (item['question'] ?? item['questionText'] ?? '').toString(),
    );
    final optA = _sanitizeGeneratedText(
      (options?['A'] ?? options?['a'] ?? item['a'] ?? item['optionA'] ?? '')
          .toString(),
    );
    final optB = _sanitizeGeneratedText(
      (options?['B'] ?? options?['b'] ?? item['b'] ?? item['optionB'] ?? '')
          .toString(),
    );
    final optC = _sanitizeGeneratedText(
      (options?['C'] ?? options?['c'] ?? item['c'] ?? item['optionC'] ?? '')
          .toString(),
    );
    final optD = _sanitizeGeneratedText(
      (options?['D'] ?? options?['d'] ?? item['d'] ?? item['optionD'] ?? '')
          .toString(),
    );
    var ans = (item['answer'] ?? item['correctAnswer'] ?? 'A')
        .toString()
        .toUpperCase()
        .trim();
    if (ans.isNotEmpty && (ans.startsWith('(') || ans.endsWith(')'))) {
      ans = ans.replaceAll(RegExp(r'[\(\)]'), '').trim();
    }
    final correctAnswer = (ans.isNotEmpty && 'ABCD'.contains(ans[0]))
        ? ans[0]
        : 'A';
    final expl = _sanitizeGeneratedText(
      (item['explanation'] ?? '').toString(),
    );

    return Question(
      id: '',
      testId: testId,
      questionText: ScientificFormatter.format(qText),
      imageUrl: item['image_url'] ?? item['image'],
      optionA: ScientificFormatter.format(optA),
      optionB: ScientificFormatter.format(optB),
      optionC: ScientificFormatter.format(optC),
      optionD: ScientificFormatter.format(optD),
      correctAnswer: correctAnswer,
      explanation: ScientificFormatter.format(expl),
    );
  }

  // ── LAYER 1: Concept Outline Generator (Always in English) ──────────────────

  Future<List<ConceptItem>> generateConceptOutline({
    required String topic,
    required String level,
    required String difficulty,
    required int count,
    required String apiKey,
    required String modelName,
    List<String> excludedConcepts = const [],
  }) async {
    final cleanKey = apiKey.trim();
    final useOpenAi = shouldUseOpenAi(apiKey: cleanKey, modelName: modelName);

    final excludeClause = excludedConcepts.isEmpty
        ? ''
        : '\nDo NOT include or overlap with any of these already used concepts:\n${excludedConcepts.map((c) => '- $c').join('\n')}';

    final prompt =
        'You are an expert exam setter. Topic: $topic. Level: $level. Difficulty: $difficulty. '
        'Create exactly $count DISTINCT, narrow concepts for an MCQ test. '
        'No two concepts may overlap, be sub-parts of each other, or be rephrasings of each other. '
        'Spread them across the entire syllabus. Write concepts in English.$excludeClause '
        'Return ONLY JSON: {"concepts":[{"id":1,"concept":"..."}]}';

    dynamic rawJson;
    if (useOpenAi) {
      final url = Uri.parse('https://api.openai.com/v1/chat/completions');
      final res = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'Authorization': 'Bearer $cleanKey',
            },
            body: jsonEncode({
              'model': modelName.startsWith('gpt') ? modelName : 'gpt-4o-mini',
              'temperature': 0.8,
              'frequency_penalty': 0.5,
              'presence_penalty': 0.5,
              'response_format': {'type': 'json_object'},
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are an expert exam setter. Return valid JSON only, no extra text, no markdown.',
                },
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 45));

      if (res.statusCode != 200) {
        throw Exception(
          'Concept outline failed (${res.statusCode}): ${utf8.decode(res.bodyBytes)}',
        );
      }

      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded['usage'] != null &&
          decoded['usage']['total_tokens'] != null) {
        _estimatedTokensUsed += (decoded['usage']['total_tokens'] as num)
            .toInt();
      }
      final content = decoded['choices']?[0]?['message']?['content'] ?? '{}';
      rawJson = decodeJsonObjectOrArray(content);
    } else {
      // Gemini
      final geminiModel = modelName.toLowerCase().contains('gemini')
          ? modelName
          : 'gemini-2.5-flash';
      final model = GenerativeModel(
        model: geminiModel,
        apiKey: cleanKey,
        systemInstruction: Content.system(
          'You are an expert exam setter. Return valid JSON only, no extra text, no markdown.',
        ),
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          temperature: 0.8,
        ),
      );
      final response = await model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 45));
      rawJson = decodeJsonObjectOrArray(response.text ?? '{}');
    }

    final conceptsList = <ConceptItem>[];
    if (rawJson is Map && rawJson['concepts'] is List) {
      for (final item in rawJson['concepts']) {
        if (item is Map) {
          final c = ConceptItem.fromMap(Map<String, dynamic>.from(item));
          if (c.concept.isNotEmpty) conceptsList.add(c);
        }
      }
    }
    return conceptsList;
  }

  // ── LAYER 3(c): Batch Semantic Embeddings (text-embedding-3-small) ──────────

  Future<List<List<double>>> _getOpenAiEmbeddings({
    required List<String> inputs,
    required String apiKey,
  }) async {
    if (inputs.isEmpty) return [];
    try {
      final url = Uri.parse('https://api.openai.com/v1/embeddings');
      final res = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'model': 'text-embedding-3-small',
              'input': inputs,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode != 200) {
        debugPrint(
          '⚠️ OpenAI Embeddings error (${res.statusCode}): ${res.body}',
        );
        return [];
      }

      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      final data = decoded['data'] as List?;
      if (data == null) return [];

      final results = <List<double>>[];
      for (final item in data) {
        final emb = (item['embedding'] as List)
            .map((n) => (n as num).toDouble())
            .toList();
        results.add(emb);
      }
      return results;
    } catch (e) {
      debugPrint('⚠️ Embeddings API call failed, skipping semantic layer: $e');
      return [];
    }
  }

  // ── API Invocation: OpenAI Chat ─────────────────────────────────────────────

  Future<List<dynamic>> _callOpenAi({
    required String prompt,
    required String apiKey,
    required String modelName,
  }) async {
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    final http.Response response;
    try {
      response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'model': modelName,
              'temperature': 0.8,
              'frequency_penalty': 0.5,
              'presence_penalty': 0.5,
              'response_format': {'type': 'json_object'},
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are an expert exam setter and MCQ writer. Return valid JSON only, no extra text, no markdown.',
                },
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 50));
    } catch (e) {
      if (kIsWeb && e.toString().contains('Failed to fetch')) {
        throw Exception(
          'OpenAI API cannot be called directly from a web browser (CORS/network blocked). Please switch to a Gemini API key on the dashboard or run the app on Android/Windows.',
        );
      }
      rethrow;
    }

    if (response.statusCode != 200) {
      final errBody = utf8.decode(response.bodyBytes);
      throw Exception('OpenAI API error (${response.statusCode}): $errBody');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final choices = decoded['choices'] as List?;
    if (choices == null || choices.isEmpty) {
      throw Exception('No choices returned by OpenAI API.');
    }
    final content = choices[0]['message']?['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw Exception('Empty content returned by OpenAI API.');
    }

    if (decoded['usage'] != null && decoded['usage']['total_tokens'] != null) {
      _estimatedTokensUsed += (decoded['usage']['total_tokens'] as num).toInt();
    }

    return _decodeQuestionsJson(content);
  }

  // ── API Invocation: Gemini ──────────────────────────────────────────────────

  Future<List<dynamic>> _callGemini({
    required String prompt,
    required String apiKey,
    required String modelName,
    List<int>? pdfBytes,
  }) async {
    final fallbacks = _modelFallbackChain(modelName);
    Object? lastError;

    for (final candidateModel in fallbacks) {
      try {
        final model = GenerativeModel(
          model: candidateModel,
          apiKey: apiKey,
          systemInstruction: Content.system(
            'You are an expert exam setter and MCQ writer. Return valid JSON only, no extra text, no markdown.',
          ),
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            temperature: 0.8,
          ),
        );

        final List<Part> parts = [];
        if (pdfBytes != null && pdfBytes.isNotEmpty) {
          parts.add(DataPart('application/pdf', Uint8List.fromList(pdfBytes)));
        }
        parts.add(TextPart(prompt));

        final response = await model
            .generateContent([Content.multi(parts)])
            .timeout(const Duration(seconds: 50));
        final text = response.text;
        if (text == null || text.trim().isEmpty) {
          throw Exception('Empty response from AI model');
        }

        if (response.usageMetadata != null &&
            response.usageMetadata!.totalTokenCount != null) {
          _estimatedTokensUsed += (response.usageMetadata!.totalTokenCount!)
              .toInt();
        }

        return _decodeQuestionsJson(text);
      } catch (e) {
        lastError = e;
        if (_shouldTryNextModel(e) && candidateModel != fallbacks.last) {
          debugPrint('🔁 Switching from $candidateModel to next fallback...');
          continue;
        }
        rethrow;
      }
    }
    throw lastError ?? Exception('Gemini generation failed');
  }

  // ── PUBLIC: Generate from Topic (4-Layer Deduplication Engine) ──────────────

  Future<List<Question>> generateQuestions({
    required String subject,
    required String topic,
    required String level,
    required int count,
    required String testId,
    required String medium,
    required String apiKey,
    List<String>? fallbackApiKeys,
    String? difficulty,
    String modelName = 'gpt-4o',
    void Function(int generatedSoFar)? onProgress,
  }) async {
    const int maxBatchSize = _batchSize; // 10 questions per call
    final int maxAttempts = math.max((count / maxBatchSize).ceil() * 3 + 5, 25);

    final cleanKey = apiKey.trim();
    final keyPool = <String>[
      if (cleanKey.isNotEmpty) cleanKey,
      if (fallbackApiKeys != null)
        ...fallbackApiKeys
            .map((k) => k.trim())
            .where((k) => k.isNotEmpty && k != cleanKey),
    ];
    int keyIdx = 0;
    String currentKey() => keyPool.isNotEmpty ? keyPool[keyIdx] : cleanKey;
    bool isOpenAiKey(String k) =>
        shouldUseOpenAi(apiKey: k, modelName: modelName);

    var useOpenAi = isOpenAiKey(currentKey());

    // LAYER 4: Model Selection
    final isGujarati = medium.trim().toLowerCase() == 'gujarati';
    final activeModel = useOpenAi
        ? (isGujarati
              ? 'gpt-4o'
              : (modelName.startsWith('gpt') ? modelName : 'gpt-4o-mini'))
        : (modelName.toLowerCase().contains('gemini')
              ? modelName
              : 'gemini-2.5-flash');

    // Difficulty mapping
    final String diffStr;
    if (difficulty != null && difficulty.trim().isNotEmpty) {
      diffStr = difficulty.trim();
    } else {
      final lvl = level.toLowerCase();
      if (lvl.contains('jee') ||
          lvl.contains('hard') ||
          lvl.contains('advance')) {
        diffStr = 'Hard';
      } else if (lvl.contains('neet') || lvl.contains('medium')) {
        diffStr = 'Medium';
      } else {
        diffStr = 'Easy';
      }
    }

    // Counters for debug logging per run
    int totalApiCalls = 0;
    int dupExactCount = 0;
    int dupConceptCount = 0;
    int dupSemanticCount = 0;
    int dupJaccardCount = 0;

    // Tracking structures
    final acceptedQuestions = <Question>[];
    final acceptedNormalizedQuestions = <String>[];
    final acceptedNormalizedConceptKeys = <String>{};
    final usedConceptIds = <int>{};
    final acceptedEmbeddings = <List<double>>[];

    // ──────────────────────────────────────────────────────────────────────────
    // LAYER 1: Concept Outline (always in English, for both languages)
    // N + 20% spare concepts
    // ──────────────────────────────────────────────────────────────────────────
    final int initialConceptTarget = count + math.max(5, (count * 0.20).ceil());
    debugPrint(
      '📋 [LAYER 1] Generating $initialConceptTarget distinct concepts in English for topic "$topic"...',
    );

    List<ConceptItem> availableConcepts = [];
    try {
      totalApiCalls++;
      availableConcepts = await generateConceptOutline(
        topic: topic,
        level: level,
        difficulty: diffStr,
        count: initialConceptTarget,
        apiKey: cleanKey,
        modelName: activeModel,
      );
      debugPrint(
        '✅ [LAYER 1] Received ${availableConcepts.length} distinct concepts.',
      );
    } catch (e) {
      debugPrint(
        '⚠️ [LAYER 1] Concept outline call failed: $e. Proceeding with adaptive generation.',
      );
    }

    // Queue of concepts to consume
    final List<ConceptItem> unusedConcepts = List.from(availableConcepts);
    int nextConceptId = availableConcepts.isNotEmpty
        ? availableConcepts.last.id + 1
        : 1;
    int attempt = 0;

    debugPrint(
      '🚀 [LAYER 2] Beginning batch generation | Target: $count | Language: $medium | Model: $activeModel',
    );

    while (acceptedQuestions.length < count && attempt < maxAttempts) {
      attempt++;
      final remaining = count - acceptedQuestions.length;
      final currentBatchSize = math.min(maxBatchSize, remaining);

      // Replenish concepts if spares ran out
      if (unusedConcepts.length < currentBatchSize) {
        debugPrint('🔄 Concepts depleted. Generating spare concepts...');
        try {
          totalApiCalls++;
          final moreConcepts = await generateConceptOutline(
            topic: topic,
            level: level,
            difficulty: diffStr,
            count: math.max(currentBatchSize + 5, 10),
            apiKey: currentKey(),
            modelName: activeModel,
            excludedConcepts: acceptedNormalizedConceptKeys.toList(),
          );
          unusedConcepts.addAll(moreConcepts);
        } catch (_) {
          if (keyPool.length > 1) {
            keyIdx = (keyIdx + 1) % keyPool.length;
            useOpenAi = isOpenAiKey(currentKey());
          }
        }

        // Graceful stop if topic is too narrow
        if (unusedConcepts.isEmpty && acceptedQuestions.isNotEmpty) {
          debugPrint(
            '⚠️ Topic cannot yield more unique concepts. Stopping gracefully.',
          );
          break;
        }
      }

      // Assign exactly 1 unused concept to each question in this batch
      final batchAssignedConcepts = <ConceptItem>[];
      for (int i = 0; i < currentBatchSize; i++) {
        if (unusedConcepts.isNotEmpty) {
          batchAssignedConcepts.add(unusedConcepts.removeAt(0));
        } else {
          batchAssignedConcepts.add(
            ConceptItem(
              id: nextConceptId++,
              concept: 'Concept on $topic - aspect $attempt.$i',
            ),
          );
        }
      }

      final assignedConceptsStr = batchAssignedConcepts
          .map((c) => 'Concept ${c.id}: ${c.concept}')
          .join('\n');

      final previousQuestionsStr = acceptedQuestions.isEmpty
          ? '(If the list is empty, ignore this rule.)'
          : acceptedQuestions
                .asMap()
                .entries
                .map((e) => '${e.key + 1}. ${e.value.questionText}')
                .join('\n');

      final previousConceptKeysStr = acceptedNormalizedConceptKeys.isEmpty
          ? 'None'
          : acceptedNormalizedConceptKeys.join(', ');

      // ────────────────────────────────────────────────────────────────────────
      // LAYER 2: Question prompt template per batch
      // ────────────────────────────────────────────────────────────────────────
      final prompt =
          '''
You are an expert exam setter and MCQ writer. Return valid JSON only.

Topic: $topic
Class/Level: $level
Difficulty: $diffStr
Question language: $medium

LANGUAGE RULES:
- If language is "Gujarati":
  * Write the question, all 4 options, and the explanation in 100% grammatically accurate, GSEB/NCERT textbook-standard Gujarati (Gujarati script, Unicode U+0A80–U+0AFF).
  * Strictly verify Gujarati spelling (જોડણી — hrasva/dirgha િ/ી, ુ/ૂ, anusvara ં, and conjuncts/જોડાક્ષર) so there are ZERO spelling errors.
  * NEVER output broken Unicode, invalid matra+virama sequences (e.g. a vowel sign before ્), replacement boxes (□), or Devanagari/Hindi characters.
  * Do not mix English words unless it is a standard scientific/chemical formula, symbol, or IUPAC name.
- If language is "English": write everything in clear, simple, grammatically correct English.
- Never mix languages inside one question, except standard technical terms.

Write exactly $currentBatchSize MCQs. Write ONE question for EACH of these assigned concepts, and ONLY about that concept:
$assignedConceptsStr

STRICT RULES:
1. Each question tests ONLY its assigned concept. Never combine concepts.
2. NEVER repeat, rephrase or indirectly ask the same fact as any question in this ALREADY USED list (even in a different style, or in the other language):
$previousQuestionsStr
Concept keys already used: $previousConceptKeysStr
3. Within this batch, no two questions may test the same fact. The correct answer of one question must not appear as the answer or main clue of another question.
4. Exactly 4 options (A, B, C, D), exactly ONE correct. Wrong options must be plausible and similar in length. No "All of the above" or "None of the above".
5. Vary the style: definition, application, scenario, "which is NOT correct", calculation, comparison.
6. Distribute correct answers evenly across A, B, C, D.
7. Match difficulty: Easy = recall, Medium = understanding/application, Hard = analysis/multi-step.
8. Facts must be accurate and unambiguous. Add a one-line explanation in the question language.
9. For every question return "concept_key": a short ENGLISH phrase (3 to 8 words) naming the exact fact tested (even for Gujarati questions).

OUTPUT (ONLY this JSON):
{"questions":[{"concept_id":1,"concept_key":"string","question":"string","options":{"A":"string","B":"string","C":"string","D":"string"},"answer":"A","explanation":"string"}]}
The "questions" array must contain exactly $currentBatchSize items.
''';

      List<dynamic>? rawBatchItems;
      int retryCount = 0;
      final int maxBatchTries = math.max(_maxRetries, keyPool.length);
      while (retryCount <= maxBatchTries && rawBatchItems == null) {
        try {
          totalApiCalls++;
          final k = currentKey();
          final callOpenAi = isOpenAiKey(k);
          if (callOpenAi) {
            rawBatchItems = await _callOpenAi(
              prompt: prompt,
              apiKey: k,
              modelName: activeModel,
            );
          } else {
            rawBatchItems = await _callGemini(
              prompt: prompt,
              apiKey: k,
              modelName: activeModel,
            );
          }
        } catch (e) {
          retryCount++;
          debugPrint(
            '⚠️ Batch attempt $attempt (retry $retryCount/$maxBatchTries) failed: $e',
          );
          if (keyPool.length > 1) {
            keyIdx = (keyIdx + 1) % keyPool.length;
            useOpenAi = isOpenAiKey(currentKey());
            debugPrint('🔁 Rotating to fallback API key #$keyIdx');
          }
          if (retryCount > maxBatchTries) {
            if (acceptedQuestions.isEmpty) {
              throw 'AI question generation failed after retries: $e';
            } else {
              break;
            }
          }
          await Future.delayed(Duration(milliseconds: 500 * retryCount));
        }
      }

      if (rawBatchItems == null || rawBatchItems.isEmpty) continue;

      // ────────────────────────────────────────────────────────────────────────
      // LAYER 3: Duplicate detection in code
      // ────────────────────────────────────────────────────────────────────────

      // Step A: Parse candidate questions and collect texts for semantic embeddings
      final candidateQuestions = <Question>[];
      final candidateConceptIds = <int>[];
      final candidateConceptKeys = <String>[];
      final candidateEmbedTexts = <String>[];
      final candidateRawItems = <dynamic>[];

      for (final item in rawBatchItems) {
        if (acceptedQuestions.length + candidateQuestions.length >= count)
          break;
        final q = _mapToQuestion(item, testId);
        if (q.questionText.trim().isEmpty) continue;

        final rawConceptId = item['concept_id'];
        final conceptId = (rawConceptId is num)
            ? rawConceptId.toInt()
            : int.tryParse(rawConceptId?.toString() ?? '0') ?? 0;
        final rawConceptKey = (item['concept_key'] ?? '').toString().trim();
        final normConceptKey = normalizeText(rawConceptKey);
        final normQText = normalizeText(q.questionText);

        // Check 3(a): Exact match
        if (normQText.isEmpty ||
            acceptedNormalizedQuestions.contains(normQText)) {
          dupExactCount++;
          debugPrint(
            '🧹 [LAYER 3a - Exact Match Discarded] "${q.questionText}"',
          );
          continue;
        }

        // Check 3(b): Same concept_id or concept_key
        if ((conceptId > 0 && usedConceptIds.contains(conceptId)) ||
            (normConceptKey.isNotEmpty &&
                acceptedNormalizedConceptKeys.contains(normConceptKey))) {
          dupConceptCount++;
          debugPrint(
            '🧹 [LAYER 3b - Duplicate Concept Discarded] Key: "$rawConceptKey"',
          );
          continue;
        }

        // Check 3(d): Word-overlap (Jaccard) above 0.8
        bool jaccardDup = false;
        for (final existingNorm in acceptedNormalizedQuestions) {
          if (calculateJaccardSimilarity(normQText, existingNorm) >= 0.80) {
            jaccardDup = true;
            break;
          }
        }
        if (jaccardDup) {
          dupJaccardCount++;
          debugPrint(
            '🧹 [LAYER 3d - Jaccard Overlap Discarded] "${q.questionText}"',
          );
          continue;
        }

        // Passed preliminary filters -> eligible for semantic embedding check
        candidateQuestions.add(q);
        candidateConceptIds.add(conceptId);
        candidateConceptKeys.add(normConceptKey);
        candidateRawItems.add(item);

        // Input for embedding: "question + correct answer text"
        final correctAnsText = q.correctAnswer == 'A'
            ? q.optionA
            : (q.correctAnswer == 'B'
                  ? q.optionB
                  : (q.correctAnswer == 'C' ? q.optionC : q.optionD));
        candidateEmbedTexts.add('${q.questionText} $correctAnsText');
      }

      // Step B: LAYER 3(c) Semantic Similarity via text-embedding-3-small
      List<List<double>> newEmbeddings = [];
      if (useOpenAi &&
          candidateEmbedTexts.isNotEmpty &&
          acceptedEmbeddings.isNotEmpty) {
        totalApiCalls++;
        newEmbeddings = await _getOpenAiEmbeddings(
          inputs: candidateEmbedTexts,
          apiKey: cleanKey,
        );
      }

      // Step C: Filter candidates by semantic similarity and accept
      for (int i = 0; i < candidateQuestions.length; i++) {
        if (acceptedQuestions.length >= count) break;
        final q = candidateQuestions[i];
        final normQText = normalizeText(q.questionText);
        final normCKey = candidateConceptKeys[i];
        final cId = candidateConceptIds[i];

        bool semanticDup = false;
        if (i < newEmbeddings.length && newEmbeddings[i].isNotEmpty) {
          final candEmb = newEmbeddings[i];
          for (final existingEmb in acceptedEmbeddings) {
            final sim = cosineSimilarity(candEmb, existingEmb);
            if (sim >= 0.85) {
              semanticDup = true;
              dupSemanticCount++;
              debugPrint(
                '🧹 [LAYER 3c - Semantic Duplicate Discarded (Cosine: ${sim.toStringAsFixed(2)})] "${q.questionText}"',
              );
              break;
            }
          }
        }

        if (semanticDup) continue;

        // Auto-generate chemical diagram if applicable
        Question finalQ = q;
        if (finalQ.imageUrl == null || finalQ.imageUrl!.isEmpty) {
          try {
            final rawItem = candidateRawItems[i];
            final reactionScheme =
                rawItem['reaction_scheme']?.toString() ??
                rawItem['diagram_scheme']?.toString() ??
                rawItem['reaction']?.toString();
            final textToParse =
                (reactionScheme != null && reactionScheme.trim().isNotEmpty)
                ? '$reactionScheme\n${finalQ.questionText}'
                : finalQ.questionText;
            final autoDiagram =
                await ReactionDiagramService.autoGenerateDiagramForQuestion(
                  textToParse,
                  finalQ.explanation,
                );
            if (autoDiagram != null) {
              finalQ = finalQ.copyWith(imageUrl: autoDiagram);
            }
          } catch (_) {}
        }

        acceptedQuestions.add(finalQ);
        acceptedNormalizedQuestions.add(normQText);
        if (normCKey.isNotEmpty) acceptedNormalizedConceptKeys.add(normCKey);
        if (cId > 0) usedConceptIds.add(cId);
        if (i < newEmbeddings.length && newEmbeddings[i].isNotEmpty) {
          acceptedEmbeddings.add(newEmbeddings[i]);
        }

        onProgress?.call(acceptedQuestions.length);
      }
    }

    // Comprehensive debug log per run
    debugPrint(
      '═══════════════════════════════════════════════════════════════',
    );
    debugPrint('📊 [MCQ Generation Report]');
    debugPrint('   Language: $medium (${isGujarati ? "Gujarati" : "English"})');
    debugPrint('   Model: $activeModel');
    debugPrint(
      '   Target Requested: $count | Final Accepted: ${acceptedQuestions.length}',
    );
    debugPrint('   Total API Calls: $totalApiCalls (Attempts: $attempt)');
    debugPrint('   Duplicates Removed by Layer:');
    debugPrint('     • Layer 3(a) Exact match: $dupExactCount');
    debugPrint('     • Layer 3(b) Duplicate concept: $dupConceptCount');
    debugPrint(
      '     • Layer 3(c) Semantic similarity (>0.85): $dupSemanticCount',
    );
    debugPrint(
      '     • Layer 3(d) Jaccard token overlap (>0.80): $dupJaccardCount',
    );
    debugPrint(
      '     • Total Discarded: ${dupExactCount + dupConceptCount + dupSemanticCount + dupJaccardCount}',
    );
    debugPrint(
      '═══════════════════════════════════════════════════════════════',
    );

    if (acceptedQuestions.length < count && acceptedQuestions.isNotEmpty) {
      debugPrint(
        'ℹ️ Topic yield: generated ${acceptedQuestions.length} unique questions.',
      );
    }

    return acceptedQuestions;
  }

  // ── PUBLIC: Generate from PDF ──────────────────────────────────────────────

  Future<List<Question>> generateQuestionsFromPdf({
    required String subject,
    required String topic,
    required String level,
    required int count,
    required String testId,
    required String medium,
    required List<int> pdfBytes,
    required String apiKey,
    String? difficulty,
    String modelName = 'gpt-4o',
    void Function(int generatedSoFar)? onProgress,
  }) async {
    const int maxBatchSize = _batchSize;
    final int maxAttempts = math.max((count / maxBatchSize).ceil() * 3 + 5, 25);

    String extractedText = '';
    try {
      final PdfDocument document = PdfDocument(inputBytes: pdfBytes);
      extractedText = PdfTextExtractor(document).extractText();
      document.dispose();
    } catch (e) {
      debugPrint('PDF text extractor note: $e');
    }

    final isTextEmpty = extractedText.trim().isEmpty;
    final compactedText = _compactText(extractedText);
    final textChunks = isTextEmpty
        ? ['']
        : _splitTextIntoChunks(compactedText, (count / maxBatchSize).ceil());
    final hintLine = topic.trim().isEmpty ? '' : '\nTopic hint: "$topic"';

    final cleanKey = apiKey.trim();
    final useOpenAi = shouldUseOpenAi(apiKey: cleanKey, modelName: modelName);
    final isGujarati = medium.trim().toLowerCase() == 'gujarati';
    final activeModel = useOpenAi
        ? (isGujarati
              ? 'gpt-4o'
              : (modelName.startsWith('gpt') ? modelName : 'gpt-4o-mini'))
        : (modelName.toLowerCase().contains('gemini')
              ? modelName
              : 'gemini-2.5-flash');

    final acceptedQuestions = <Question>[];
    final seenNormalizedSet = <String>{};
    final seenNormalizedList = <String>[];
    int duplicatesRemovedCount = 0;
    int attempt = 0;

    debugPrint(
      '📄 [PDF MCQ Generation Started] Target: $count | Chars: ${compactedText.length} | Model: $activeModel',
    );

    while (acceptedQuestions.length < count && attempt < maxAttempts) {
      attempt++;
      final remaining = count - acceptedQuestions.length;
      final currentBatchSize = remaining > maxBatchSize
          ? maxBatchSize
          : remaining;
      final pdfChunk = textChunks[(attempt - 1) % textChunks.length];

      final String previousQuestionsStr;
      if (acceptedQuestions.isEmpty) {
        previousQuestionsStr = '(If the list is empty, ignore this rule.)';
      } else {
        previousQuestionsStr = acceptedQuestions
            .asMap()
            .entries
            .map((e) => '${e.key + 1}. ${e.value.questionText}')
            .join('\n');
      }

      final prompt =
          '''
Create a multiple-choice test based strictly on the provided content:

Topic: $topic $hintLine
Subject: $subject
Class/Level: $level
Language: $medium
Number of questions to generate now: $currentBatchSize

LANGUAGE RULES:
- If language is "Gujarati":
  * Write in 100% grammatically accurate, GSEB/NCERT textbook-standard Gujarati (Unicode U+0A80–U+0AFF) with zero spelling (જોડણી / જોડાક્ષર) mistakes.
  * NEVER output broken Unicode, invalid matra+virama sequences, replacement boxes (□), or Devanagari/Hindi characters.
- If language is "English": write in clear, simple English.

PDF Content Chunk:
$pdfChunk

STEP 1 (do silently, do not output):
Plan $currentBatchSize completely different subtopics/concepts from the provided content.

STEP 2: Write the questions using these STRICT RULES:
1. UNIQUENESS: Every question must test a different concept. Never repeat or rephrase facts.
2. ALREADY USED: Do NOT repeat or paraphrase any question from this list:
$previousQuestionsStr
(If the list is empty, ignore this rule.)
3. Each question has exactly 4 options labeled A, B, C, D, with exactly ONE correct answer.
4. Wrong options must be plausible and similar in length and style to the correct one.
5. Distribute correct answers evenly across A, B, C, D.
6. Add a short one-line explanation for the correct answer.

OUTPUT FORMAT (return ONLY this JSON object):
{"questions":[{"subtopic":"string","question":"string","options":{"A":"string","B":"string","C":"string","D":"string"},"answer":"A","explanation":"string"}]}

The "questions" array must contain exactly $currentBatchSize items.
''';

      List<dynamic>? batchData;
      int retryCount = 0;
      while (retryCount <= _maxRetries && batchData == null) {
        try {
          if (useOpenAi) {
            batchData = await _callOpenAi(
              prompt: prompt,
              apiKey: cleanKey,
              modelName: activeModel,
            );
          } else {
            batchData = await _callGemini(
              prompt: prompt,
              apiKey: cleanKey,
              modelName: activeModel,
              pdfBytes: pdfBytes.length <= 15 * 1024 * 1024 ? pdfBytes : null,
            );
          }
        } catch (e) {
          retryCount++;
          debugPrint(
            '⚠️ PDF batch attempt $attempt (retry $retryCount/$_maxRetries) failed: $e',
          );
          if (retryCount > _maxRetries) {
            if (acceptedQuestions.isEmpty) {
              throw 'AI generation from PDF failed after retries: $e';
            } else {
              break;
            }
          }
          await Future.delayed(Duration(milliseconds: 500 * retryCount));
        }
      }

      if (batchData == null || batchData.isEmpty) continue;

      for (final item in batchData) {
        if (acceptedQuestions.length >= count) break;
        final q = _mapToQuestion(item, testId);
        if (q.questionText.trim().isEmpty) continue;

        final normalized = normalizeText(q.questionText);
        if (normalized.isEmpty || seenNormalizedSet.contains(normalized)) {
          duplicatesRemovedCount++;
          debugPrint(
            '🧹 [PDF MCQ Duplicate Check] Removed duplicate: "${q.questionText}"',
          );
          continue;
        }

        bool jaccardDup = false;
        for (final existing in seenNormalizedList) {
          if (calculateJaccardSimilarity(normalized, existing) >= 0.80) {
            jaccardDup = true;
            break;
          }
        }
        if (jaccardDup) {
          duplicatesRemovedCount++;
          continue;
        }

        Question finalQ = q;
        if (finalQ.imageUrl == null || finalQ.imageUrl!.isEmpty) {
          try {
            final reactionScheme =
                item['reaction_scheme']?.toString() ??
                item['diagram_scheme']?.toString() ??
                item['reaction']?.toString();
            final textToParse =
                (reactionScheme != null && reactionScheme.trim().isNotEmpty)
                ? '$reactionScheme\n${finalQ.questionText}'
                : finalQ.questionText;
            final autoDiagram =
                await ReactionDiagramService.autoGenerateDiagramForQuestion(
                  textToParse,
                  finalQ.explanation,
                );
            if (autoDiagram != null) {
              finalQ = finalQ.copyWith(imageUrl: autoDiagram);
            }
          } catch (_) {}
        }

        acceptedQuestions.add(finalQ);
        seenNormalizedSet.add(normalized);
        seenNormalizedList.add(normalized);
        onProgress?.call(acceptedQuestions.length);
      }
    }

    debugPrint(
      '📊 [PDF Generation Summary] Requested: $count | Accepted: ${acceptedQuestions.length} | Duplicates removed: $duplicatesRemovedCount | Total attempts: $attempt',
    );

    return acceptedQuestions;
  }

  // ── PUBLIC: Extract Exact Same-to-Same MCQs + Cropped Diagrams from PDF ────

  Future<PdfExtractionResult> extractExactMcqsFromPdf({
    required List<int> pdfBytes,
    required String testId,
    required String apiKey,
    List<String>? fallbackApiKeys,
    String modelName = 'gemini-2.5-flash',
    String medium = 'English',
    void Function(int extractedSoFar, int currentPage, int totalPages)?
    onPageProgress,
  }) async {
    final cleanKey = apiKey.trim();
    final keyPool = <String>[
      if (cleanKey.isNotEmpty) cleanKey,
      if (fallbackApiKeys != null)
        ...fallbackApiKeys
            .map((k) => k.trim())
            .where((k) => k.isNotEmpty && k != cleanKey && !k.startsWith('sk-')),
    ];
    if (keyPool.isEmpty) {
      throw 'A Gemini API key is required to extract MCQs from PDF pages.';
    }

    // 1. Rasterize all PDF pages into PNG images (180 DPI for crisp Gujarati matras & math)
    final pageImages = <Uint8List>[];
    await for (final page in Printing.raster(
      Uint8List.fromList(pdfBytes),
      dpi: 180,
    )) {
      pageImages.add(await page.toPng());
    }

    if (pageImages.isEmpty) {
      throw 'Could not render any pages from the uploaded PDF.';
    }

    final totalPages = pageImages.length;
    onPageProgress?.call(0, 0, totalPages);

    final baseModel = modelName.toLowerCase().contains('gemini')
        ? modelName
        : 'gemini-2.5-flash';
    final fallbacks = _modelFallbackChain(baseModel);

    final pageResults =
        List<List<({Question question, int? questionNumber})>>.generate(
          totalPages,
          (_) => [],
        );
    final pageAnswerKeys = List<Map<int, String>>.generate(
      totalPages,
      (_) => {},
    );
    final pageErrors = List<Object?>.filled(totalPages, null);
    int nextPageIdx = 0;
    int completedPages = 0;
    int extractedCountSoFar = 0;

    final prompt =
        '''
# ROLE: Universal PDF-to-MCQ Extraction and Visual Reconstruction Engine
Analyze this PDF page image and extract EVERY MCQ and any Answer Key while preserving ORIGINAL CONTENT, LANGUAGE ($medium / Gujarati / English), MATHEMATICAL STRUCTURE, AND VISUAL ARRANGEMENT. Do NOT simplify, rewrite, translate, or modify questions/options.

RULES:
1. ONE MCQ PER ITEM: Extract EVERY MCQ separately in order with "question_number" (integer, e.g. 75, or null if unnumbered). NEVER merge or combine multiple questions into a single item.
2. SCRIPT FIDELITY: Preserve exact original text, Gujarati Unicode spelling (જોડણી), punctuation, and blank lines (______). If the source text is Gujarati (ગુજરાતી), output ONLY Gujarati Unicode characters (\\u0A80-\\u0AFF) and English/math symbols — NEVER output Devanagari/Hindi characters (हिन्दी) or translate Gujarati words into Hindi.
3. MATHEMATICAL FORMULA PRESERVATION: Represent math expressions in "math" segments using valid LaTeX (\\frac{a}{b}, \\dfrac{a}{b}, \\left(...\\right), x^{2}, H_{2}O, \\sqrt{x}, \\rightarrow, \\text{...}). Never flatten stacked fractions into plain text. Do not put ordinary Gujarati/English sentences inside "math" segments.
4. SEGMENT TYPES: "text", "math", "line_break", "table". Every segment must appear in exact visual order.
5. OPTIONS & CORRECT ANSWER & SOLUTION: Extract every option (A, B, C, D — normalize 1/2/3/4 or અ/બ/ક/ડ to A/B/C/D) preserving its own segments. If the correct answer is explicitly marked on this page (tick, bold, highlight, or answer shown), set "correct_answer" to that "A"-"D". Otherwise, CAREFULLY SOLVE the MCQ yourself and set "correct_answer" to the verified right option ("A", "B", "C", or "D"), and provide a concise step-by-step "explanation" (solution) in $medium!
6. ANSWER KEY: If this page contains an Answer Key / Solutions / ઉત્તરવહી / જવાબ list or table (e.g. at the end of a PDF or bottom of a page), extract EVERY entry into "answer_key": [{"question_number": 1, "answer": "A"}]. Otherwise "answer_key": [].
7. DIAGRAMS: Set "has_diagram": true ONLY if the question has an actual drawn picture, geometry figure, circuit, graph/plot, ray diagram, or 2D chemical bond-line structure that cannot be represented as text/LaTeX, and set "diagram_box": [ymin, xmin, ymax, xmax] (0-1000 normalized, tightly framing ONLY that figure, excluding question/option text). NEVER set "has_diagram": true for plain text, blanks (____), or math fractions. Otherwise "has_diagram": false, "diagram_box": null.

Return ONLY valid JSON (no markdown, no code fences):
{
  "questions": [
    {
      "question_number": 1,
      "question_segments": [
        {"type": "text", "content": "Original text "},
        {"type": "math", "content": "\\\\frac{a}{b}"}
      ],
      "options": [
        {"label": "A", "segments": [{"type": "text", "content": "Option text"}]}
      ],
      "correct_answer": "A",
      "explanation": "Step-by-step solution in $medium",
      "has_diagram": false,
      "diagram_box": null,
      "needs_review": false,
      "review_reason": null
    }
  ],
  "answer_key": [{"question_number": 1, "answer": "A"}]
}
''';

    Future<void> processPage(int pageIdx) async {
      final pagePng = pageImages[pageIdx];
      List<dynamic>? pageItems;
      List<dynamic> pageKeyItems = const [];
      Object? lastErr;

      // Spread initial key across concurrent pages to reduce per-key rate limits
      final startKeyOffset = pageIdx % keyPool.length;
      outer:
      for (int kAttempt = 0; kAttempt < keyPool.length; kAttempt++) {
        final activeKey = keyPool[(startKeyOffset + kAttempt) % keyPool.length];
        for (final candidateModel in fallbacks) {
          try {
            final model = GenerativeModel(
              model: candidateModel,
              apiKey: activeKey,
              systemInstruction: Content.system(
                'You are a Universal PDF-to-MCQ Extraction and Visual Reconstruction Engine. Return valid JSON only.',
              ),
              generationConfig: GenerationConfig(
                responseMimeType: 'application/json',
                temperature: 0.1,
              ),
            );

            final response = await model
                .generateContent([
                  Content.multi([
                    TextPart(prompt),
                    DataPart('image/png', pagePng),
                  ]),
                ])
                .timeout(const Duration(seconds: 60));

            if (response.usageMetadata?.totalTokenCount != null) {
              _estimatedTokensUsed += response.usageMetadata!.totalTokenCount!;
            }

            final text = response.text;
            if (text == null || text.trim().isEmpty) {
              throw Exception('Empty response from Gemini Vision');
            }
            final decoded = decodeJsonObjectOrArray(text);
            if (decoded is Map) {
              pageItems = decoded['questions'] is List
                  ? decoded['questions'] as List
                  : const [];
              pageKeyItems = decoded['answer_key'] is List
                  ? decoded['answer_key'] as List
                  : const [];
            } else if (decoded is List) {
              pageItems = decoded;
            } else {
              throw const FormatException(
                'Expected a JSON object or array for PDF page.',
              );
            }
            break outer;
          } catch (e) {
            lastErr = e;
            if (!_shouldTryNextModel(e)) {
              break; // try next API key
            }
          }
        }
      }

      if (pageItems == null) {
        pageErrors[pageIdx] = lastErr;
        debugPrint('⚠️ Page ${pageIdx + 1} extraction failed: $lastErr');
      } else {
        for (final keyEntry in pageKeyItems) {
          if (keyEntry is! Map) continue;
          final rawNum = keyEntry['question_number'];
          final qNum = rawNum is num
              ? rawNum.toInt()
              : int.tryParse('$rawNum'.trim());
          final rawAns = (keyEntry['answer'] ?? '').toString().trim();
          final normAns = _normalizeOptionLetter(rawAns);
          if (qNum != null && normAns != null) {
            pageAnswerKeys[pageIdx][qNum] = normAns;
          }
        }

        final pageQuestions = <({Question question, int? questionNumber})>[];
        for (final item in pageItems) {
          if (item is! Map) continue;
          final mapped = _mapPdfItemToQuestion(item, testId);
          if (mapped.questionText.trim().isEmpty) continue;

          final rawQNum = item['question_number'];
          int? qNum = rawQNum is num
              ? rawQNum.toInt()
              : int.tryParse('$rawQNum'.trim());
          if (qNum == null) {
            final prefixMatch = RegExp(
              r'^\s*(\d+)[\.\)\-:]',
            ).firstMatch(mapped.questionText);
            if (prefixMatch != null) {
              qNum = int.tryParse(prefixMatch.group(1)!);
            }
          }

          String? croppedDataUri;
          final hasDiagram = item['has_diagram'] == true;
          final rawBox = item['diagram_box'];
          if (hasDiagram && rawBox is List && rawBox.length == 4) {
            final coords = rawBox
                .map(
                  (v) => (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0,
                )
                .toList();
            croppedDataUri = await _cropPngRegion(pagePng, coords);
          }

          pageQuestions.add((
            question: mapped.copyWith(imageUrl: croppedDataUri),
            questionNumber: qNum,
          ));
        }
        pageResults[pageIdx] = pageQuestions;
        extractedCountSoFar += pageQuestions.length;
      }

      completedPages++;
      onPageProgress?.call(extractedCountSoFar, completedPages, totalPages);
    }

    // Process up to 4 pages in parallel for much faster extraction
    final workerCount = math.min(4, totalPages);
    await Future.wait(
      List.generate(workerCount, (_) async {
        while (nextPageIdx < totalPages) {
          final currentIdx = nextPageIdx++;
          await processPage(currentIdx);
        }
      }),
    );

    // Merge all answer keys found anywhere in the PDF (e.g. last pages)
    final answerKeyMap = <int, String>{};
    for (final pageKey in pageAnswerKeys) {
      answerKeyMap.addAll(pageKey);
    }

    final extractedQuestions = <Question>[];
    final seenNormalized = <String>{};
    for (final pageQuestions in pageResults) {
      for (final entry in pageQuestions) {
        final q = entry.question;
        final norm = normalizeText(q.questionText);
        if (norm.isNotEmpty && !seenNormalized.add(norm)) continue;

        final qNum = entry.questionNumber;
        String finalAnswer = q.correctAnswer;
        if (qNum != null && answerKeyMap.containsKey(qNum)) {
          finalAnswer = answerKeyMap[qNum]!;
        } else if (qNum == null &&
            answerKeyMap.containsKey(extractedQuestions.length + 1)) {
          finalAnswer = answerKeyMap[extractedQuestions.length + 1]!;
        }

        extractedQuestions.add(
          finalAnswer == q.correctAnswer
              ? q
              : q.copyWith(correctAnswer: finalAnswer),
        );
      }
    }

    if (extractedQuestions.isEmpty) {
      final firstErr = pageErrors.whereType<Object>().firstOrNull;
      if (firstErr != null) {
        throw firstErr;
      }
    }

    return PdfExtractionResult(
      questions: extractedQuestions,
      pageImages: pageImages,
    );
  }

  /// Maps a segment-based PDF extraction JSON item into a [Question],
  /// preserving `$...$` LaTeX math segments for visual rendering in [FormulaText].
  Question _mapPdfItemToQuestion(Map<dynamic, dynamic> item, String testId) {
    final hasSegments = item['question_segments'] is List;
    if (!hasSegments) {
      return _mapToQuestion(item, testId);
    }

    final qText = _segmentsToText(item['question_segments'] as List);
    String optA = '';
    String optB = '';
    String optC = '';
    String optD = '';

    final rawOpts = item['options'];
    if (rawOpts is List) {
      for (final o in rawOpts) {
        if (o is! Map) continue;
        final rawLabel = (o['label'] ?? '').toString().trim();
        final label = _normalizeOptionLetter(rawLabel) ?? rawLabel.toUpperCase();
        final text = o['segments'] is List
            ? _segmentsToText(o['segments'] as List)
            : (o['text'] ?? o['content'] ?? '').toString();
        switch (label) {
          case 'A':
            optA = text;
            break;
          case 'B':
            optB = text;
            break;
          case 'C':
            optC = text;
            break;
          case 'D':
            optD = text;
            break;
        }
      }
    } else if (rawOpts is Map) {
      optA = (rawOpts['A'] ?? rawOpts['a'] ?? '').toString();
      optB = (rawOpts['B'] ?? rawOpts['b'] ?? '').toString();
      optC = (rawOpts['C'] ?? rawOpts['c'] ?? '').toString();
      optD = (rawOpts['D'] ?? rawOpts['d'] ?? '').toString();
    }

    final rawAns = (item['correct_answer'] ?? item['answer'] ?? '').toString();
    final answer = _normalizeOptionLetter(rawAns) ?? 'A';
    final expl = (item['explanation'] ?? '').toString().trim();

    return Question(
      id: '',
      testId: testId,
      questionText: qText.trim(),
      optionA: optA.trim(),
      optionB: optB.trim(),
      optionC: optC.trim(),
      optionD: optD.trim(),
      correctAnswer: answer,
      explanation: expl,
    );
  }

  static String? _normalizeOptionLetter(String raw) {
    final cleaned = raw.trim().toUpperCase();
    if (cleaned.isEmpty) return null;
    final letterMatch = RegExp(r'[A-D]').firstMatch(cleaned);
    if (letterMatch != null) return letterMatch.group(0);
    if (cleaned.contains('1') || cleaned.contains('અ')) return 'A';
    if (cleaned.contains('2') || cleaned.contains('બ')) return 'B';
    if (cleaned.contains('3') || cleaned.contains('ક')) return 'C';
    if (cleaned.contains('4') || cleaned.contains('ડ')) return 'D';
    return null;
  }

  /// Reconstructs ordered segments (`text`, `math`, `line_break`, `table`)
  /// into a single string with `$...$` around LaTeX math segments.
  String _segmentsToText(List<dynamic> segments) {
    final buf = StringBuffer();
    for (final seg in segments) {
      if (seg is! Map) continue;
      final type = (seg['type'] ?? 'text').toString().toLowerCase();
      final content = (seg['content'] ?? '').toString();
      switch (type) {
        case 'math':
          final trimmed = content.trim();
          if (trimmed.isNotEmpty) {
            if (trimmed.startsWith(r'$') && trimmed.endsWith(r'$')) {
              buf.write(trimmed);
            } else {
              buf.write('\$$trimmed\$');
            }
          }
          break;
        case 'line_break':
          buf.write('\n');
          break;
        case 'table':
          if (content.trim().isNotEmpty) {
            buf.write('\n${content.trim()}\n');
          }
          break;
        default:
          buf.write(content);
          break;
      }
    }
    return buf.toString();
  }

  /// Crops a normalized [ymin, xmin, ymax, xmax] (0..1000) region from [pagePng].
  static Future<String?> _cropPngRegion(
    Uint8List pagePng,
    List<double> box,
  ) async {
    if (box.length != 4) return null;
    final ymin = box[0].clamp(0.0, 1000.0);
    final xmin = box[1].clamp(0.0, 1000.0);
    final ymax = box[2].clamp(0.0, 1000.0);
    final xmax = box[3].clamp(0.0, 1000.0);
    if (ymax <= ymin || xmax <= xmin) return null;

    ui.Image? srcImg;
    ui.Image? croppedImg;
    try {
      final codec = await ui.instantiateImageCodec(pagePng);
      final frame = await codec.getNextFrame();
      srcImg = frame.image;
      final imgW = srcImg.width.toDouble();
      final imgH = srcImg.height.toDouble();

      const pad = 6.0;
      final left = ((xmin / 1000.0) * imgW - pad).clamp(0.0, imgW - 1);
      final top = ((ymin / 1000.0) * imgH - pad).clamp(0.0, imgH - 1);
      final right = ((xmax / 1000.0) * imgW + pad).clamp(left + 1, imgW);
      final bottom = ((ymax / 1000.0) * imgH + pad).clamp(top + 1, imgH);

      final cropW = right - left;
      final cropH = bottom - top;
      if (cropW < 16 || cropH < 16) return null;

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImageRect(
        srcImg,
        ui.Rect.fromLTWH(left, top, cropW, cropH),
        ui.Rect.fromLTWH(0, 0, cropW, cropH),
        ui.Paint(),
      );
      final picture = recorder.endRecording();
      croppedImg = await picture.toImage(cropW.round(), cropH.round());
      final byteData = await croppedImg.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) return null;
      return 'data:image/png;base64,${base64Encode(byteData.buffer.asUint8List())}';
    } catch (e) {
      debugPrint('Diagram crop failed: $e');
      return null;
    } finally {
      srcImg?.dispose();
      croppedImg?.dispose();
    }
  }
}
