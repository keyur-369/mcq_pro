import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/providers/api_key_provider.dart';
import 'package:mcq_test_app/core/services/ai_generator_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/glass_card.dart';
import 'package:mcq_test_app/features/teacher/screens/question_preview_screen.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';

enum GenerationMode { topic, pdf }

class CreateTestScreen extends ConsumerStatefulWidget {
  const CreateTestScreen({super.key});

  @override
  ConsumerState<CreateTestScreen> createState() => _CreateTestScreenState();
}

class _CreateTestScreenState extends ConsumerState<CreateTestScreen>
    with TickerProviderStateMixin {
  int _currentStep = 0;
  String? selectedClass = '11';
  Set<String> selectedDivisions = {}; // empty means 'All'
  String? selectedMedium = 'English';
  String? selectedLevel = 'Boards / GUJCET';
  String? selectedSubject = 'Physics';
  String selectedModel = 'gemini-2.5-flash';
  GenerationMode genMode = GenerationMode.topic;
  PlatformFile? selectedPdf;

  String? get formattedSelectedDivision {
    if (selectedDivisions.isEmpty ||
        selectedDivisions.length == _currentAllowedDivisions.length) {
      return null; // Represents 'All' divisions
    }
    final sorted = selectedDivisions.toList()..sort();
    return sorted.join(', ');
  }

  List<String> _allowedStandards = ['11', '12'];
  List<String> _allowedMediums = ['English', 'Gujarati'];
  List<String> _allowedSubjects = ['Physics', 'Chemistry', 'Biology', 'Math'];
  List<String> _allowedDivisions = ['A', 'B', 'C'];
  List<TeacherAssignment> _rawAssignments = [];

  final _titleController = TextEditingController();
  final _topicController = TextEditingController();
  final _mcqCountController = TextEditingController(text: '10');
  final _durationController = TextEditingController(text: '30');

  bool _isLoading = false;
  bool _shuffleQuestions = true;

  // ── Real progress state ──────────────────────────────────────────────────
  int _generatedCount = 0; // actual questions generated/extracted so far
  int _targetCount = 0; // total requested (topic mode)
  int _currentPdfPage = 0;
  int _totalPdfPages = 0;

  // ── Animation controllers ────────────────────────────────────────────────
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _loadTeacherScope();
  }

  void _loadTeacherScope() async {
    final user = SupabaseService().currentUser;
    if (user != null) {
      final List<TeacherAssignment> list = await SupabaseService()
          .getTeacherAssignments(user.id);
      if (list.isNotEmpty && mounted) {
        setState(() {
          _rawAssignments = list;
          _allowedStandards = list.map((a) => a.standard).toSet().toList();
          _allowedMediums = list.map((a) => a.medium).toSet().toList();
          _allowedSubjects = list.map((a) => a.subject).toSet().toList();
          _allowedDivisions = list.map((a) => a.division).toSet().toList();

          if (!_allowedStandards.contains(selectedClass) &&
              _allowedStandards.isNotEmpty) {
            selectedClass = _allowedStandards.first;
          }
          if (!_allowedMediums.contains(selectedMedium) &&
              _allowedMediums.isNotEmpty) {
            selectedMedium = _allowedMediums.first;
          }
          if (!_allowedSubjects.contains(selectedSubject) &&
              _allowedSubjects.isNotEmpty) {
            selectedSubject = _allowedSubjects.first;
          }
          final stdDivs = _currentAllowedDivisions;
          selectedDivisions.removeWhere((d) => !stdDivs.contains(d));
        });
      }
    }
  }

  List<String> get _currentAllowedDivisions {
    if (selectedClass != null && _rawAssignments.isNotEmpty) {
      final divs = _rawAssignments
          .where((a) => a.standard == selectedClass)
          .map((a) => a.division)
          .toSet()
          .toList();
      if (divs.isNotEmpty) return divs;
    }
    return _allowedDivisions;
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  List<String> _getAvailableSubjects(String? level) {
    List<String> base;
    if (level == 'NEET') {
      base = ['Physics', 'Chemistry', 'Biology'];
    } else if (level == 'JEE') {
      base = ['Physics', 'Chemistry', 'Math'];
    } else {
      base = ['Physics', 'Chemistry', 'Biology', 'Math'];
    }

    final filtered = base.where((s) => _allowedSubjects.contains(s)).toList();
    return filtered.isNotEmpty ? filtered : base;
  }

  void _onLevelChanged(String val) {
    setState(() {
      selectedLevel = val;
      final subjects = _getAvailableSubjects(val);
      if (selectedSubject == null || !subjects.contains(selectedSubject)) {
        selectedSubject = subjects.first;
      }
    });
  }

  String _generateUniqueCode() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(6, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))),
    );
  }

  void _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result != null) setState(() => selectedPdf = result.files.first);
  }

  Future<List<int>> _readFileBytes(PlatformFile file) async {
    if (file.bytes != null) return file.bytes!;
    if (file.path != null) return await File(file.path!).readAsBytes();
    throw 'Could not read file data';
  }

  // ── Generation ───────────────────────────────────────────────────────────

  void _generateQuestions() async {
    final count = int.tryParse(_mcqCountController.text) ?? 10;
    final duration = int.tryParse(_durationController.text) ?? 30;

    setState(() {
      _isLoading = true;
      _targetCount = genMode == GenerationMode.topic ? count : 0;
      _generatedCount = 0;
      _currentPdfPage = 0;
      _totalPdfPages = 0;
    });

    try {
      if (genMode == GenerationMode.topic &&
          _topicController.text.trim().isEmpty) {
        throw 'Please enter a topic';
      }
      if (genMode == GenerationMode.pdf && selectedPdf == null) {
        throw 'Please select a PDF file first';
      }

      final titleText = _titleController.text.trim();
      final pdfFallbackTopic = selectedPdf?.name
          .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
          .trim();
      final test = Test(
        title: titleText.isNotEmpty ? titleText : null,
        teacherId: SupabaseService().currentUser?.id ?? '',
        testCode: _generateUniqueCode(),
        studentClass: selectedClass ?? '11',
        division: formattedSelectedDivision,
        medium: selectedMedium?.toLowerCase() ?? 'english',
        subject: selectedSubject ?? 'Physics',
        topic: genMode == GenerationMode.pdf
            ? (pdfFallbackTopic?.isNotEmpty == true
                  ? pdfFallbackTopic!
                  : 'PDF Exam Paper')
            : _topicController.text,
        level: selectedLevel?.split(' / ').first.toLowerCase() ?? 'boards',
        duration: duration,
        status: TestStatus.draft,
        shuffleQuestions: _shuffleQuestions,
      );

      final initialKey = ref.read(selectedApiKeyProvider);
      final allKeys = ref.read(apiKeysProvider).valueOrNull ?? const [];
      if (initialKey == null && allKeys.isEmpty) {
        throw 'Please select an AI API key on the dashboard first';
      }

      // Build ordered candidate keys: selected key first, then all other active keys.
      // On Flutter Web, prioritize Gemini keys since OpenAI blocks browser CORS requests.
      final orderedKeys = [
        ?initialKey,
        ...allKeys.where((k) => k.id != initialKey?.id),
      ];
      final candidateKeys = kIsWeb
          ? [
              ...orderedKeys.where((k) => !k.key.trim().startsWith('sk-')),
              ...orderedKeys.where((k) => k.key.trim().startsWith('sk-')),
            ]
          : orderedKeys;

      // onProgress: called each time a batch finishes with actual count
      void onProgress(int generatedSoFar) {
        if (mounted) {
          setState(() => _generatedCount = generatedSoFar);
        }
      }

      final aiService = AiGeneratorService();
      final diff = selectedLevel?.toLowerCase().contains('jee') == true
          ? 'Hard'
          : (selectedLevel?.toLowerCase().contains('neet') == true
                ? 'Medium'
                : 'Medium');

      final pdfBytes = genMode == GenerationMode.pdf
          ? await _readFileBytes(selectedPdf!)
          : null;

      List<Question>? generatedQuestions;
      List<Uint8List>? extractedPdfPages;
      var activeKey = candidateKeys.first;
      Object? lastError;
      final fallbackKeyStrings = candidateKeys.map((k) => k.key).toList();

      if (genMode == GenerationMode.pdf) {
        final extraction = await aiService.extractExactMcqsFromPdf(
          pdfBytes: pdfBytes!,
          testId: '',
          apiKey: candidateKeys.first.key,
          fallbackApiKeys: fallbackKeyStrings,
          modelName: selectedModel,
          medium: test.medium,
          onPageProgress: (extractedSoFar, currentPage, totalPages) {
            if (mounted) {
              setState(() {
                _generatedCount = extractedSoFar;
                _currentPdfPage = currentPage;
                _totalPdfPages = totalPages;
              });
            }
          },
        );
        if (extraction.questions.isEmpty) {
          throw 'No MCQs found in the uploaded PDF.';
        }
        generatedQuestions = extraction.questions;
        extractedPdfPages = extraction.pageImages;
      } else {
        for (final candidate in candidateKeys) {
          activeKey = candidate;
          aiService.resetTokenCount();
          try {
            generatedQuestions = await aiService.generateQuestions(
              subject: test.subject,
              topic: test.topic,
              level: test.level,
              difficulty: diff,
              count: count,
              testId: '',
              medium: test.medium,
              apiKey: candidate.key,
              fallbackApiKeys: fallbackKeyStrings,
              modelName: selectedModel,
              onProgress: onProgress,
            );
            // Remember the working key for subsequent generations
            if (mounted) {
              ref.read(selectedApiKeyProvider.notifier).state = candidate;
            }
            break;
          } catch (e) {
            lastError = e;
            debugPrint('⚠️ API key "${candidate.name}" failed: $e');
            // Try next available key
          }
        }
      }

      if (generatedQuestions == null) {
        throw lastError ?? 'All API keys failed to generate questions.';
      }
      final questions = generatedQuestions;

      if (aiService.estimatedTokensUsed > 0) {
        try {
          await SupabaseService().incrementTokenUsage(
            activeKey.id,
            aiService.estimatedTokensUsed,
          );
          ref.invalidate(apiKeysProvider);
          // ignore: empty_catches
        } catch (_) {}
      }

      // Snap to full before navigating
      if (mounted) setState(() => _generatedCount = questions.length);

      if (genMode == GenerationMode.topic &&
          questions.length < count &&
          mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Only ${questions.length} unique questions possible for this topic. Please use a broader topic or reduce the count.',
            ),
            backgroundColor: AppColors.warning,
            duration: const Duration(seconds: 5),
          ),
        );
      }

      await Future.delayed(const Duration(milliseconds: 400));

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuestionPreviewScreen(
              test: test,
              questions: questions,
              pdfPageImages: extractedPdfPages,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Generation error: $e'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _generateQuestions,
            ),
          ),
        );
        // Ensure auto-dismiss after 5 seconds even on Flutter Web when an action is present
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) {
            messenger.hideCurrentSnackBar();
          }
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          AppGradientBackground(
            child: Stack(
              children: [
                // Ambient colour blobs so the glass has something to refract.
                _ambientBlob(
                  top: -60,
                  left: -70,
                  size: 260,
                  color: AppColors.primary,
                  opacity: 0.35,
                ),
                _ambientBlob(
                  top: 320,
                  right: -90,
                  size: 260,
                  color: AppColors.secondary,
                  opacity: 0.26,
                ),
                _ambientBlob(
                  bottom: 30,
                  left: -80,
                  size: 240,
                  color: AppColors.accent,
                  opacity: 0.26,
                ),
                SafeArea(
                  child: AnimatedPage(
                    child: Column(
                      children: [
                        _buildHeader(),
                        _buildStepper(),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  switchInCurve: Curves.easeOutCubic,
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                        opacity: anim,
                                        child: SlideTransition(
                                          position: Tween<Offset>(
                                            begin: const Offset(0, 0.03),
                                            end: Offset.zero,
                                          ).animate(anim),
                                          child: child,
                                        ),
                                      ),
                                  child: KeyedSubtree(
                                    key: ValueKey(_currentStep),
                                    child: _currentStep == 0
                                        ? _buildStepOne()
                                        : _buildStepTwo(),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                _buildNavigationButtons(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  Widget _ambientBlob({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required double size,
    required Color color,
    required double opacity,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
      child: GlassCard(
        radius: 26,
        blur: 26,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Tooltip(
              message: 'Back',
              child: GlassCard(
                radius: 15,
                blur: 12,
                padding: const EdgeInsets.all(10),
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  AppIcons.backChevron,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Create New Test',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    _currentStep == 0
                        ? 'Step 1 of 2 · Configure'
                        : 'Step 2 of 2 · Generate',
                    style: AppTextStyles.captionStrong,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: AppColors.primaryGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(
                AppIcons.autoAwesome,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Loading overlay ──────────────────────────────────────────────────────

  Widget _buildLoadingOverlay() {
    final isPdfMode = genMode == GenerationMode.pdf;
    final progress = isPdfMode
        ? (_totalPdfPages == 0
              ? 0.0
              : (_currentPdfPage / _totalPdfPages).clamp(0.0, 1.0))
        : (_targetCount == 0
              ? 0.0
              : (_generatedCount / _targetCount).clamp(0.0, 1.0));
    final percent = (progress * 100).round();

    // Dynamic status message based on progress
    final String statusMsg;
    if (isPdfMode) {
      if (_totalPdfPages == 0) {
        statusMsg = 'Rendering PDF pages...';
      } else if (progress < 1.0) {
        statusMsg = 'Scanning page $_currentPdfPage of $_totalPdfPages...';
      } else {
        statusMsg = 'All $_generatedCount MCQs extracted!';
      }
    } else {
      if (_generatedCount == 0) {
        statusMsg = 'Initializing batch generation...';
      } else if (progress < 1.0) {
        statusMsg = 'Generating questions with de-duplication...';
      } else {
        statusMsg = 'All $_targetCount questions ready!';
      }
    }

    final countLabel = isPdfMode
        ? (_totalPdfPages == 0
              ? 'Preparing PDF...'
              : '$_generatedCount MCQs found (Page $_currentPdfPage/$_totalPdfPages)')
        : '$_generatedCount/$_targetCount questions ready';

    final done = progress >= 1.0;

    return Positioned.fill(
      child: Container(
        color: Colors.white.withValues(alpha: 0.40),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: GlassCard(
              radius: 34,
              blur: 26,
              padding: const EdgeInsets.fromLTRB(26, 30, 26, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Spinner / done check
                  SizedBox(
                    height: 64,
                    child: done
                        ? TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.elasticOut,
                            builder: (context, value, child) =>
                                Transform.scale(scale: value, child: child),
                            child: const Icon(
                              AppIcons.checkCircle,
                              color: AppColors.success,
                              size: 60,
                            ),
                          )
                        : ScaleTransition(
                            scale: _pulseAnimation,
                            child: const SpinKitCubeGrid(
                              color: AppColors.primary,
                              size: 56,
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    isPdfMode
                        ? 'Extracting MCQs from PDF...'
                        : 'AI is crafting your questions...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: Text(
                      statusMsg,
                      key: ValueKey(statusMsg),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Glass progress track
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: value.clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: value >= 1.0
                                        ? [AppColors.success, AppColors.success]
                                        : AppColors.primaryGradient,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Percentage — animated number flip
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.5),
                        end: Offset.zero,
                      ).animate(animation),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Text(
                      '$percent%',
                      key: ValueKey(percent),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        color: done ? AppColors.success : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Real question count — animated number flip
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, animation) => SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: const Offset(0, 0.6),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOut,
                            ),
                          ),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Text(
                      countLabel,
                      key: ValueKey(countLabel),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Stepper ──────────────────────────────────────────────────────────────

  Widget _buildStepper() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(44, 16, 44, 12),
      child: Row(
        children: [
          _buildStepIndicator(0, 'Configure', AppIcons.settings),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 22, left: 10, right: 10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(
                    colors: _currentStep == 1
                        ? AppColors.primaryGradient
                        : [
                            Colors.white.withValues(alpha: 0.7),
                            Colors.white.withValues(alpha: 0.45),
                          ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ),
          _buildStepIndicator(1, 'Generate', AppIcons.autoAwesome),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(int step, String label, IconData icon) {
    final isActive = _currentStep == step;
    final isCompleted = _currentStep > step;
    final filled = isActive || isCompleted;

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: filled
                ? const LinearGradient(
                    colors: AppColors.primaryGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.70),
                      Colors.white.withValues(alpha: 0.30),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            border: Border.all(
              color: Colors.white.withValues(alpha: filled ? 0.85 : 0.7),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: (filled ? AppColors.primary : Colors.black).withValues(
                  alpha: filled ? 0.35 : 0.06,
                ),
                blurRadius: filled ? 16 : 8,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            isCompleted ? AppIcons.check : icon,
            color: filled ? Colors.white : AppColors.textMuted,
            size: 21,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
            color: isActive ? AppColors.primary : AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  // ── Step 1 ───────────────────────────────────────────────────────────────

  Widget _buildStepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Target Students', 'Select class and medium'),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildChoiceGroup(
                'Standard',
                AppIcons.school,
                _allowedStandards,
                selectedClass,
                (val) => setState(() {
                  selectedClass = val;
                  final stdDivs = _currentAllowedDivisions;
                  selectedDivisions.removeWhere((d) => !stdDivs.contains(d));
                }),
              ),
              if (_currentAllowedDivisions.isNotEmpty) ...[
                _glassDivider(),
                _buildDivisionSelector(),
              ],
              _glassDivider(),
              _buildChoiceGroup(
                'Medium',
                AppIcons.translate,
                _allowedMediums,
                selectedMedium,
                (val) => setState(() => selectedMedium = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        _buildSectionTitle('Exam Details', 'Choose level and subject'),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel('Competition Level'),
              _buildSegmentedButton(
                const ['Boards / GUJCET', 'NEET', 'JEE'],
                selectedLevel,
                _onLevelChanged,
              ),
              const SizedBox(height: 22),
              _buildLabel('Subject'),
              DropdownButtonFormField<String>(
                value: selectedSubject,
                dropdownColor: Colors.white.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(20),
                icon: const Icon(AppIcons.arrowDropDown),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _fieldDecoration(icon: AppIcons.book),
                items: _getAvailableSubjects(selectedLevel)
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) => setState(() => selectedSubject = val),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 2 ───────────────────────────────────────────────────────────────

  Widget _buildStepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(
          'Source Material',
          'How should AI generate questions?',
        ),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel('Generation Mode'),
              _buildSegmentedButton(
                const ['By Topic', 'By PDF'],
                genMode == GenerationMode.topic ? 'By Topic' : 'By PDF',
                (val) => setState(
                  () => genMode = val == 'By Topic'
                      ? GenerationMode.topic
                      : GenerationMode.pdf,
                ),
              ),
              const SizedBox(height: 22),
              _buildLabel('Test Title'),
              TextField(
                controller: _titleController,
                decoration: _fieldDecoration(
                  hint: 'e.g. Weekly Test - 1, Unit Assessment',
                  icon: AppIcons.title,
                ),
              ),
              const SizedBox(height: 22),
              if (genMode == GenerationMode.topic) ...[
                _buildLabel('Main Topic'),
                TextField(
                  controller: _topicController,
                  minLines: 3,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  decoration: _fieldDecoration(
                    hint:
                        "e.g. Newton's Laws of Motion, or enter/paste detailed topics & sub-topics here...",
                    icon: AppIcons.topic,
                  ),
                ),
              ] else ...[
                _buildLabel('Upload MCQ PDF'),
                _buildPdfPicker(),
                const SizedBox(height: 10),
                const Text(
                  'All MCQs found in the uploaded PDF will be extracted automatically.',
                  style: AppTextStyles.caption,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        _buildSectionTitle('Test Parameters', 'Set quantity and time limit'),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (genMode == GenerationMode.topic) ...[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Question Count'),
                          TextField(
                            controller: _mcqCountController,
                            keyboardType: TextInputType.number,
                            decoration: _fieldDecoration(
                              hint: '10',
                              icon: AppIcons.numbers,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Duration (min)'),
                        TextField(
                          controller: _durationController,
                          keyboardType: TextInputType.number,
                          decoration: _fieldDecoration(
                            hint: '30',
                            icon: AppIcons.timer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: SwitchListTile(
                  value: _shuffleQuestions,
                  onChanged: (val) => setState(() => _shuffleQuestions = val),
                  activeColor: AppColors.primary,
                  secondary: const Icon(
                    AppIcons.shuffle,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Shuffle Questions & Options',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: const Text(
                    'Each student gets a different MCQ & option order',
                    style: AppTextStyles.caption,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _buildLabel('AI Engine'),
              DropdownButtonFormField<String>(
                value: selectedModel,
                isExpanded: true,
                dropdownColor: Colors.white.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(20),
                icon: const Icon(AppIcons.arrowDropDown),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _fieldDecoration(icon: AppIcons.psychology),
                items:
                    [
                          {
                            'name':
                                'Gemini 2.5 Flash (Google - Fast & Recommended)',
                            'id': 'gemini-2.5-flash',
                          },
                          {
                            'name': 'Gemini 2.5 Flash Lite (Google - Light)',
                            'id': 'gemini-2.5-flash-lite',
                          },
                        ]
                        .map(
                          (e) => DropdownMenuItem(
                            value: e['id'],
                            child: Text(e['name']!),
                          ),
                        )
                        .toList(),
                onChanged: (val) => setState(() => selectedModel = val!),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── PDF picker ───────────────────────────────────────────────────────────

  Widget _buildPdfPicker() {
    final picked = selectedPdf != null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _pickPdf,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: picked
                    ? [
                        AppColors.primary.withValues(alpha: 0.18),
                        AppColors.primary.withValues(alpha: 0.06),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.60),
                        Colors.white.withValues(alpha: 0.28),
                      ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: picked
                    ? AppColors.primary.withValues(alpha: 0.7)
                    : Colors.white.withValues(alpha: 0.85),
                width: picked ? 1.6 : 1.2,
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: picked
                        ? const LinearGradient(
                            colors: AppColors.primaryGradient,
                          )
                        : null,
                    color: picked ? null : Colors.white.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Icon(
                    AppIcons.pdf,
                    color: picked ? Colors.white : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedPdf?.name ?? 'Select PDF File',
                        style: TextStyle(
                          color: picked
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          fontWeight: picked
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        picked
                            ? '${(selectedPdf!.size / 1024 / 1024).toStringAsFixed(2)} MB'
                            : 'Tap to browse your files',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                Icon(
                  picked ? AppIcons.checkCircle : AppIcons.uploadFile,
                  color: picked ? AppColors.primary : AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Navigation buttons ───────────────────────────────────────────────────

  Widget _buildNavigationButtons() {
    final isFirst = _currentStep == 0;

    return Row(
      children: [
        if (!isFirst) ...[
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Material(
                color: Colors.white.withValues(alpha: 0.45),
                child: InkWell(
                  onTap: () => setState(() => _currentStep = 0),
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.85),
                        width: 1.2,
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppIcons.arrowBack,
                          size: 18,
                          color: AppColors.textPrimary,
                        ),
                        SizedBox(width: 8),
                        Text('Back', style: AppTextStyles.itemTitle),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          flex: 2,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: AppColors.primaryGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.38),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  // top sheen
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 28,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.28),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: isFirst
                          ? () => setState(() => _currentStep = 1)
                          : _generateQuestions,
                      child: SizedBox(
                        height: 56,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isFirst ? 'Continue' : 'Generate Test',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isFirst
                                  ? AppIcons.arrowForward
                                  : AppIcons.autoAwesome,
                              size: 18,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Shared UI helpers ────────────────────────────────────────────────────

  InputDecoration _fieldDecoration({String? hint, required IconData icon}) {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      prefixIcon: Icon(icon, color: AppColors.primary.withValues(alpha: 0.75)),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.55),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: border(Colors.white.withValues(alpha: 0.85), 1.2),
      enabledBorder: border(Colors.white.withValues(alpha: 0.85), 1.2),
      focusedBorder: border(AppColors.primary, 1.6),
    );
  }

  Widget _glassDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.0),
              Colors.white.withValues(alpha: 0.9),
              Colors.white.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Row(
      children: [
        Container(
          width: 5,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primary, AppColors.primaryLight],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.35),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
      ),
    );
  }

  /// Multiple division selector with "All" and individual selectable pills (A, B, C, etc.)
  Widget _buildDivisionSelector() {
    final isAllSelected =
        selectedDivisions.isEmpty ||
        selectedDivisions.length == _currentAllowedDivisions.length;

    final sortedSelected = selectedDivisions.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              AppIcons.meetingRoom,
              size: 16,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            const Text('Division', style: AppTextStyles.itemTitle),
            const Spacer(),
            if (!isAllSelected && selectedDivisions.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  selectedDivisions.length == 1
                      ? 'Div ${sortedSelected.first}'
                      : 'Div ${sortedSelected.join(', ')}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            // "All" option
            _buildDivisionChip(
              label: 'All',
              isSelected: isAllSelected,
              showCheck: false,
              onTap: () {
                setState(() {
                  selectedDivisions.clear();
                });
              },
            ),
            // Individual division pills (A, B, C...)
            ..._currentAllowedDivisions.map((div) {
              final isSelected =
                  !isAllSelected && selectedDivisions.contains(div);
              return _buildDivisionChip(
                label: div,
                isSelected: isSelected,
                showCheck: isSelected,
                onTap: () {
                  setState(() {
                    if (isAllSelected) {
                      // Switching from All to a specific division
                      selectedDivisions = {div};
                    } else {
                      if (selectedDivisions.contains(div)) {
                        selectedDivisions.remove(div);
                        // If everything deselected, automatically defaults to All
                      } else {
                        selectedDivisions.add(div);
                        // If all divisions selected individually, clear to All
                        if (selectedDivisions.length ==
                            _currentAllowedDivisions.length) {
                          selectedDivisions.clear();
                        }
                      }
                    }
                  });
                },
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildDivisionChip({
    required String label,
    required bool isSelected,
    required bool showCheck,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: AppColors.primaryGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.62),
                    Colors.white.withValues(alpha: 0.28),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: isSelected ? 0.8 : 0.75),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showCheck) ...[
              const Icon(AppIcons.check, size: 14, color: Colors.white),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 14,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Label (with icon) on top, glass pill options wrapping underneath.
  /// Wrapping avoids overflow when there are many divisions / mediums.
  Widget _buildChoiceGroup(
    String label,
    IconData icon,
    List<String> options,
    String? selected,
    Function(String) onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(label, style: AppTextStyles.itemTitle),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: options.map((opt) {
            final isSelected = opt == selected;
            return GestureDetector(
              onTap: () => onSelect(opt),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: AppColors.primaryGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.62),
                            Colors.white.withValues(alpha: 0.28),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: isSelected ? 0.8 : 0.75,
                    ),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : [],
                ),
                child: Text(
                  opt,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSegmentedButton(
    List<String> options,
    String? selected,
    Function(String) onSelect,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.55),
              Colors.white.withValues(alpha: 0.22),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
        ),
        child: Row(
          children: options.map((opt) {
            final isSelected = opt == selected;
            return Expanded(
              child: GestureDetector(
                onTap: () => onSelect(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: AppColors.primaryGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(14),
                    border: isSelected
                        ? Border.all(color: Colors.white.withValues(alpha: 0.6))
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : [],
                  ),
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      opt,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Dispose ──────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _pulseController.dispose();
    _titleController.dispose();
    _topicController.dispose();
    _mcqCountController.dispose();
    _durationController.dispose();
    super.dispose();
  }
}
