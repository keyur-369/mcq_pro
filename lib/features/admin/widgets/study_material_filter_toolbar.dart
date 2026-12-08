import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/study_material_card.dart';
import 'package:mcq_test_app/features/admin/widgets/study_material_filters.dart';

class StudyMaterialFilterToolbar extends StatelessWidget {
  const StudyMaterialFilterToolbar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.filters,
    required this.options,
    required this.onFiltersChanged,
    required this.onAdvancedFilters,
  });

  final TextEditingController searchController;
  final VoidCallback onSearchChanged;
  final MaterialFilters filters;
  final Map<MaterialScope, Map<String, String>> options;
  final ValueChanged<MaterialFilters> onFiltersChanged;
  final VoidCallback onAdvancedFilters;

  @override
  Widget build(BuildContext context) {
    final filterIcon = Badge.count(
      count: filters.count,
      isLabelVisible: filters.count > 0,
      backgroundColor: AdminArcticPalette.oceanBlue,
      child: const Icon(Icons.tune_rounded, size: 20),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final search = TextField(
          controller: searchController,
          onChanged: (_) => onSearchChanged(),
          decoration: InputDecoration(
            hintText: constraints.maxWidth < 370
                ? 'Search materials'
                : 'Search title, teacher, or notes',
            prefixIcon: const Icon(AppIcons.search, size: 20),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(AppIcons.clear, size: 19),
                    tooltip: 'Clear search',
                    onPressed: () {
                      searchController.clear();
                      onSearchChanged();
                    },
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        );

        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: search),
                const SizedBox(width: 8),
                if (wide)
                  OutlinedButton.icon(
                    onPressed: onAdvancedFilters,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 20),
                    label: Text(
                      filters.count == 0
                          ? 'Advanced Filters'
                          : 'Advanced Filters (${filters.count})',
                    ),
                  )
                else
                  IconButton.outlined(
                    tooltip: 'Advanced Filters',
                    onPressed: onAdvancedFilters,
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                      backgroundColor: AdminArcticPalette.cardSurface,
                      foregroundColor: AdminArcticPalette.oceanBlue,
                      side: const BorderSide(
                        color: AdminArcticPalette.cardBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: filterIcon,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (wide)
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _TypeFilters(filters: filters, onChanged: onFiltersChanged),
                  for (final scope in [
                    MaterialScope.standard,
                    MaterialScope.subject,
                  ])
                    SizedBox(
                      width: 170,
                      child: _ScopePicker(
                        scope: scope,
                        options: options[scope]!,
                        selected: filters.scopes[scope],
                        onChanged: (value) =>
                            onFiltersChanged(filters.withScope(scope, value)),
                      ),
                    ),
                ],
              )
            else
              _TypeFilters(filters: filters, onChanged: onFiltersChanged),
          ],
        );
        return wide
            ? AdminArcticCard(padding: const EdgeInsets.all(12), child: content)
            : content;
      },
    );
  }
}

class _TypeFilters extends StatelessWidget {
  const _TypeFilters({required this.filters, required this.onChanged});

  final MaterialFilters filters;
  final ValueChanged<MaterialFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final type in [null, ...StudyResourceType.values])
          ChoiceChip(
            label: Text(type?.label ?? 'All Types'),
            avatar: filters.type == type || type == null
                ? null
                : StudyMaterialTypeIcon(type: type, size: 16),
            selected: filters.type == type,
            onSelected: (_) =>
                onChanged(MaterialFilters(type: type, scopes: filters.scopes)),
            showCheckmark: true,
            checkmarkColor: Colors.white,
            selectedColor: AdminArcticPalette.oceanBlue,
            backgroundColor: AdminArcticPalette.cardSurface,
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            labelPadding: const EdgeInsets.symmetric(horizontal: 3),
            labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: filters.type == type
                  ? Colors.white
                  : AdminArcticPalette.oceanBlue,
            ),
          ),
      ],
    );
  }
}

class _ScopePicker extends StatelessWidget {
  const _ScopePicker({
    required this.scope,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final MaterialScope scope;
  final Map<String, String> options;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final entries = options.entries.toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return InputDecorator(
      decoration: InputDecoration(
        labelText: scope.label,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected ?? '',
          isExpanded: true,
          isDense: true,
          menuMaxHeight: 320,
          icon: const Icon(Icons.expand_more_rounded, size: 20),
          items: [
            DropdownMenuItem(value: '', child: Text(scope.allLabel)),
            for (final entry in entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  entry.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (selected != null && !options.containsKey(selected))
              DropdownMenuItem(
                value: selected,
                child: Text(scope.display(selected!)),
              ),
          ],
          onChanged: (value) => onChanged(value == '' ? null : value),
        ),
      ),
    );
  }
}

Future<MaterialFilters?> showStudyMaterialFilterSheet(
  BuildContext context, {
  required MaterialFilters filters,
  required Map<MaterialScope, Map<String, String>> options,
  required int Function(MaterialFilters) countMatches,
}) {
  var draft = filters;
  return showModalBottomSheet<MaterialFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AdminArcticPalette.innerPanelSurface,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (context) => AdminArcticThemeScope(
      child: StatefulBuilder(
        builder: (context, setState) {
          void update(MaterialFilters filters) =>
              setState(() => draft = filters);
          return SafeArea(
            top: false,
            child: FractionallySizedBox(
              heightFactor: 0.92,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Advanced Filters',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        TextButton(
                          onPressed: () => update(const MaterialFilters()),
                          child: const Text('Clear All'),
                        ),
                      ],
                    ),
                    Text(
                      '${draft.count} selected · ${countMatches(draft)} materials',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AdminArcticPalette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
                        children: [
                          _TypeFilters(filters: draft, onChanged: update),
                          for (final scope in MaterialScope.values)
                            if (options[scope]!.isNotEmpty ||
                                draft.scopes.containsKey(scope))
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: _ScopePicker(
                                  scope: scope,
                                  options: options[scope]!,
                                  selected: draft.scopes[scope],
                                  onChanged: (value) =>
                                      update(draft.withScope(scope, value)),
                                ),
                              ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, draft),
                      child: const Text('Apply Filters'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
