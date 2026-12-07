import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

class AdminFilterOption {
  const AdminFilterOption(this.value, this.label);

  final String value;
  final String label;
}

/// Shared search field matching Students & Teachers directories.
class AdminUserSearchBar extends StatelessWidget {
  const AdminUserSearchBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasQuery = controller.text.trim().isNotEmpty;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontSize: 13.5,
          color: AdminArcticPalette.textMuted,
        ),
        prefixIcon: const Icon(
          AppIcons.search,
          size: 20,
          color: AdminArcticPalette.textSecondary,
        ),
        suffixIcon: hasQuery
            ? IconButton(
                icon: const Icon(AppIcons.close, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }
}

/// Shared compact Filter button with active filter badge count.
class AdminFilterSheetButton extends StatelessWidget {
  const AdminFilterSheetButton({
    super.key,
    required this.activeCount,
    required this.onTap,
  });

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = activeCount > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
        decoration: BoxDecoration(
          color: isActive
              ? AdminArcticPalette.oceanBlue
              : AdminArcticPalette.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? AdminArcticPalette.oceanBlue
                : AdminArcticPalette.cardBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.tune,
              size: 15,
              color: isActive ? Colors.white : AdminArcticPalette.textPrimary,
            ),
            const SizedBox(width: 5),
            Text(
              'Filters',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isActive ? Colors.white : AdminArcticPalette.textPrimary,
              ),
            ),
            if (isActive) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$activeCount',
                  style: const TextStyle(
                    color: AdminArcticPalette.oceanBlue,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shared Arctic Ice dropdown pill for quick filtering.
class AdminFilterPillDropdown extends StatelessWidget {
  const AdminFilterPillDropdown({
    super.key,
    required this.label,
    required this.currentValue,
    required this.items,
    required this.onSelected,
    this.displayValue,
  });

  final String label;
  final String currentValue;
  final String? displayValue;
  final List<AdminFilterOption> items;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isActive = currentValue != 'all';
    final title = isActive ? '$label: ${displayValue ?? currentValue}' : label;

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: AdminArcticPalette.cardSurface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
          ),
          elevation: 6,
        ),
      ),
      child: PopupMenuButton<String>(
        onSelected: onSelected,
        tooltip: 'Filter by $label',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        itemBuilder: (ctx) => items.map((item) {
          final isItemSelected = item.value == currentValue;
          return PopupMenuItem<String>(
            value: item.value,
            height: 38,
            child: Row(
              children: [
                Icon(
                  isItemSelected
                      ? AppIcons.checkCircle
                      : AppIcons.radioUnchecked,
                  size: 16,
                  color: isItemSelected
                      ? AdminArcticPalette.oceanBlue
                      : AdminArcticPalette.textMuted,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isItemSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isItemSelected
                          ? AdminArcticPalette.oceanBlue
                          : AdminArcticPalette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
          decoration: BoxDecoration(
            color: isActive
                ? AdminArcticPalette.frostWhite
                : AdminArcticPalette.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive
                  ? AdminArcticPalette.arcticBlue.withValues(alpha: 0.45)
                  : AdminArcticPalette.cardBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  color: isActive
                      ? AdminArcticPalette.oceanBlue
                      : AdminArcticPalette.textSecondary,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                AppIcons.arrowDropDown,
                size: 16,
                color: isActive
                    ? AdminArcticPalette.oceanBlue
                    : AdminArcticPalette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared reset-filters pill shown when any filter or search is active.
class AdminResetFiltersPill extends StatelessWidget {
  const AdminResetFiltersPill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.5),
        decoration: BoxDecoration(
          color: AdminArcticPalette.frostWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AdminArcticPalette.cardBorder),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.close,
              size: 14,
              color: AdminArcticPalette.textSecondary,
            ),
            SizedBox(width: 4),
            Text(
              'Reset',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared sort dropdown pill matching the Students & Teachers result header.
class AdminSortPillDropdown<T> extends StatelessWidget {
  const AdminSortPillDropdown({
    super.key,
    required this.tooltip,
    required this.currentValue,
    required this.options,
    required this.labelOf,
    required this.onSelected,
  });

  final String tooltip;
  final T currentValue;
  final List<T> options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: AdminArcticPalette.cardSurface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
          ),
          elevation: 6,
        ),
      ),
      child: PopupMenuButton<T>(
        tooltip: tooltip,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        onSelected: onSelected,
        itemBuilder: (ctx) => options.map((option) {
          final isSelected = option == currentValue;
          return PopupMenuItem<T>(
            value: option,
            height: 38,
            child: Row(
              children: [
                Icon(
                  isSelected ? AppIcons.checkCircle : AppIcons.radioUnchecked,
                  size: 16,
                  color: isSelected
                      ? AdminArcticPalette.oceanBlue
                      : AdminArcticPalette.textMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  labelOf(option),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          decoration: BoxDecoration(
            color: AdminArcticPalette.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AdminArcticPalette.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.swap_vert_rounded,
                size: 16,
                color: AdminArcticPalette.oceanBlue,
              ),
              const SizedBox(width: 5),
              Text(
                'Sort: ${labelOf(currentValue)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AdminArcticPalette.deepArctic,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                AppIcons.arrowDropDown,
                size: 16,
                color: AdminArcticPalette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared adaptive search + filter bar layout (horizontal row on wide, Wrap on tablet,
/// horizontal scroll on mobile).
class AdminUserFilterToolbar extends StatelessWidget {
  const AdminUserFilterToolbar({
    super.key,
    required this.availableWidth,
    required this.searchBar,
    required this.filterControls,
  });

  final double availableWidth;
  final Widget searchBar;
  final List<Widget> filterControls;

  @override
  Widget build(BuildContext context) {
    final isMobile = availableWidth < AdminBreakpoints.mobileMax;
    if (availableWidth >= 900) {
      return Row(
        children: [
          Expanded(child: searchBar),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < filterControls.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                filterControls[i],
              ],
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        searchBar,
        const SizedBox(height: 10),
        if (!isMobile)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: filterControls,
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (int i = 0; i < filterControls.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  filterControls[i],
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Shared result count + sort control header row above directory content.
class AdminUserResultHeader extends StatelessWidget {
  const AdminUserResultHeader({
    super.key,
    required this.title,
    required this.isMobile,
    required this.sortControl,
    this.trailingAction,
  });

  final String title;
  final bool isMobile;
  final Widget sortControl;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: isMobile ? 15 : 16,
            fontWeight: FontWeight.w800,
            color: AdminArcticPalette.deepArctic,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            sortControl,
            if (trailingAction != null) ...[
              const SizedBox(width: 6),
              trailingAction!,
            ],
          ],
        ),
      ],
    );
  }
}
