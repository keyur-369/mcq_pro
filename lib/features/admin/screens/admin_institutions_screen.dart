import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/core/widgets/app_card.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/models/institution_config.dart';

class AdminInstitutionsScreen extends StatefulWidget {
  const AdminInstitutionsScreen({super.key});

  @override
  State<AdminInstitutionsScreen> createState() =>
      _AdminInstitutionsScreenState();
}

class _AdminInstitutionsScreenState extends State<AdminInstitutionsScreen> {
  final _supabase = SupabaseService();
  List<InstitutionConfig> _institutions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInstitutions();
  }

  Future<void> _loadInstitutions() async {
    setState(() => _isLoading = true);
    final list = await _supabase.getInstitutions();
    if (mounted) {
      setState(() {
        _institutions = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _showInstitutionEditor({InstitutionConfig? existing}) async {
    final isEditing = existing != null && existing.id.isNotEmpty;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final stdCtrl = TextEditingController();
    final divCtrl = TextEditingController();
    final standards = List<String>.from(
      existing?.standards ?? const ['11', '12'],
    );
    final divisions = List<String>.from(
      existing?.divisions ?? const ['A', 'B', 'C'],
    );
    final mediums = List<String>.from(
      existing?.mediums ?? const ['English', 'Gujarati'],
    );
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void addStandard() {
            final val = stdCtrl.text.trim();
            if (val.isNotEmpty && !standards.contains(val)) {
              setSheetState(() {
                standards.add(val);
                stdCtrl.clear();
              });
            }
          }

          void addDivision() {
            final val = divCtrl.text.trim().toUpperCase();
            if (val.isNotEmpty && !divisions.contains(val)) {
              setSheetState(() {
                divisions.add(val);
                divCtrl.clear();
              });
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isEditing ? 'Edit Institution' : 'Add New Institution',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Institution Name *',
                        hintText: 'e.g. Bright Future Academy',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Classes / Standards',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: standards
                          .map(
                            (s) => Chip(
                              label: Text('Std $s'),
                              onDeleted: standards.length > 1
                                  ? () => setSheetState(
                                      () => standards.remove(s),
                                    )
                                  : null,
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: stdCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Add class (e.g. 9, 10, 11, 12)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onSubmitted: (_) => addStandard(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: addStandard,
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Divisions',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: divisions
                          .map(
                            (d) => Chip(
                              label: Text(d),
                              onDeleted: divisions.length > 1
                                  ? () => setSheetState(
                                      () => divisions.remove(d),
                                    )
                                  : null,
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: divCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Add division (e.g. A, B, D, Morning)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onSubmitted: (_) => addDivision(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: addDivision,
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Mediums',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: ['English', 'Gujarati'].map((m) {
                        final selected = mediums.contains(m);
                        return FilterChip(
                          label: Text(m),
                          selected: selected,
                          onSelected: (val) {
                            setSheetState(() {
                              if (val && !mediums.contains(m)) {
                                mediums.add(m);
                              } else if (!val && mediums.length > 1) {
                                mediums.remove(m);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    setSheetState(() => isSaving = true);
                                    try {
                                      final cfg = InstitutionConfig(
                                        id: existing?.id ?? '',
                                        name: nameCtrl.text.trim(),
                                        standards: standards,
                                        divisions: divisions,
                                        mediums: mediums,
                                      );
                                      if (isEditing) {
                                        await _supabase.updateInstitution(cfg);
                                      } else {
                                        await _supabase.createInstitution(cfg);
                                      }
                                      if (ctx.mounted) Navigator.pop(ctx, true);
                                    } catch (e) {
                                      if (ctx.mounted) {
                                        setSheetState(() => isSaving = false);
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text('Failed: $e'),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                      }
                                    }
                                  },
                            child: Text(
                              isSaving
                                  ? 'Saving...'
                                  : (isEditing
                                        ? 'Save Changes'
                                        : 'Create Institution'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (saved == true) {
      _loadInstitutions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Institutions & Classes'),
        leading: IconButton(
          icon: const Icon(AppIcons.backChevron, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showInstitutionEditor(),
        icon: const Icon(AppIcons.add),
        label: const Text('Add Institution'),
      ),
      body: AppGradientBackground(
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : AnimatedPage(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                    itemCount: _institutions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final inst = _institutions[i];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    AppIcons.institution,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    inst.name,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (inst.id.isNotEmpty) ...[
                                  IconButton(
                                    icon: const Icon(
                                      AppIcons.edit,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _showInstitutionEditor(existing: inst),
                                    tooltip: 'Edit Institution',
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      AppIcons.deleteOutline,
                                      color: AppColors.error,
                                      size: 20,
                                    ),
                                    onPressed: () async {
                                      await _supabase.deleteInstitution(
                                        inst.id,
                                      );
                                      _loadInstitutions();
                                    },
                                    tooltip: 'Delete Institution',
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Classes: ${inst.standards.map((s) => 'Std $s').join(', ')}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Divisions: ${inst.divisions.join(', ')}  •  Mediums: ${inst.mediums.join(', ')}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
