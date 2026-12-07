import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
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
      backgroundColor: Colors.transparent,
      builder: (ctx) => AdminArcticThemeScope(
        child: StatefulBuilder(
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

            return Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    16,
                    20,
                    MediaQuery.of(ctx).viewInsets.bottom + 24,
                  ),
                  decoration: const BoxDecoration(
                    color: AdminArcticPalette.cardSurface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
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
                                color: AdminArcticPalette.cardBorder,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            isEditing
                                ? 'Edit Institution'
                                : 'Add New Institution',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AdminArcticPalette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: nameCtrl,
                            enabled: !isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Institution Name *',
                              hintText: 'e.g. Bright Future Academy',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Classes / Standards',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AdminArcticPalette.textPrimary,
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
                              color: AdminArcticPalette.textPrimary,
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
                                    hintText:
                                        'Add division (e.g. A, B, D, Morning)',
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
                              color: AdminArcticPalette.textPrimary,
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
                                          if (!formKey.currentState!
                                              .validate()) {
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
                                              await _supabase.updateInstitution(
                                                cfg,
                                              );
                                            } else {
                                              await _supabase.createInstitution(
                                                cfg,
                                              );
                                            }
                                            if (ctx.mounted) {
                                              Navigator.pop(ctx, true);
                                            }
                                          } catch (e) {
                                            if (ctx.mounted) {
                                              setSheetState(
                                                () => isSaving = false,
                                              );
                                              ScaffoldMessenger.of(
                                                ctx,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text('Failed: $e'),
                                                  backgroundColor:
                                                      AdminArcticPalette.error,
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
                ),
              ),
            );
          },
        ),
      ),
    );

    if (saved == true) {
      _loadInstitutions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminArcticThemeScope(
      child: Scaffold(
        backgroundColor: AdminArcticPalette.pageBackgroundTop,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Institutions & Classes'),
          leading: IconButton(
            icon: const Icon(AppIcons.backChevron, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AdminArcticPalette.oceanBlue,
          foregroundColor: Colors.white,
          onPressed: () => _showInstitutionEditor(),
          icon: const Icon(AppIcons.add),
          label: const Text('Add Institution'),
        ),
        body: AdminArcticBackground(
          maxWidth: AdminBreakpoints.desktopContentMax,
          child: SafeArea(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AdminArcticPalette.oceanBlue,
                    ),
                  )
                : AnimatedPage(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isMobile = AdminBreakpoints.isMobile(
                          constraints.maxWidth,
                        );
                        final hPad = isMobile
                            ? AdminArcticPalette.screenPaddingMobile
                            : AdminArcticPalette.screenPaddingDesktop;

                        return ListView.separated(
                          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 96),
                          itemCount: _institutions.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            final inst = _institutions[i];
                            return AdminArcticCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AdminArcticPalette.frostWhite,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Icon(
                                          AppIcons.institution,
                                          color: AdminArcticPalette.oceanBlue,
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
                                            color:
                                                AdminArcticPalette.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (inst.id.isNotEmpty) ...[
                                        IconButton(
                                          icon: const Icon(
                                            AppIcons.edit,
                                            color: AdminArcticPalette.oceanBlue,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _showInstitutionEditor(
                                                existing: inst,
                                              ),
                                          tooltip: 'Edit Institution',
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            AppIcons.deleteOutline,
                                            color: AdminArcticPalette.error,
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
                                      color: AdminArcticPalette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Divisions: ${inst.divisions.join(', ')}  •  Mediums: ${inst.mediums.join(', ')}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AdminArcticPalette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
