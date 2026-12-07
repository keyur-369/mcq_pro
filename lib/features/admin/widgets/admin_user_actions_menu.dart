import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

enum _UserActionType { details, edit, resetPass, toggleStatus }

/// Shared Arctic Ice 3-dot overflow action menu used across Teacher & Student
/// mobile cards and Desktop Web DataTable rows.
class AdminUserActionsMenu extends StatelessWidget {
  const AdminUserActionsMenu({
    super.key,
    required this.isActive,
    this.tooltip = 'Actions',
    this.detailsLabel = 'Details',
    this.editLabel = 'Edit',
    this.resetPasswordLabel = 'Reset Pass',
    this.disableLabel = 'Disable',
    this.enableLabel = 'Enable',
    this.onViewDetails,
    this.onEdit,
    this.onResetPassword,
    this.onToggleStatus,
  });

  final bool isActive;
  final String tooltip;
  final String detailsLabel;
  final String editLabel;
  final String resetPasswordLabel;
  final String disableLabel;
  final String enableLabel;
  final VoidCallback? onViewDetails;
  final VoidCallback? onEdit;
  final VoidCallback? onResetPassword;
  final ValueChanged<bool>? onToggleStatus;

  PopupMenuItem<_UserActionType> _buildMenuItem({
    required _UserActionType value,
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color badgeColor,
    required Color textColor,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return PopupMenuItem<_UserActionType>(
      value: value,
      height: 42,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: fontWeight,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = isActive
        ? AdminArcticPalette.error
        : AdminArcticPalette.success;
    final hasPrimaryActions =
        onViewDetails != null || onEdit != null || onResetPassword != null;

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: AdminArcticPalette.cardSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
          ),
        ),
      ),
      child: PopupMenuButton<_UserActionType>(
        tooltip: tooltip,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        onSelected: (action) {
          switch (action) {
            case _UserActionType.details:
              onViewDetails?.call();
            case _UserActionType.edit:
              onEdit?.call();
            case _UserActionType.resetPass:
              onResetPassword?.call();
            case _UserActionType.toggleStatus:
              onToggleStatus?.call(!isActive);
          }
        },
        itemBuilder: (ctx) => [
          if (onViewDetails != null)
            _buildMenuItem(
              value: _UserActionType.details,
              icon: AppIcons.infoOutline,
              label: detailsLabel,
              iconColor: AdminArcticPalette.oceanBlue,
              badgeColor: AdminArcticPalette.frostWhite,
              textColor: AdminArcticPalette.textPrimary,
            ),
          if (onEdit != null)
            _buildMenuItem(
              value: _UserActionType.edit,
              icon: AppIcons.editOutline,
              label: editLabel,
              iconColor: AdminArcticPalette.oceanBlue,
              badgeColor: AdminArcticPalette.frostWhite,
              textColor: AdminArcticPalette.textPrimary,
            ),
          if (onResetPassword != null)
            _buildMenuItem(
              value: _UserActionType.resetPass,
              icon: AppIcons.lockReset,
              label: resetPasswordLabel,
              iconColor: AdminArcticPalette.oceanBlue,
              badgeColor: AdminArcticPalette.frostWhite,
              textColor: AdminArcticPalette.textPrimary,
            ),
          if (hasPrimaryActions && onToggleStatus != null)
            const PopupMenuDivider(height: 8),
          if (onToggleStatus != null)
            _buildMenuItem(
              value: _UserActionType.toggleStatus,
              icon: isActive ? AppIcons.block : AppIcons.checkCircleOutline,
              label: isActive ? disableLabel : enableLabel,
              iconColor: statusColor,
              badgeColor: statusColor.withValues(alpha: 0.12),
              textColor: statusColor,
              fontWeight: FontWeight.w700,
            ),
        ],
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AdminArcticPalette.frostWhite,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminArcticPalette.cardBorder),
          ),
          alignment: Alignment.center,
          child: const Icon(
            AppIcons.moreVert,
            size: 18,
            color: AdminArcticPalette.oceanBlue,
          ),
        ),
      ),
    );
  }
}
