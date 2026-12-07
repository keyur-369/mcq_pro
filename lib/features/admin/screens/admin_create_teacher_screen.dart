import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/utils/academic_year_utils.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/teacher_form_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/institution_config.dart';

/// Responsive Arctic Ice screen for creating a teacher account or editing
/// an existing teacher's academic teaching scopes across Mobile, Tablet, and Web.
class AdminCreateTeacherScreen extends StatefulWidget {
  final AppUser? teacher;
  const AdminCreateTeacherScreen({super.key, this.teacher});

  @override
  State<AdminCreateTeacherScreen> createState() =>
      _AdminCreateTeacherScreenState();
}

class _AdminCreateTeacherScreenState extends State<AdminCreateTeacherScreen> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final Set<String> _selectedStandards = {'11', '12'};
  final Map<String, Set<String>> _standardDivisions = {'11': {}, '12': {}};
  final Set<String> _selectedMediums = {'English'};
  final Set<String> _selectedSubjects = {'Physics', 'Chemistry'};

  List<InstitutionConfig> _institutions = InstitutionConfig.defaultInstitutions;
  String? _selectedInstitution;
  late List<String> _availableAcademicYears;
  String _selectedAcademicYear = '2026-2027';

  bool _isLoading = false;
  bool _isLoadingScopes = false;
  bool _obscurePassword = false;
  bool _copiedRecently = false;
  Timer? _copyFeedbackTimer;

  String? _backendEmailError;
  Map<String, String> _scopeValidationErrors = const {};

  bool get isEditing => widget.teacher != null;

  InstitutionConfig? get _currentInstitutionConfig {
    if (_selectedInstitution == null) return null;
    for (final i in _institutions) {
      if (i.name.toLowerCase() == _selectedInstitution!.toLowerCase()) {
        return i;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadInstitutions();
    _availableAcademicYears = AcademicYearUtils.getDynamicAcademicYears(
      extraYear: widget.teacher?.academicYear,
    );

    if (isEditing) {
      _nameController.text = widget.teacher!.name ?? '';
      _emailController.text = widget.teacher!.email;
      _passwordController.text = widget.teacher!.temporaryPassword ?? '';

      final inst = (widget.teacher!.institution ?? '').trim();
      if (inst.isNotEmpty) {
        _selectedInstitution = inst;
      }

      if (widget.teacher!.academicYear != null &&
          widget.teacher!.academicYear!.isNotEmpty) {
        _selectedAcademicYear = widget.teacher!.academicYear!;
        if (!_availableAcademicYears.contains(_selectedAcademicYear)) {
          _availableAcademicYears.add(_selectedAcademicYear);
          _availableAcademicYears.sort();
        }
      }

      _loadTeacherAssignments();
    } else {
      if (_availableAcademicYears.contains('2026-2027')) {
        _selectedAcademicYear = '2026-2027';
      } else {
        _selectedAcademicYear = AcademicYearUtils.getCurrentAcademicYear();
      }
      _generateRandomPassword(triggerState: false);
    }
  }

  @override
  void dispose() {
    _copyFeedbackTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickAcademicYearFromCalendar() async {
    final now = DateTime.now();
    int initialYear = now.year;
    final match = RegExp(r'^(\d{4})').firstMatch(_selectedAcademicYear);
    if (match != null) {
      final parsed = int.tryParse(match.group(1)!);
      if (parsed != null && parsed >= 2020 && parsed <= 2045) {
        initialYear = parsed;
      }
    }

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(initialYear, 6),
      firstDate: DateTime(2020),
      lastDate: DateTime(2045),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Select Start Year of Academic Session',
    );

    if (pickedDate != null) {
      final formatted = AcademicYearUtils.formatFromStartYear(pickedDate.year);
      setState(() {
        if (!_availableAcademicYears.contains(formatted)) {
          _availableAcademicYears.add(formatted);
          _availableAcademicYears.sort();
        }
        _selectedAcademicYear = formatted;
      });
    }
  }

  Future<void> _showCustomYearDialog() async {
    final controller = TextEditingController(
      text: AcademicYearUtils.getCurrentAcademicYear(),
    );
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          backgroundColor: AdminArcticPalette.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
          ),
          title: const Text(
            'Add Academic Year / Batch',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter academic session batch (e.g. 2028-2029 or 2029-2030):',
                style: AppTextStyles.supporting,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Academic Year',
                  hintText: 'YYYY-YYYY',
                  prefixIcon: Icon(AppIcons.schoolOutline),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isNotEmpty) {
                  Navigator.pop(ctx, text);
                }
              },
              child: const Text('Add & Select'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (res != null && res.isNotEmpty) {
      setState(() {
        if (!_availableAcademicYears.contains(res)) {
          _availableAcademicYears.add(res);
          _availableAcademicYears.sort();
        }
        _selectedAcademicYear = res;
      });
    }
  }

  void _generateRandomPassword({bool triggerState = true}) {
    // Use clear alphanumeric characters (no confusing symbols like #, !, @)
    const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    final pass = List.generate(
      8,
      (_) => chars[rnd.nextInt(chars.length)],
    ).join();
    _passwordController.text = pass;
    if (triggerState && mounted) {
      _copyFeedbackTimer?.cancel();
      setState(() => _copiedRecently = false);
    }
  }

  void _copyPassword() {
    final pw = _passwordController.text;
    if (pw.isEmpty) return;

    Clipboard.setData(ClipboardData(text: pw));
    _copyFeedbackTimer?.cancel();
    setState(() => _copiedRecently = true);
    _copyFeedbackTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedRecently = false);
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Password copied to clipboard'),
          backgroundColor: AdminArcticPalette.success,
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _loadTeacherAssignments() async {
    if (widget.teacher == null) return;
    setState(() => _isLoadingScopes = true);
    try {
      final assignments = await SupabaseService().getTeacherAssignments(
        widget.teacher!.id,
      );
      if (assignments.isNotEmpty && mounted) {
        setState(() {
          _selectedStandards.clear();
          _standardDivisions.clear();
          _selectedMediums.clear();
          _selectedSubjects.clear();

          for (final a in assignments) {
            if (a.standard.isNotEmpty) {
              _selectedStandards.add(a.standard);
              if (a.division.isNotEmpty) {
                _standardDivisions
                    .putIfAbsent(a.standard, () => <String>{})
                    .add(a.division);
              }
            }
            if (a.medium.isNotEmpty) _selectedMediums.add(a.medium);
            if (a.subject.isNotEmpty) _selectedSubjects.add(a.subject);
          }

          for (final std in _selectedStandards) {
            _standardDivisions.putIfAbsent(std, () => <String>{});
          }

          if (assignments.first.institution.isNotEmpty) {
            _selectedInstitution = assignments.first.institution.trim();
          }
          if (assignments.first.academicYear.isNotEmpty) {
            _selectedAcademicYear = assignments.first.academicYear;
            if (!_availableAcademicYears.contains(_selectedAcademicYear)) {
              _availableAcademicYears.add(_selectedAcademicYear);
              _availableAcademicYears.sort();
            }
          }

          if (_selectedMediums.contains('Gujarati') &&
              _selectedMediums.contains('English')) {
            _selectedMediums.clear();
            _selectedMediums.add('Both');
          }

          final allowedDivs = _currentInstitutionConfig?.divisions
              .map((d) => d.toUpperCase())
              .toSet();
          if (allowedDivs != null && allowedDivs.isNotEmpty) {
            for (final std in _selectedStandards) {
              _standardDivisions[std]?.removeWhere(
                (d) => !allowedDivs.contains(d.toUpperCase()),
              );
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading teacher assignments: $e');
    } finally {
      if (mounted) setState(() => _isLoadingScopes = false);
    }
  }

  Future<void> _loadInstitutions() async {
    final list = await SupabaseService().getInstitutions();
    if (!mounted || list.isEmpty) return;
    setState(() {
      _institutions = list;
    });
  }

  List<Map<String, String>> get _divisionOptions {
    final cfg = _currentInstitutionConfig;
    if (cfg != null) {
      return cfg.divisions
          .map(
            (d) => {
              'val': d,
              'label': d.toUpperCase() == 'ACC' ? 'ACC' : 'Div $d',
            },
          )
          .toList();
    }
    if (_selectedInstitution == 'Sharda Mandir') {
      return const [
        {'val': 'A', 'label': 'Div A'},
        {'val': 'B', 'label': 'Div B'},
        {'val': 'C', 'label': 'Div C'},
      ];
    } else if (_selectedInstitution == 'Tuition ACC') {
      return const [
        {'val': 'ACC', 'label': 'ACC'},
      ];
    }
    return const [
      {'val': 'A', 'label': 'Div A'},
      {'val': 'B', 'label': 'Div B'},
      {'val': 'C', 'label': 'Div C'},
    ];
  }

  void _clearScopeError(String key) {
    if (_scopeValidationErrors.containsKey(key)) {
      final updated = Map<String, String>.from(_scopeValidationErrors)
        ..remove(key);
      _scopeValidationErrors = updated;
    }
  }

  void _showAlertSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AdminArcticPalette.oceanBlue,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Future<void> _saveTeacher() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _backendEmailError = null;
      _scopeValidationErrors = const {};
    });

    final formValid = _formKey.currentState?.validate() ?? false;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (!formValid) {
      if (name.isEmpty) {
        _showAlertSnackBar("Please enter the teacher's name");
      } else if (!isEditing && email.isEmpty) {
        _showAlertSnackBar('Please fill all required account details');
      } else if (!isEditing && !_emailPattern.hasMatch(email)) {
        _showAlertSnackBar('Please enter a valid login email address');
      } else if (!isEditing && password.isEmpty) {
        _showAlertSnackBar('Please fill all required account details');
      }
      return;
    }

    final scopeErrors = <String, String>{};
    String? firstScopeAlert;

    if (_selectedInstitution == null || _selectedInstitution!.isEmpty) {
      scopeErrors['institution'] = 'Please select an institution.';
      firstScopeAlert ??= 'Please select an Institution';
    }

    if (_selectedStandards.isEmpty) {
      scopeErrors['standards'] = 'Please select at least one standard.';
      firstScopeAlert ??= 'Please select at least one Standard';
    }

    // Validate that each selected standard has at least one division selected
    if (_selectedInstitution != null && _selectedStandards.isNotEmpty) {
      for (final std in (_selectedStandards.toList()..sort())) {
        final divs = _standardDivisions[std];
        if (divs == null || divs.isEmpty) {
          final msg = 'Please select at least one Division for Standard $std';
          scopeErrors['divisions'] = '$msg.';
          firstScopeAlert ??= msg;
          break;
        }
      }

      // Validate divisions against the selected institution's configured divisions
      final allowedDivs = (_currentInstitutionConfig?.divisions ?? const [])
          .map((d) => d.toUpperCase())
          .toSet();
      if (allowedDivs.isNotEmpty && !scopeErrors.containsKey('divisions')) {
        for (final std in (_selectedStandards.toList()..sort())) {
          final divs = _standardDivisions[std] ?? {};
          final invalid = divs
              .where((d) => !allowedDivs.contains(d.toUpperCase()))
              .toList();
          if (invalid.isNotEmpty) {
            final msg =
                'Invalid divisions for Standard $std in $_selectedInstitution. Allowed: ${allowedDivs.join(', ')}.';
            scopeErrors['divisions'] = msg;
            firstScopeAlert ??= msg;
            break;
          }
        }
      }
    }

    if (_selectedMediums.isEmpty) {
      scopeErrors['mediums'] = 'Please select at least one medium.';
      firstScopeAlert ??= 'Please select at least one Medium';
    }

    if (_selectedSubjects.isEmpty) {
      scopeErrors['subjects'] = 'Please select at least one subject.';
      firstScopeAlert ??= 'Please select at least one Subject';
    }

    if (scopeErrors.isNotEmpty) {
      setState(() => _scopeValidationErrors = scopeErrors);
      if (firstScopeAlert != null) {
        _showAlertSnackBar(firstScopeAlert);
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final allDivisions = _standardDivisions.values
          .expand((s) => s)
          .toSet()
          .toList();
      final standardDivisionsMap = <String, List<String>>{};
      for (final std in _selectedStandards) {
        standardDivisionsMap[std] = (_standardDivisions[std] ?? {}).toList();
      }

      if (isEditing) {
        await SupabaseService().updateTeacher(
          teacherId: widget.teacher!.id,
          name: name,
          standards: _selectedStandards.toList(),
          divisions: allDivisions,
          standardDivisions: standardDivisionsMap,
          mediums: _selectedMediums.toList(),
          subjects: _selectedSubjects.toList(),
          institution: _selectedInstitution!,
          academicYear: _selectedAcademicYear,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Teacher scope updated successfully!'),
              backgroundColor: AdminArcticPalette.success,
              duration: Duration(seconds: 3),
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        await SupabaseService().createTeacher(
          name: name,
          email: email,
          temporaryPassword: password,
          standards: _selectedStandards.toList(),
          divisions: allDivisions,
          standardDivisions: standardDivisionsMap,
          mediums: _selectedMediums.toList(),
          subjects: _selectedSubjects.toList(),
          institution: _selectedInstitution!,
          academicYear: _selectedAcademicYear,
        );

        if (mounted) {
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AdminArcticThemeScope(
              child: AlertDialog(
                backgroundColor: AdminArcticPalette.cardSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: AdminArcticPalette.cardBorder),
                ),
                title: const Row(
                  children: [
                    Icon(
                      AppIcons.checkCircle,
                      color: AdminArcticPalette.success,
                      size: 28,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Teacher Created!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                content: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Teacher $name has been registered successfully.',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminArcticPalette.frostWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AdminArcticPalette.cardBorder,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  AppIcons.emailOutline,
                                  size: 16,
                                  color: AdminArcticPalette.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    email,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            Row(
                              children: [
                                const Icon(
                                  AppIcons.key,
                                  size: 16,
                                  color: AdminArcticPalette.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SelectableText(
                                    password,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AdminArcticPalette.oceanBlue,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'The teacher will use this temporary password for first-time login, and will be prompted to create a new password.',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                actions: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(
                          text: 'Email: $email\nTemporary Password: $password',
                        ),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Copied login credentials to clipboard!',
                          ),
                          backgroundColor: AdminArcticPalette.success,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(AppIcons.copy, size: 16),
                    label: const Text('Copy Credentials'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context, true);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        String errStr = e.toString().replaceAll('Exception:', '').trim();
        final isDuplicateEmail =
            errStr.contains('user_already_exists') ||
            errStr.contains('already registered') ||
            errStr.contains('already exists');
        if (isDuplicateEmail) {
          errStr =
              'Email "$email" is already registered in Supabase. Please use a different/unique email address for this teacher.';
          setState(() => _backendEmailError = errStr);
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(errStr),
              backgroundColor: AdminArcticPalette.error,
              duration: const Duration(seconds: 5),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final standardOptions =
        _currentInstitutionConfig?.standards ?? const ['11', '12'];

    final accountCard = TeacherAccountDetailsCard(
      isEditing: isEditing,
      nameController: _nameController,
      emailController: _emailController,
      passwordController: _passwordController,
      obscurePassword: _obscurePassword,
      copiedRecently: _copiedRecently,
      backendEmailError: _backendEmailError,
      onTogglePasswordVisibility: () {
        setState(() => _obscurePassword = !_obscurePassword);
      },
      onCopyPassword: _copyPassword,
      onRegeneratePassword: _generateRandomPassword,
      nameValidator: (val) {
        if (val == null || val.trim().isEmpty) {
          return 'Please enter the teacher\'s full name.';
        }
        return null;
      },
      emailValidator: isEditing
          ? null
          : (val) {
              final trimmed = val?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Please enter the teacher\'s login email / ID.';
              }
              if (!_emailPattern.hasMatch(trimmed)) {
                return 'Please enter a valid email address (e.g. teacher@school.org).';
              }
              return null;
            },
      passwordValidator: isEditing
          ? null
          : (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please enter or generate a temporary password.';
              }
              return null;
            },
      onEmailChanged: (_) {
        if (_backendEmailError != null) {
          setState(() => _backendEmailError = null);
        }
      },
    );

    final scopeCard = TeachingScopeCard(
      isLoadingScopes: _isLoadingScopes,
      standardOptions: standardOptions,
      selectedStandards: _selectedStandards,
      institutions: _institutions,
      selectedInstitution: _selectedInstitution,
      availableAcademicYears: _availableAcademicYears,
      selectedAcademicYear: _selectedAcademicYear,
      divisionOptions: _divisionOptions,
      standardDivisions: _standardDivisions,
      selectedMediums: _selectedMediums,
      selectedSubjects: _selectedSubjects,
      validationErrors: _scopeValidationErrors,
      onToggleStandard: (std, selected) {
        setState(() {
          _clearScopeError('standards');
          _clearScopeError('divisions');
          if (selected) {
            _selectedStandards.add(std);
            _standardDivisions.putIfAbsent(std, () => <String>{});
          } else {
            _selectedStandards.remove(std);
            _standardDivisions.remove(std);
          }
        });
      },
      onSelectInstitution: (inst) {
        setState(() {
          _clearScopeError('institution');
          _clearScopeError('standards');
          _clearScopeError('divisions');
          if (_selectedInstitution != inst.name) {
            _selectedInstitution = inst.name;
            _selectedStandards
              ..clear()
              ..addAll(inst.standards);
            _standardDivisions.clear();
            for (final std in _selectedStandards) {
              _standardDivisions[std] = <String>{};
            }
          }
        });
      },
      onAcademicYearChanged: (val) {
        setState(() => _selectedAcademicYear = val);
      },
      onPickYearFromCalendar: _pickAcademicYearFromCalendar,
      onRequestCustomYear: _showCustomYearDialog,
      onToggleDivision: (std, division, selected) {
        setState(() {
          _clearScopeError('divisions');
          final setForStd = _standardDivisions.putIfAbsent(
            std,
            () => <String>{},
          );
          if (selected) {
            setForStd.add(division);
          } else {
            setForStd.remove(division);
          }
        });
      },
      onToggleSelectAllDivisions: (std, selectAll) {
        setState(() {
          _clearScopeError('divisions');
          final setForStd = _standardDivisions.putIfAbsent(
            std,
            () => <String>{},
          );
          if (selectAll) {
            setForStd.addAll(_divisionOptions.map((d) => d['val']!));
          } else {
            setForStd.clear();
          }
        });
      },
      onToggleMedium: (med, selected) {
        setState(() {
          _clearScopeError('mediums');
          if (med == 'Both') {
            if (selected) {
              _selectedMediums
                ..clear()
                ..add('Both');
            } else {
              _selectedMediums.remove('Both');
            }
          } else {
            _selectedMediums.remove('Both');
            if (selected) {
              _selectedMediums.add(med);
            } else {
              _selectedMediums.remove(med);
            }
          }
        });
      },
      onToggleSubject: (sub, selected) {
        setState(() {
          _clearScopeError('subjects');
          if (selected) {
            _selectedSubjects.add(sub);
          } else {
            _selectedSubjects.remove(sub);
          }
        });
      },
    );

    return AdminArcticThemeScope(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AdminArcticPalette.pageBackgroundTop,
          body: AdminArcticBackground(
            constrainContent: false,
            child: ResponsiveTeacherForm(
              formKey: _formKey,
              header: (isMobile) => ArcticWaveHeader(
                title: isEditing
                    ? 'Edit Teacher & Scope'
                    : 'Add Teacher & Scope',
                subtitle: isEditing
                    ? 'Update teacher details and assigned permissions'
                    : 'Create teacher account and assign permissions',
                isCompact: isMobile,
                onBack: () => Navigator.maybePop(context),
              ),
              accountCard: accountCard,
              scopeCard: scopeCard,
              mobileActionBar: ResponsiveFormActionBar(
                isMobile: true,
                isEditing: isEditing,
                isSubmitting: _isLoading,
                onSubmit: _saveTeacher,
                onCancel: () => Navigator.maybePop(context),
              ),
              desktopActionBar: ResponsiveFormActionBar(
                isMobile: false,
                isEditing: isEditing,
                isSubmitting: _isLoading,
                onSubmit: _saveTeacher,
                onCancel: () => Navigator.maybePop(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
