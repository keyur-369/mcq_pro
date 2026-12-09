import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/providers/api_key_provider.dart';
import 'package:mcq_test_app/core/services/ai_generator_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/teacher/screens/question_preview_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:mcq_test_app/models/test.dart';

enum GenerationMode { topic, pdf }

class CreateTestScreen extends ConsumerStatefulWidget {
  final bool skipInitialLoad;
  final List<TeacherAssignment>? initialAssignments;
  final int initialStep;

  const CreateTestScreen({
    super.key,
    this.skipInitialLoad = false,
    this.initialAssignments,
    this.initialStep = 0,
  });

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
    _currentStep = widget.initialStep.clamp(0, 1);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.initialAssignments != null &&
        widget.initialAssignments!.isNotEmpty) {
      _rawAssignments = widget.initialAssignments!;
      _allowedStandards =
          _rawAssignments.map((a) => a.standard).toSet().toList();
      _allowedMediums = _rawAssignments.map((a) => a.medium).toSet().toList();
      _allowedSubjects =
          _rawAssignments.map((a) => a.subject).toSet().toList();
      _allowedDivisions =
          _rawAssignments.map((a) => a.division).toSet().toList();
      if (_allowedStandards.isNotEmpty) {
        selectedClass = _allowedStandards.first;
      }
      if (_allowedMediums.isNotEmpty) {
        selectedMedium = _allowedMediums.first;
      }
      if (_allowedSubjects.isNotEmpty) {
        selectedSubject = _allowedSubjects.first;
      }
    }
    if (!widget.skipInitialLoad) {
      _loadTeacherScope();
    }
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
            backgroundColor: TeacherArcticPalette.warningAmber,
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
            backgroundColor: TeacherArcticPalette.errorRed,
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
    return Stack(
      children: [
        TeacherPageScaffold(
          title: 'Create AI Test',
          subtitle: _currentStep == 0
              ? 'Step 1 of 2 • Target class, medium & exam subject'
              : 'Step 2 of 2 • Source material, question count & AI model',
          headerIcon: AppIcons.autoAwesome,
          maxContentWidth: 1140,
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: TeacherArcticPalette.s32),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 820;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildStepper(),
                    const SizedBox(height: TeacherArcticPalette.s16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      child: KeyedSubtree(
                        key: ValueKey(_currentStep),
                        child: _currentStep == 0
                            ? _buildStepOne(isWide)
                            : _buildStepTwo(isWide),
                      ),
                    ),
                    const SizedBox(height: TeacherArcticPalette.s20),
                    _buildNavigationButtons(isWide),
                  ],
                );
              },
            ),
          ),
        ),
        if (_isLoading) _buildLoadingOverlay(),
      ],
    );
  }

  // ── Centered AI Generation Progress Dialog ──────────────────────────────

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
      child: Material(
        color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: TeacherArcticPalette.cardBorder),
                boxShadow: TeacherArcticPalette.dialogShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 60,
                    child: done
                        ? TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.elasticOut,
                            builder: (context, value, child) =>
                                Transform.scale(scale: value, child: child),
                            child: const Icon(
                              AppIcons.checkCircle,
                              color: TeacherArcticPalette.successGreen,
                              size: 56,
                            ),
                          )
                        : ScaleTransition(
                            scale: _pulseAnimation,
                            child: const SpinKitCubeGrid(
                              color: TeacherArcticPalette.primaryTeal,
                              size: 50,
                            ),
                          ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    isPdfMode
                        ? 'Extracting MCQs from PDF...'
                        : 'AI is crafting your questions...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: TeacherArcticPalette.primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      statusMsg,
                      key: ValueKey(statusMsg),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TeacherArcticPalette.secondaryText,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: TeacherArcticPalette.lightCyan,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: value.clamp(0.0, 1.0),
                              child: Container(
                                color: value >= 1.0
                                    ? TeacherArcticPalette.successGreen
                                    : TeacherArcticPalette.primaryTeal,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: done
                          ? TeacherArcticPalette.successGreen
                          : TeacherArcticPalette.primaryTeal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    countLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: TeacherArcticPalette.secondaryText,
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

  // ── Horizontal Stepper ──────────────────────────────────────────────────

  Widget _buildStepper() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStepIndicator(
              step: 0,
              title: 'Configure Class',
              subtitle: 'Standard, Division & Subject',
              icon: AppIcons.school,
              onTap: () => setState(() => _currentStep = 0),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Container(
              width: 34,
              height: 2,
              color: _currentStep == 1
                  ? TeacherArcticPalette.primaryTeal
                  : TeacherArcticPalette.cardBorder,
            ),
          ),
          Expanded(
            child: _buildStepIndicator(
              step: 1,
              title: 'Source & Generate',
              subtitle: 'Topic or PDF & Settings',
              icon: AppIcons.autoAwesome,
              onTap: () => setState(() => _currentStep = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator({
    required int step,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isActive = _currentStep == step;
    final isCompleted = _currentStep > step;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isCompleted
                    ? TeacherArcticPalette.successGreen
                    : (isActive
                          ? TeacherArcticPalette.primaryTeal
                          : TeacherArcticPalette.lightCyan),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                isCompleted ? AppIcons.check : icon,
                size: 18,
                color: (isActive || isCompleted)
                    ? Colors.white
                    : TeacherArcticPalette.primaryBlue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isActive
                          ? TeacherArcticPalette.primaryNavy
                          : TeacherArcticPalette.primaryText,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 1: Target Students + Exam Details ──────────────────────────────

  Widget _buildStepOne(bool isWide) {
    final targetCard = _arcticSectionCard(
      icon: AppIcons.groups,
      title: 'Target Students',
      subtitle: 'Scoped to your assigned standards, divisions & medium',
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
            const Divider(height: 26, color: TeacherArcticPalette.rowDivider),
            _buildDivisionSelector(),
          ],
          const Divider(height: 26, color: TeacherArcticPalette.rowDivider),
          _buildChoiceGroup(
            'Medium',
            AppIcons.translate,
            _allowedMediums,
            selectedMedium,
            (val) => setState(() => selectedMedium = val),
          ),
        ],
      ),
    );

    final examCard = _arcticSectionCard(
      icon: AppIcons.menuBook,
      title: 'Exam Details',
      subtitle: 'Select examination pattern and subject',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Competition Level'),
          _buildSegmentedButton(
            const ['Boards / GUJCET', 'NEET', 'JEE'],
            selectedLevel,
            _onLevelChanged,
          ),
          const SizedBox(height: TeacherArcticPalette.s20),
          _buildLabel('Subject'),
          DropdownButtonFormField<String>(
            key: ValueKey('${selectedLevel ?? ''}_${selectedSubject ?? ''}'),
            initialValue: selectedSubject,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: TeacherArcticPalette.primaryBlue,
            ),
            decoration: TeacherArcticPalette.inputDecoration(
              hintText: 'Select Subject',
              prefixIcon: AppIcons.book,
            ),
            items: _getAvailableSubjects(selectedLevel)
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Text(
                      e,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) => setState(() => selectedSubject = val),
          ),
          const SizedBox(height: TeacherArcticPalette.s16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: TeacherArcticPalette.softSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TeacherArcticPalette.cardBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  AppIcons.infoOutline,
                  size: 16,
                  color: TeacherArcticPalette.primaryTeal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Active Class: Std ${selectedClass ?? '-'} • Div ${formattedSelectedDivision ?? 'All'} • ${selectedMedium ?? 'English'}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: TeacherArcticPalette.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: targetCard),
          const SizedBox(width: TeacherArcticPalette.s16),
          Expanded(child: examCard),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        targetCard,
        const SizedBox(height: TeacherArcticPalette.s16),
        examCard,
      ],
    );
  }

  // ── Step 2: Source Material + Test Parameters ───────────────────────────

  Widget _buildStepTwo(bool isWide) {
    final sourceCard = _arcticSectionCard(
      icon: AppIcons.topic,
      title: 'Source Material',
      subtitle: 'Choose Topic synthesis or PDF extraction',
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
          const SizedBox(height: TeacherArcticPalette.s16),
          _buildLabel('Test Title'),
          TextField(
            controller: _titleController,
            decoration: TeacherArcticPalette.inputDecoration(
              hintText: 'e.g. Weekly Test - 1, Unit Assessment',
              prefixIcon: AppIcons.title,
            ),
          ),
          const SizedBox(height: TeacherArcticPalette.s16),
          if (genMode == GenerationMode.topic) ...[
            _buildLabel('Main Topic / Syllabus Prompt'),
            TextField(
              controller: _topicController,
              minLines: 3,
              maxLines: 5,
              keyboardType: TextInputType.multiline,
              decoration: TeacherArcticPalette.inputDecoration(
                hintText:
                    "e.g. Newton's Laws of Motion, or enter/paste detailed topics & sub-topics...",
                prefixIcon: AppIcons.topic,
              ),
            ),
          ] else ...[
            _buildLabel('Upload MCQ PDF'),
            _buildPdfPicker(),
            const SizedBox(height: 8),
            const Text(
              'All MCQs found in the uploaded PDF will be extracted automatically.',
              style: TextStyle(
                fontSize: 12,
                color: TeacherArcticPalette.secondaryText,
              ),
            ),
          ],
        ],
      ),
    );

    final parametersCard = _arcticSectionCard(
      icon: AppIcons.tune,
      title: 'Test Parameters',
      subtitle: 'Set question count, timing, shuffle & Gemini engine',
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
                        decoration: TeacherArcticPalette.inputDecoration(
                          hintText: '10',
                          prefixIcon: AppIcons.numbers,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TeacherArcticPalette.s12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Duration (min)'),
                    TextField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: TeacherArcticPalette.inputDecoration(
                        hintText: '30',
                        prefixIcon: AppIcons.timer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: TeacherArcticPalette.s16),
          Container(
            decoration: BoxDecoration(
              color: TeacherArcticPalette.softSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: TeacherArcticPalette.cardBorder),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: SwitchListTile(
              value: _shuffleQuestions,
              onChanged: (val) => setState(() => _shuffleQuestions = val),
              activeThumbColor: TeacherArcticPalette.primaryTeal,
              secondary: const Icon(
                AppIcons.shuffle,
                color: TeacherArcticPalette.primaryTeal,
              ),
              title: const Text(
                'Shuffle Questions & Options',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: TeacherArcticPalette.primaryText,
                ),
              ),
              subtitle: const Text(
                'Each student receives a randomized MCQ & option sequence',
                style: TextStyle(
                  fontSize: 12,
                  color: TeacherArcticPalette.secondaryText,
                ),
              ),
              ),
            ),
          ),
          const SizedBox(height: TeacherArcticPalette.s16),
          _buildLabel('AI Engine'),
          DropdownButtonFormField<String>(
            initialValue: selectedModel,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: TeacherArcticPalette.primaryBlue,
            ),
            decoration: TeacherArcticPalette.inputDecoration(
              hintText: 'Select Gemini Model',
              prefixIcon: AppIcons.psychology,
            ),
            items: const [
              DropdownMenuItem(
                value: 'gemini-2.5-flash',
                child: Text(
                  'Gemini 2.5 Flash (Fast & Recommended)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
              ),
              DropdownMenuItem(
                value: 'gemini-2.5-flash-lite',
                child: Text(
                  'Gemini 2.5 Flash Lite (Light)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => selectedModel = val);
            },
          ),
        ],
      ),
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: sourceCard),
          const SizedBox(width: TeacherArcticPalette.s16),
          Expanded(child: parametersCard),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sourceCard,
        const SizedBox(height: TeacherArcticPalette.s16),
        parametersCard,
      ],
    );
  }

  // ── PDF Picker Box ──────────────────────────────────────────────────────

  Widget _buildPdfPicker() {
    final picked = selectedPdf != null;

    return Material(
      color: picked
          ? TeacherArcticPalette.lightCyan
          : TeacherArcticPalette.softSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _pickPdf,
        borderRadius: BorderRadius.circular(14),
        mouseCursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: picked
                  ? TeacherArcticPalette.primaryTeal
                  : TeacherArcticPalette.cardBorder,
              width: picked ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: picked
                      ? TeacherArcticPalette.primaryTeal
                      : TeacherArcticPalette.cardBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TeacherArcticPalette.cardBorder),
                ),
                alignment: Alignment.center,
                child: Icon(
                  AppIcons.pdf,
                  size: 22,
                  color: picked
                      ? Colors.white
                      : TeacherArcticPalette.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedPdf?.name ?? 'Select PDF File',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: picked
                            ? TeacherArcticPalette.primaryNavy
                            : TeacherArcticPalette.primaryText,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      picked
                          ? '${(selectedPdf!.size / 1024 / 1024).toStringAsFixed(2)} MB • Ready to scan'
                          : 'Tap to browse a question paper PDF',
                      style: const TextStyle(
                        fontSize: 12,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                picked ? AppIcons.checkCircle : AppIcons.uploadFile,
                color: picked
                    ? TeacherArcticPalette.successGreen
                    : TeacherArcticPalette.primaryTeal,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Footer Navigation Buttons ───────────────────────────────────────────

  Widget _buildNavigationButtons(bool isWide) {
    final isFirst = _currentStep == 0;

    return Row(
      mainAxisAlignment:
          isWide ? MainAxisAlignment.end : MainAxisAlignment.center,
      children: [
        if (!isFirst) ...[
          if (isWide)
            SizedBox(
              width: 150,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _currentStep = 0),
                style: OutlinedButton.styleFrom(
                  foregroundColor: TeacherArcticPalette.primaryNavy,
                  backgroundColor: TeacherArcticPalette.cardBackground,
                  side: const BorderSide(
                    color: TeacherArcticPalette.cardBorder,
                  ),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(AppIcons.arrowBack, size: 17),
                label: const Text(
                  'Back',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            )
          else
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _currentStep = 0),
                style: OutlinedButton.styleFrom(
                  foregroundColor: TeacherArcticPalette.primaryNavy,
                  backgroundColor: TeacherArcticPalette.cardBackground,
                  side: const BorderSide(
                    color: TeacherArcticPalette.cardBorder,
                  ),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(AppIcons.arrowBack, size: 17),
                label: const Text(
                  'Back',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          const SizedBox(width: 12),
        ],
        if (isWide)
          SizedBox(
            width: 240,
            child: ElevatedButton.icon(
              onPressed: isFirst
                  ? () => setState(() => _currentStep = 1)
                  : _generateQuestions,
              style: ElevatedButton.styleFrom(
                backgroundColor: TeacherArcticPalette.primaryTeal,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                isFirst ? AppIcons.arrowForward : AppIcons.autoAwesome,
                size: 18,
              ),
              label: Text(
                isFirst ? 'Continue' : 'Generate Test',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
            ),
          )
        else
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: isFirst
                  ? () => setState(() => _currentStep = 1)
                  : _generateQuestions,
              style: ElevatedButton.styleFrom(
                backgroundColor: TeacherArcticPalette.primaryTeal,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                isFirst ? AppIcons.arrowForward : AppIcons.autoAwesome,
                size: 18,
              ),
              label: Text(
                isFirst ? 'Continue' : 'Generate Test',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ── Shared Arctic Helpers ───────────────────────────────────────────────

  Widget _arcticSectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.lightCyan,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: TeacherArcticPalette.cardBorder),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 19,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: TeacherArcticPalette.s16),
          child,
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: TeacherArcticPalette.primaryText,
          fontSize: 13,
        ),
      ),
    );
  }

  /// Multiple division selector with "All" and individual selectable pills.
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
              color: TeacherArcticPalette.primaryTeal,
            ),
            const SizedBox(width: 8),
            const Text(
              'Division',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: TeacherArcticPalette.primaryText,
              ),
            ),
            const Spacer(),
            if (!isAllSelected && selectedDivisions.isNotEmpty)
              TeacherStatusBadge(
                label: selectedDivisions.length == 1
                    ? 'Div ${sortedSelected.first}'
                    : 'Div ${sortedSelected.join(', ')}',
                foreground: TeacherArcticPalette.primaryTeal,
                background: TeacherArcticPalette.lightCyan,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TeacherChoiceChip(
              label: 'All',
              selected: isAllSelected,
              onTap: () => setState(() => selectedDivisions.clear()),
            ),
            ..._currentAllowedDivisions.map((div) {
              final isSelected =
                  !isAllSelected && selectedDivisions.contains(div);
              return TeacherChoiceChip(
                label: div,
                selected: isSelected,
                icon: isSelected ? AppIcons.check : null,
                onTap: () {
                  setState(() {
                    if (isAllSelected) {
                      selectedDivisions = {div};
                    } else if (selectedDivisions.contains(div)) {
                      selectedDivisions.remove(div);
                    } else {
                      selectedDivisions.add(div);
                      if (selectedDivisions.length ==
                          _currentAllowedDivisions.length) {
                        selectedDivisions.clear();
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
            Icon(icon, size: 16, color: TeacherArcticPalette.primaryTeal),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: TeacherArcticPalette.primaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options
              .map(
                (opt) => TeacherChoiceChip(
                  label: opt,
                  selected: opt == selected,
                  onTap: () => onSelect(opt),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildSegmentedButton(
    List<String> options,
    String? selected,
    Function(String) onSelect,
  ) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.softSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = opt == selected;
          return Expanded(
            child: Material(
              color: isSelected
                  ? TeacherArcticPalette.primaryTeal
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                onTap: () => onSelect(opt),
                borderRadius: BorderRadius.circular(9),
                mouseCursor: SystemMouseCursors.click,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 6,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      opt,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13,
                        color: isSelected
                            ? Colors.white
                            : TeacherArcticPalette.secondaryText,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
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
