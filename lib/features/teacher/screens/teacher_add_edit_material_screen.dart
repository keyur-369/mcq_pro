import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/services/google_drive_upload_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/study_material.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:url_launcher/url_launcher.dart';

class TeacherAddEditMaterialScreen extends StatefulWidget {
  final StudyMaterial? material;
  final String? initialMaterialType;

  const TeacherAddEditMaterialScreen({
    super.key,
    this.material,
    this.initialMaterialType,
  });

  @override
  State<TeacherAddEditMaterialScreen> createState() =>
      _TeacherAddEditMaterialScreenState();
}

class _TeacherAddEditMaterialScreenState
    extends State<TeacherAddEditMaterialScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = SupabaseService();

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _youtubeUrlController;
  late String _materialType; // 'drive' | 'youtube'

  // Selected local file to upload to Google Drive
  Uint8List? _selectedFileBytes;
  String? _selectedFileName;
  int? _selectedFileSize;
  String? _existingDriveUrl;

  bool _isLoadingAssignments = true;
  bool _isSaving = false;
  bool _isUploadingToDrive = false;
  List<TeacherAssignment> _assignments = [];

  // Strictly assigned selections
  String? _selectedSubject;
  String? _selectedStandard;
  String? _selectedDivision;
  String? _selectedMedium;
  String? _selectedInstitution;
  String _selectedGroup = 'all'; // 'all', 'Biology', 'Math'

  // Student specific targeting
  bool _targetSpecificStudents = false;
  List<AppUser> _eligibleStudents = [];
  bool _isLoadingStudents = false;
  final Set<String> _selectedStudentIds = {};

  @override
  void initState() {
    super.initState();
    final m = widget.material;
    _titleController = TextEditingController(text: m?.title ?? '');
    _descriptionController = TextEditingController(text: m?.description ?? '');
    _materialType = m != null
        ? (m.isYouTube ? 'youtube' : 'drive')
        : (widget.initialMaterialType == 'youtube' ? 'youtube' : 'drive');
    _youtubeUrlController = TextEditingController(
      text: (m != null && m.isYouTube) ? m.url : '',
    );

    if (m != null) {
      _existingDriveUrl = m.isDrive ? m.url : null;
      _selectedSubject = m.subject;
      _selectedStandard = m.standard;
      _selectedDivision = m.division;
      _selectedMedium = m.medium;
      _selectedInstitution = m.institution;
      _selectedGroup = m.studentGroup;
      if (m.assignedStudentIds != null && m.assignedStudentIds!.isNotEmpty) {
        _targetSpecificStudents = true;
        _selectedStudentIds.addAll(m.assignedStudentIds!);
      }
    }

    _loadTeacherAssignments();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _youtubeUrlController.dispose();
    super.dispose();
  }

  bool get _isEditing => widget.material != null;

  Future<void> _loadTeacherAssignments() async {
    setState(() => _isLoadingAssignments = true);
    final user = _supabase.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoadingAssignments = false);
      return;
    }

    try {
      final list = await _supabase.getTeacherAssignments(user.id);
      if (mounted) {
        setState(() {
          _assignments = list;
          _isLoadingAssignments = false;

          // If adding new, auto-select first valid assigned combination
          if (!_isEditing && _assignments.isNotEmpty) {
            final first = _assignments.first;
            _selectedInstitution = first.institution;
            _selectedSubject = first.subject;
            _selectedStandard = first.standard;
            _selectedDivision = first.division;
            _selectedMedium = first.medium;
            _autoAdjustGroupForSubject(_selectedSubject);
          }
        });

        if (_targetSpecificStudents ||
            (_selectedStandard != null && _selectedDivision != null)) {
          _loadEligibleStudents();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingAssignments = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load teaching assignments: $e'),
            backgroundColor: TeacherArcticPalette.errorRed,
          ),
        );
      }
    }
  }

  void _autoAdjustGroupForSubject(String? subject) {
    if (subject == null) return;
    final sub = subject.toLowerCase();
    if (sub.contains('bio')) {
      _selectedGroup = 'Biology';
    } else if (sub.contains('math')) {
      _selectedGroup = 'Math';
    } else {
      _selectedGroup = 'all';
    }
  }

  // Filtered assigned options
  List<String> get _assignedSubjects {
    return _assignments.map((a) => a.subject).toSet().toList();
  }

  List<String> get _assignedStandards {
    if (_selectedSubject == null) return [];
    final stds = _assignments
        .where((a) => a.subject == _selectedSubject)
        .map((a) => a.standard)
        .toSet()
        .toList();
    if (stds.isEmpty) return [];
    return ['all', ...stds];
  }

  List<String> get _assignedDivisions {
    if (_selectedSubject == null || _selectedStandard == null) return [];
    final divs = _assignments
        .where(
          (a) =>
              a.subject == _selectedSubject &&
              (_selectedStandard == 'all' || a.standard == _selectedStandard),
        )
        .map((a) => a.division)
        .toSet()
        .toList();
    if (divs.isEmpty) return [];
    return ['all', ...divs];
  }

  List<String> get _assignedMediums {
    if (_selectedSubject == null ||
        _selectedStandard == null ||
        _selectedDivision == null) {
      return [];
    }
    return _assignments
        .where(
          (a) =>
              a.subject == _selectedSubject &&
              (_selectedStandard == 'all' || a.standard == _selectedStandard) &&
              (_selectedDivision == 'all' || a.division == _selectedDivision),
        )
        .map((a) => a.medium)
        .toSet()
        .toList();
  }

  void _onSectionChanged() {
    // Find matching assignment to auto-sync institution
    final matching = _assignments.firstWhere(
      (a) =>
          a.subject == _selectedSubject &&
          (_selectedStandard == 'all' || a.standard == _selectedStandard) &&
          (_selectedDivision == 'all' || a.division == _selectedDivision) &&
          a.medium == _selectedMedium,
      orElse: () => _assignments.isNotEmpty
          ? _assignments.first
          : TeacherAssignment(
              teacherId: '',
              standard: '',
              division: '',
              medium: '',
              subject: '',
            ),
    );
    if (matching.institution.isNotEmpty) {
      _selectedInstitution = matching.institution;
    }
    _autoAdjustGroupForSubject(_selectedSubject);

    if (_targetSpecificStudents) {
      _loadEligibleStudents();
    }
  }

  Future<void> _loadEligibleStudents() async {
    if (_selectedStandard == null ||
        _selectedDivision == null ||
        _selectedMedium == null)
      return;

    setState(() => _isLoadingStudents = true);
    try {
      final list = await _supabase.getStudentsForSection(
        institution: _selectedInstitution ?? 'Sharda Mandir',
        standard: _selectedStandard!,
        division: _selectedDivision!,
        medium: _selectedMedium!,
        studentGroup: _selectedGroup,
      );

      if (mounted) {
        setState(() {
          _eligibleStudents = list;
          _isLoadingStudents = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingStudents = false);
      }
    }
  }

  void _showStudentSelectionDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final filtered = _eligibleStudents.where((s) {
              final q = searchQuery.toLowerCase();
              if (q.isEmpty) return true;
              final name = (s.name ?? '').toLowerCase();
              final roll = (s.rollNo ?? '').toLowerCase();
              return name.contains(q) || roll.contains(q);
            }).toList();

            final allSelected =
                filtered.isNotEmpty &&
                filtered.every((s) => _selectedStudentIds.contains(s.id));

            return AlertDialog(
              title: Row(
                children: [
                  const Icon(
                    AppIcons.peopleAlt,
                    color: TeacherArcticPalette.primaryTeal,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Select Eligible Students',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${_selectedStudentIds.length} chosen',
                    style: const TextStyle(
                      fontSize: 12,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 400,
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search by student name or roll...',
                        prefixIcon: const Icon(AppIcons.searchPlain, size: 20),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (val) {
                        setDialogState(() => searchQuery = val.trim());
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          icon: Icon(
                            allSelected
                                ? AppIcons.deselect
                                : AppIcons.selectAll,
                            size: 16,
                          ),
                          label: Text(
                            allSelected
                                ? 'Deselect All'
                                : 'Select All Filtered',
                          ),
                          onPressed: () {
                            setDialogState(() {
                              setState(() {
                                if (allSelected) {
                                  for (var s in filtered) {
                                    _selectedStudentIds.remove(s.id);
                                  }
                                } else {
                                  for (var s in filtered) {
                                    _selectedStudentIds.add(s.id);
                                  }
                                }
                              });
                            });
                          },
                        ),
                        Text(
                          'Total: ${_eligibleStudents.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                'No enrolled students found matching this section.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: TeacherArcticPalette.secondaryText,
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (c, i) {
                                final student = filtered[i];
                                final isChecked = _selectedStudentIds.contains(
                                  student.id,
                                );
                                return CheckboxListTile(
                                  dense: true,
                                  title: Text(
                                    student.name ?? 'Student',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Roll: ${student.rollNo ?? "N/A"} • Group: ${student.studentGroup ?? "Both"}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  value: isChecked,
                                  onChanged: (val) {
                                    setDialogState(() {
                                      setState(() {
                                        if (val == true) {
                                          _selectedStudentIds.add(student.id);
                                        } else {
                                          _selectedStudentIds.remove(
                                            student.id,
                                          );
                                        }
                                      });
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TeacherArcticPalette.primaryTeal,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not read the selected file. Please try another file.',
              ),
              backgroundColor: TeacherArcticPalette.errorRed,
            ),
          );
        }
        return;
      }

      if (bytes.length > GoogleDriveUploadService.maxFileSizeBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'File is too large (${GoogleDriveUploadService.formatFileSize(bytes.length)}). Maximum allowed size is 35 MB.',
              ),
              backgroundColor: TeacherArcticPalette.errorRed,
            ),
          );
        }
        return;
      }

      setState(() {
        _selectedFileBytes = bytes;
        _selectedFileName = file.name;
        _selectedFileSize = bytes.length;
      });

      // Auto-fill title if empty
      if (_titleController.text.trim().isEmpty) {
        final dotIdx = file.name.lastIndexOf('.');
        final baseName = dotIdx > 0
            ? file.name.substring(0, dotIdx)
            : file.name;
        _titleController.text = baseName.replaceAll('_', ' ');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick file: $e'),
            backgroundColor: TeacherArcticPalette.errorRed,
          ),
        );
      }
    }
  }

  void _clearSelectedFile() {
    setState(() {
      _selectedFileBytes = null;
      _selectedFileName = null;
      _selectedFileSize = null;
    });
  }

  Future<void> _openExistingDriveFile() async {
    final rawUrl = _existingDriveUrl?.trim() ?? '';
    if (rawUrl.isEmpty) return;

    var normalized = rawUrl;
    if (!normalized.startsWith('http://') &&
        !normalized.startsWith('https://')) {
      normalized = 'https://$normalized';
    }

    final uri = Uri.tryParse(normalized);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid Drive URL'),
          backgroundColor: TeacherArcticPalette.errorRed,
        ),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the file in browser'),
            backgroundColor: TeacherArcticPalette.errorRed,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open file: $e'),
            backgroundColor: TeacherArcticPalette.errorRed,
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final isYouTube = _materialType == 'youtube';
    final rawYouTubeUrl = _youtubeUrlController.text.trim();
    final hasNewFile = _selectedFileBytes != null && _selectedFileName != null;
    final hasExistingFile =
        _isEditing &&
        widget.material!.isDrive &&
        _existingDriveUrl != null &&
        _existingDriveUrl!.trim().isNotEmpty;

    if (isYouTube) {
      if (rawYouTubeUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a YouTube video or playlist link'),
            backgroundColor: TeacherArcticPalette.errorRed,
          ),
        );
        return;
      }
    } else if (!hasNewFile && !hasExistingFile) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select a file (PDF, DOC, Image, etc.) to upload to Google Drive',
          ),
          backgroundColor: TeacherArcticPalette.errorRed,
        ),
      );
      return;
    }

    if (_selectedSubject == null ||
        _selectedStandard == null ||
        _selectedDivision == null ||
        _selectedMedium == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select an assigned Subject, Standard, Division, and Medium',
          ),
          backgroundColor: TeacherArcticPalette.errorRed,
        ),
      );
      return;
    }

    if (_targetSpecificStudents && _selectedStudentIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You selected "Specific Students" but haven\'t chosen any students yet.',
          ),
          backgroundColor: TeacherArcticPalette.errorRed,
        ),
      );
      return;
    }

    final user = _supabase.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication error: teacher not logged in'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _isUploadingToDrive = !isYouTube && hasNewFile;
    });

    try {
      String finalUrl;
      if (isYouTube) {
        finalUrl = rawYouTubeUrl;
        if (!finalUrl.startsWith('http://') &&
            !finalUrl.startsWith('https://')) {
          finalUrl = 'https://$finalUrl';
        }
      } else if (hasNewFile) {
        final driveResult = await GoogleDriveUploadService.uploadFile(
          bytes: _selectedFileBytes!,
          fileName: _selectedFileName!,
          folderName: '$_selectedSubject - Std $_selectedStandard',
        );
        finalUrl = driveResult.webViewLink;
        if (mounted) {
          setState(() => _isUploadingToDrive = false);
        }
      } else {
        finalUrl = _existingDriveUrl!.trim();
      }

      final teacherName =
          user.userMetadata?['name'] as String? ??
          user.userMetadata?['full_name'] as String? ??
          'Teacher';

      final assignedList = _targetSpecificStudents
          ? _selectedStudentIds.toList()
          : null;

      if (_isEditing) {
        final updated = widget.material!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          url: finalUrl,
          materialType: isYouTube ? 'youtube' : 'drive',
          subject: _selectedSubject!,
          standard: _selectedStandard!,
          medium: _selectedMedium!,
          division: _selectedDivision!,
          studentGroup: _selectedGroup,
          institution: _selectedInstitution ?? 'Sharda Mandir',
          assignedStudentIds: assignedList,
          updatedAt: DateTime.now(),
        );
        await _supabase.updateStudyMaterial(updated);
      } else {
        final newMaterial = StudyMaterial(
          id: '',
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          url: finalUrl,
          materialType: isYouTube ? 'youtube' : 'drive',
          subject: _selectedSubject!,
          teacherId: user.id,
          teacherName: teacherName,
          standard: _selectedStandard!,
          medium: _selectedMedium!,
          division: _selectedDivision!,
          studentGroup: _selectedGroup,
          institution: _selectedInstitution ?? 'Sharda Mandir',
          assignedStudentIds: assignedList,
          createdAt: DateTime.now(),
        );
        await _supabase.createStudyMaterial(newMaterial);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Material updated successfully'
                  : (isYouTube
                      ? 'YouTube link shared with students!'
                      : 'File uploaded to Google Drive & shared with students!'),
            ),
            backgroundColor: TeacherArcticPalette.successGreen,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload/save: $e'),
            backgroundColor: TeacherArcticPalette.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _isUploadingToDrive = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeacherPageScaffold(
      title: _isEditing ? 'Edit Study Material' : 'Add Study Material',
      subtitle: _materialType == 'youtube'
          ? 'Share YouTube video links & target assigned students'
          : 'Upload to Google Drive & target assigned students',
      headerIcon: _materialType == 'youtube'
          ? AppIcons.playCircleFill
          : AppIcons.cloudUpload,
      maxContentWidth: 960,
      actions: [
        if (!_isSaving && !_isLoadingAssignments && _assignments.isNotEmpty)
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(AppIcons.check, size: 17),
            label: const Text(
              'Save',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
      ],
      body: _isLoadingAssignments
          ? const Center(
              child: SpinKitFadingCircle(
                color: TeacherArcticPalette.primaryTeal,
                size: 44,
              ),
            )
          : _assignments.isEmpty
          ? _buildNoAssignmentsView()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSourceTypeSelector(),
                    const SizedBox(height: 16),
                    if (_materialType == 'youtube')
                      _buildYouTubeLinkCard()
                    else
                      _buildFileUploadCard(),
                    const SizedBox(height: 16),
                    _buildDetailsCard(),
                    const SizedBox(height: 16),
                    _buildAssignedScopeCard(),
                    const SizedBox(height: 16),
                    _buildStudentTargetCard(),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TeacherArcticPalette.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSaving
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SpinKitThreeBounce(
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    _isUploadingToDrive
                                        ? 'Uploading to Google Drive...'
                                        : 'Saving material...',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                _isEditing
                                    ? 'Update Study Material'
                                    : (_materialType == 'youtube'
                                        ? 'Share YouTube Link'
                                        : 'Upload to Drive & Share'),
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _arcticCard({required Widget child, EdgeInsetsGeometry padding = const EdgeInsets.all(16)}) { return Container(padding: padding, decoration: BoxDecoration(color: TeacherArcticPalette.cardBackground, borderRadius: BorderRadius.circular(16), border: Border.all(color: TeacherArcticPalette.cardBorder), boxShadow: TeacherArcticPalette.cardShadow), child: child); }

  Widget _buildNoAssignmentsView() {
    return TeacherEmptyStatePanel(
      icon: AppIcons.assignmentLate,
      title: 'No Teaching Assignments Found',
      message:
          'You can only upload and share study materials for subjects, standards, and divisions assigned to you by the Admin.',
      actionLabel: 'Back to Dashboard',
      onAction: () => Navigator.pop(context),
    );
  }

  IconData _fileIconForName(String fileName) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    if (ext == 'pdf') return AppIcons.pdf;
    if (ext == 'doc' || ext == 'docx' || ext == 'txt' || ext == 'rtf') {
      return AppIcons.description;
    }
    if (ext == 'ppt' || ext == 'pptx') return AppIcons.slideshow;
    if (ext == 'xls' || ext == 'xlsx' || ext == 'csv')
      return AppIcons.tableChart;
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'].contains(ext)) {
      return AppIcons.image;
    }
    if (ext == 'mp4' || ext == 'mov' || ext == 'avi') return AppIcons.videoFile;
    return AppIcons.file;
  }

  Color _fileColorForName(String fileName) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    if (ext == 'pdf') return Colors.red;
    if (ext == 'doc' || ext == 'docx') return Colors.blue;
    if (ext == 'ppt' || ext == 'pptx') return Colors.deepOrange;
    if (ext == 'xls' || ext == 'xlsx' || ext == 'csv') return Colors.teal;
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'].contains(ext)) {
      return Colors.green;
    }
    return TeacherArcticPalette.primaryTeal;
  }

  Widget _buildSourceTypeSelector() {
    final isDrive = _materialType == 'drive';
    final isYouTube = _materialType == 'youtube';

    return _arcticCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Material Source',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: TeacherArcticPalette.primaryText,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isSaving
                      ? null
                      : () => setState(() => _materialType = 'drive'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isDrive
                          ? TeacherArcticPalette.primaryBlue.withValues(alpha: 0.1)
                          : TeacherArcticPalette.softSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDrive
                            ? TeacherArcticPalette.primaryBlue
                            : TeacherArcticPalette.cardBorder,
                        width: isDrive ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppIcons.addToDrive,
                          size: 18,
                          color: isDrive
                              ? TeacherArcticPalette.primaryBlue
                              : TeacherArcticPalette.secondaryText,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Google Drive',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: isDrive
                                ? TeacherArcticPalette.primaryBlue
                                : TeacherArcticPalette.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isSaving
                      ? null
                      : () => setState(() => _materialType = 'youtube'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isYouTube
                          ? const Color(0xFFEF4444).withValues(alpha: 0.1)
                          : TeacherArcticPalette.softSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isYouTube
                            ? const Color(0xFFEF4444)
                            : TeacherArcticPalette.cardBorder,
                        width: isYouTube ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppIcons.playCircleFill,
                          size: 18,
                          color: isYouTube
                              ? const Color(0xFFEF4444)
                              : TeacherArcticPalette.secondaryText,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'YouTube Link',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: isYouTube
                                ? const Color(0xFFEF4444)
                                : TeacherArcticPalette.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildYouTubeLinkCard() {
    const ytRed = Color(0xFFEF4444);

    return _arcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ytRed.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.playCircleFill,
                  color: ytRed,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YouTube Video Link',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Paste a YouTube video or playlist URL for your students',
                      style: TextStyle(
                        fontSize: 12,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ytRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: ytRed),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(AppIcons.playCircleFill, color: ytRed, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'YouTube',
                      style: TextStyle(
                        color: ytRed,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _youtubeUrlController,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            decoration: TeacherArcticPalette.inputDecoration(
              labelText: 'YouTube URL *',
              hintText: 'https://www.youtube.com/watch?v=...',
              prefixIcon: AppIcons.link,
              suffixIcon: _youtubeUrlController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(AppIcons.close, size: 18),
                      tooltip: 'Clear Link',
                      onPressed: () {
                        _youtubeUrlController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            validator: (val) {
              if (_materialType != 'youtube') return null;
              final raw = (val ?? '').trim();
              if (raw.isEmpty) {
                return 'Please enter a YouTube URL';
              }
              final lower = raw.toLowerCase();
              if (!lower.contains('youtube.com') &&
                  !lower.contains('youtu.be')) {
                return 'Please enter a valid YouTube link (youtube.com or youtu.be)';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFileUploadCard() {
    final hasNewFile = _selectedFileBytes != null && _selectedFileName != null;
    final hasExistingFile =
        _isEditing &&
        _existingDriveUrl != null &&
        _existingDriveUrl!.trim().isNotEmpty;

    return _arcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.cloudUpload,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload Study File',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Upload PDF, DOC, Image, PPT, etc. to Google Drive',
                      style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.blue),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(AppIcons.addToDrive, color: Colors.blue, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Google Drive',
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!GoogleDriveUploadService.isConfigured) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.warningAmber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: TeacherArcticPalette.warningAmber.withValues(alpha: 0.5),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.warning, color: TeacherArcticPalette.warningAmber, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Google Drive Web App URL is not configured yet. Deploy supabase/google_drive_upload_script.gs and paste its URL into GoogleDriveUploadService.scriptWebAppUrl.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (hasNewFile) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _fileColorForName(
                  _selectedFileName!,
                ).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _fileColorForName(
                    _selectedFileName!,
                  ).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _fileColorForName(
                        _selectedFileName!,
                      ).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _fileIconForName(_selectedFileName!),
                      color: _fileColorForName(_selectedFileName!),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedFileName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${GoogleDriveUploadService.formatFileSize(_selectedFileSize ?? 0)} • Ready to upload to Drive',
                          style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      AppIcons.swapHoriz,
                      color: TeacherArcticPalette.primaryTeal,
                    ),
                    tooltip: 'Change File',
                    onPressed: _isSaving ? null : _pickFile,
                  ),
                  IconButton(
                    icon: const Icon(AppIcons.close, color: TeacherArcticPalette.errorRed),
                    tooltip: 'Remove File',
                    onPressed: _isSaving ? null : _clearSelectedFile,
                  ),
                ],
              ),
            ),
          ] else if (hasExistingFile) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      AppIcons.cloudDone,
                      color: Colors.blue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'File uploaded to Google Drive',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Keep current file or tap Replace to upload a new one',
                          style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(AppIcons.openInNew, color: Colors.blue),
                    tooltip: 'Open in Google Drive',
                    onPressed: _openExistingDriveFile,
                  ),
                  TextButton(
                    onPressed: _isSaving ? null : _pickFile,
                    child: const Text('Replace'),
                  ),
                ],
              ),
            ),
          ] else ...[
            InkWell(
              onTap: _isSaving ? null : _pickFile,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 26,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        AppIcons.uploadFile,
                        color: TeacherArcticPalette.primaryTeal,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Tap to Choose File',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: TeacherArcticPalette.primaryTeal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'PDF, DOC, DOCX, PPT, XLS, Images (JPG, PNG) • Max 35 MB',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Tip: Selected files are uploaded directly to Google Drive and shared with your students.',
            style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    return _arcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Material Information',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: 'Title *',
              hintText: 'e.g. Chapter 4 Motion in a Plane - PYQ Notes',
              prefixIcon: const Icon(AppIcons.title),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty)
                return 'Please provide a title';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descriptionController,
            decoration: InputDecoration(
              labelText: 'Instructions / Description (Optional)',
              hintText:
                  'Add instructions, topics covered, homework questions...',
              prefixIcon: const Icon(AppIcons.notes),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedScopeCard() {
    final subjects = _assignedSubjects;
    final standards = _assignedStandards;
    final divisions = _assignedDivisions;
    final mediums = _assignedMediums;

    return _arcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.verifiedUser,
                color: TeacherArcticPalette.primaryTeal,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Assigned Class & Subject Scope',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              if (_selectedInstitution != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _selectedInstitution!,
                    style: const TextStyle(
                      color: TeacherArcticPalette.primaryTeal,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Options are restricted strictly to your assigned teaching classes.',
            style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
          ),
          const SizedBox(height: 16),

          // 1. Assigned Subject Dropdown
          DropdownButtonFormField<String>(
            isExpanded: true,
            value:
                _selectedSubject != null && subjects.contains(_selectedSubject)
                ? _selectedSubject
                : null,
            decoration: InputDecoration(
              labelText: 'Assigned Subject *',
              prefixIcon: const Icon(AppIcons.menuBook),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: subjects
                .map(
                  (sub) => DropdownMenuItem(
                    value: sub,
                    child: Text(sub, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedSubject = val;
                  // reset standard/division/medium if no longer valid
                  final validStds = _assignedStandards;
                  if (!validStds.contains(_selectedStandard)) {
                    _selectedStandard = validStds.isNotEmpty
                        ? validStds.first
                        : null;
                  }
                  final validDivs = _assignedDivisions;
                  if (!validDivs.contains(_selectedDivision)) {
                    _selectedDivision = validDivs.isNotEmpty
                        ? validDivs.first
                        : null;
                  }
                  final validMeds = _assignedMediums;
                  if (!validMeds.contains(_selectedMedium)) {
                    _selectedMedium = validMeds.isNotEmpty
                        ? validMeds.first
                        : null;
                  }
                  _onSectionChanged();
                });
              }
            },
            validator: (v) =>
                v == null ? 'Please choose your assigned subject' : null,
          ),
          const SizedBox(height: 14),

          // 2. Standard & Medium in a row
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value:
                      _selectedStandard != null &&
                          standards.contains(_selectedStandard)
                      ? _selectedStandard
                      : null,
                  decoration: InputDecoration(
                    labelText: 'Standard *',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: standards
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s == 'all' ? 'All Std' : 'Std $s',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedStandard = val;
                        final validDivs = _assignedDivisions;
                        if (!validDivs.contains(_selectedDivision)) {
                          _selectedDivision = validDivs.isNotEmpty
                              ? validDivs.first
                              : null;
                        }
                        final validMeds = _assignedMediums;
                        if (!validMeds.contains(_selectedMedium)) {
                          _selectedMedium = validMeds.isNotEmpty
                              ? validMeds.first
                              : null;
                        }
                        _onSectionChanged();
                      });
                    }
                  },
                  validator: (v) => v == null ? 'Required' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value:
                      _selectedMedium != null &&
                          mediums.contains(_selectedMedium)
                      ? _selectedMedium
                      : null,
                  decoration: InputDecoration(
                    labelText: 'Medium *',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: mediums
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedMedium = val;
                        _onSectionChanged();
                      });
                    }
                  },
                  validator: (v) => v == null ? 'Required' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3. Division & Group in a row
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value:
                      _selectedDivision != null &&
                          divisions.contains(_selectedDivision)
                      ? _selectedDivision
                      : null,
                  decoration: InputDecoration(
                    labelText: 'Division *',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: divisions
                      .map(
                        (d) => DropdownMenuItem(
                          value: d,
                          child: Text(
                            d == 'all' ? 'All Div' : 'Div $d',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedDivision = val;
                        _onSectionChanged();
                      });
                    }
                  },
                  validator: (v) => v == null ? 'Required' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _selectedGroup,
                  decoration: InputDecoration(
                    labelText: 'Stream Group *',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text(
                        'Both (Bio & Math)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'Biology',
                      child: Text(
                        'Biology Group',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'Math',
                      child: Text(
                        'Math Group',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedGroup = val;
                        _onSectionChanged();
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStudentTargetCard() {
    return _arcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Student Assignment Scope',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 6),
          const Text(
            'Choose whether all enrolled students in this section receive this material, or only selected individuals.',
            style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
          ),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('All Section Students'),
                icon: Icon(AppIcons.groups),
              ),
              ButtonSegment(
                value: true,
                label: Text('Selected Students'),
                icon: Icon(AppIcons.personPin),
              ),
            ],
            selected: {_targetSpecificStudents},
            onSelectionChanged: (val) {
              setState(() {
                _targetSpecificStudents = val.first;
                if (_targetSpecificStudents && _eligibleStudents.isEmpty) {
                  _loadEligibleStudents();
                }
              });
            },
          ),
          if (_targetSpecificStudents) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedStudentIds.isEmpty
                              ? 'No students selected yet'
                              : '${_selectedStudentIds.length} student(s) selected',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isLoadingStudents
                              ? 'Loading student list...'
                              : 'Total ${_eligibleStudents.length} students enrolled in this section',
                          style: TextStyle(fontSize: 12, color: TeacherArcticPalette.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isLoadingStudents
                        ? null
                        : _showStudentSelectionDialog,
                    icon: const Icon(AppIcons.checklist, size: 16),
                    label: const Text('Pick Students'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TeacherArcticPalette.primaryTeal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
