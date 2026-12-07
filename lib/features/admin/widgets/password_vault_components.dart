import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_avatar.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_data_table.dart';
import 'package:mcq_test_app/models/app_user.dart';

/// Compact Admin Password Vault security banner displayed once above KPI metrics.
class PasswordVaultSecurityBanner extends StatelessWidget {
  const PasswordVaultSecurityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showIllustration = constraints.maxWidth >= 680;
        final isCompact = constraints.maxWidth < 420;

        return AdminArcticCard(
          radius: 16,
          color: AdminArcticPalette.frostWhite,
          borderColor: AdminArcticPalette.iceBlue,
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 14 : 18,
            vertical: isCompact ? 12 : 14,
          ),
          backgroundDecoration: Stack(
            children: [
              const Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _BannerWavePainter()),
                ),
              ),
              if (showIllustration)
                const Positioned(
                  right: 20,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: SizedBox(
                      width: 72,
                      height: 48,
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _SecurityBannerIllustrationPainter(),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.only(right: showIllustration ? 82 : 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: isCompact ? 38 : 42,
                  height: isCompact ? 38 : 42,
                  decoration: BoxDecoration(
                    color: AdminArcticPalette.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminArcticPalette.iceBlue),
                    boxShadow: [
                      BoxShadow(
                        color: AdminArcticPalette.oceanBlue.withValues(
                          alpha: 0.08,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.shieldOutline,
                    size: 20,
                    color: AdminArcticPalette.oceanBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Admin Password Vault',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AdminArcticPalette.deepArctic,
                          letterSpacing: -0.2,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Manage temporary credentials and securely reset passwords for authorized users.',
                        style: TextStyle(
                          fontSize: isCompact ? 12 : 12.5,
                          fontWeight: FontWeight.w500,
                          color: AdminArcticPalette.textSecondary,
                          height: 1.35,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BannerWavePainter extends CustomPainter {
  const _BannerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final p1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final path1 = Path()
      ..moveTo(w * 0.45, h)
      ..cubicTo(w * 0.62, h * 0.35, w * 0.82, h * 0.72, w, h * 0.15)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path1, p1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SecurityBannerIllustrationPainter extends CustomPainter {
  const _SecurityBannerIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shieldPaint = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;
    final shieldPath = Path()
      ..moveTo(w * 0.52, h * 0.08)
      ..lineTo(w * 0.82, h * 0.22)
      ..quadraticBezierTo(w * 0.82, h * 0.68, w * 0.52, h * 0.92)
      ..quadraticBezierTo(w * 0.22, h * 0.68, w * 0.22, h * 0.22)
      ..close();
    canvas.drawPath(shieldPath, shieldPaint);

    final innerPaint = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.52, h * 0.45), h * 0.13, innerPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.52, h * 0.64),
          width: w * 0.1,
          height: h * 0.2,
        ),
        const Radius.circular(3),
      ),
      innerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _VaultStatKind { totalUsers, students, teachers, admins }

/// Four responsive KPI cards (`Total Users`, `Students`, `Teachers`, `Admins`).
class PasswordVaultStatisticsGrid extends StatelessWidget {
  const PasswordVaultStatisticsGrid({
    super.key,
    required this.totalUsers,
    required this.students,
    required this.teachers,
    required this.admins,
  });

  final int totalUsers;
  final int students;
  final int teachers;
  final int admins;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final useFourInRow = width >= 820;

        final cards = [
          _PasswordVaultStatCard(
            kind: _VaultStatKind.totalUsers,
            value: totalUsers,
          ),
          _PasswordVaultStatCard(
            kind: _VaultStatKind.students,
            value: students,
          ),
          _PasswordVaultStatCard(
            kind: _VaultStatKind.teachers,
            value: teachers,
          ),
          _PasswordVaultStatCard(kind: _VaultStatKind.admins, value: admins),
        ];

        if (useFourInRow) {
          return Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
              const SizedBox(width: 12),
              Expanded(child: cards[2]),
              const SizedBox(width: 12),
              Expanded(child: cards[3]),
            ],
          );
        }

        const gap = 10.0;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: gap),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: gap),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: gap),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _PasswordVaultStatCard extends StatelessWidget {
  const _PasswordVaultStatCard({required this.kind, required this.value});

  final _VaultStatKind kind;
  final int value;

  @override
  Widget build(BuildContext context) {
    final meta = switch (kind) {
      _VaultStatKind.totalUsers => (
        label: 'Total Users',
        icon: AppIcons.peopleAlt,
        accent: AdminArcticPalette.arcticBlue,
        valueColor: AdminArcticPalette.deepArctic,
        iconBg: const Color(0xFFDDF3FC),
        blob: const Color(0xFF8DD4EC),
      ),
      _VaultStatKind.students => (
        label: 'Students',
        icon: AppIcons.school,
        accent: AdminArcticPalette.success,
        valueColor: AdminArcticPalette.success,
        iconBg: const Color(0xFFDCFCE7),
        blob: const Color(0xFF6EE7B7),
      ),
      _VaultStatKind.teachers => (
        label: 'Teachers',
        icon: AppIcons.classRoom,
        accent: AdminArcticPalette.oceanBlue,
        valueColor: AdminArcticPalette.oceanBlue,
        iconBg: const Color(0xFFDBEAFE),
        blob: const Color(0xFF93C5FD),
      ),
      _VaultStatKind.admins => (
        label: 'Admins',
        icon: AppIcons.adminPanel,
        accent: AdminArcticPalette.arcticBlue,
        valueColor: AdminArcticPalette.arcticBlue,
        iconBg: AdminArcticPalette.frostWhite,
        blob: const Color(0xFFA9E4F7),
      ),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 170;
        final showIllustration = constraints.maxWidth >= 195;

        return AdminArcticCard(
          radius: AdminArcticPalette.cardRadius,
          borderColor: AdminArcticPalette.cardBorder,
          padding: EdgeInsets.fromLTRB(
            isCompact ? 13 : 16,
            isCompact ? 12 : 14,
            isCompact ? 12 : 14,
            isCompact ? 12 : 14,
          ),
          backgroundDecoration: Stack(
            children: [
              const Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _StatCardWavePainter()),
                ),
              ),
              if (showIllustration)
                Positioned(
                  right: 12,
                  bottom: 10,
                  child: Icon(
                    meta.icon,
                    size: 40,
                    color: meta.blob.withValues(alpha: 0.45),
                  ),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: isCompact ? 32 : 36,
                height: isCompact ? 32 : 36,
                decoration: BoxDecoration(
                  color: meta.iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  meta.icon,
                  size: isCompact ? 17 : 19,
                  color: meta.accent,
                ),
              ),
              SizedBox(height: isCompact ? 9 : 11),
              Padding(
                padding: EdgeInsets.only(right: showIllustration ? 44 : 0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$value',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: isCompact ? 24 : 28,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: meta.valueColor,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Padding(
                padding: EdgeInsets.only(right: showIllustration ? 44 : 0),
                child: Text(
                  meta.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isCompact ? 12 : 13,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.textSecondary,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatCardWavePainter extends CustomPainter {
  const _StatCardWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wave1 = Paint()
      ..color = AdminArcticPalette.frostWhite.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;
    final path1 = Path()
      ..moveTo(w * 0.44, h)
      ..cubicTo(w * 0.58, h * 0.72, w * 0.78, h * 0.65, w, h * 0.28)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path1, wave1);

    final wave2 = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    final path2 = Path()
      ..moveTo(w * 0.62, h)
      ..cubicTo(w * 0.74, h * 0.80, w * 0.88, h * 0.76, w, h * 0.48)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path2, wave2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Role pill badge with distinct soft Student, Teacher, and Admin colors.
class PasswordVaultRoleBadge extends StatelessWidget {
  const PasswordVaultRoleBadge({
    super.key,
    required this.role,
    this.compact = false,
  });

  final String role;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final r = role.toLowerCase();
    final meta = switch (r) {
      'student' => (
        label: 'Student',
        icon: AppIcons.school,
        bg: const Color(0xFFDCFCE7),
        fg: AdminArcticPalette.success,
      ),
      'teacher' => (
        label: 'Teacher',
        icon: AppIcons.peopleAlt,
        bg: const Color(0xFFDBEAFE),
        fg: AdminArcticPalette.oceanBlue,
      ),
      _ => (
        label: 'Admin',
        icon: AppIcons.adminPanel,
        bg: AdminArcticPalette.frostWhite,
        fg: AdminArcticPalette.arcticBlue,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: meta.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: meta.fg.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(meta.icon, size: 12, color: meta.fg),
          const SizedBox(width: 4),
          Text(
            meta.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: meta.fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Status badge indicating whether a user has a temporary or permanent password.
/// Never displays any actual password value.
class PasswordStatusBadge extends StatelessWidget {
  const PasswordStatusBadge({super.key, required this.hasTemporaryPassword});

  final bool hasTemporaryPassword;

  static const Color _amberBg = Color(0xFFFEF3C7);
  static const Color _amberFg = Color(0xFFB45309);

  @override
  Widget build(BuildContext context) {
    final bg = hasTemporaryPassword ? _amberBg : const Color(0xFFDCFCE7);
    final fg = hasTemporaryPassword ? _amberFg : AdminArcticPalette.success;
    final icon = hasTemporaryPassword ? AppIcons.key : AppIcons.shieldOutline;
    final label = hasTemporaryPassword
        ? 'Temporary Password'
        : 'Permanent Password Set';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _VaultUserMenuAction { viewTempCredentials, resetPassword }

/// Compact mobile/tablet user card matching StudentListCard and TeacherListCard.
class PasswordVaultUserCard extends StatelessWidget {
  const PasswordVaultUserCard({
    super.key,
    required this.user,
    required this.hasTemporaryPassword,
    required this.hasStoredTempPassword,
    required this.onResetPassword,
    this.onViewTempCredentials,
  });

  final AppUser user;
  final bool hasTemporaryPassword;
  final bool hasStoredTempPassword;
  final VoidCallback onResetPassword;
  final VoidCallback? onViewTempCredentials;

  @override
  Widget build(BuildContext context) {
    final displayName = (user.name != null && user.name!.trim().isNotEmpty)
        ? user.name!.trim()
        : 'User';
    final role = user.role.toLowerCase();
    final fallbackInitial = role.isNotEmpty ? role[0].toUpperCase() : 'U';
    final rollNo = (user.rollNo ?? '').trim();
    final primaryActionLabel = hasTemporaryPassword
        ? 'Change Password'
        : 'Reissue / Set Password';

    return AdminArcticCard(
      radius: 16,
      color: AdminArcticPalette.cardSurface,
      borderColor: AdminArcticPalette.iceBlue,
      padding: EdgeInsets.zero,
      onTap: onResetPassword,
      backgroundDecoration: const RepaintBoundary(
        child: CustomPaint(painter: _StatCardWavePainter()),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 340;
          final avatarSize = isCompact ? 42.0 : 48.0;
          final avatarRadius = isCompact ? 12.0 : 14.0;
          final showDivider = !isCompact;
          const actionReserve = 40.0;

          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 12 : 16,
              vertical: isCompact ? 11 : 13,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AdminUserAvatar(
                  name: displayName,
                  fallbackInitial: fallbackInitial,
                  isActive: user.isActive,
                  size: avatarSize,
                  borderRadius: avatarRadius,
                ),
                if (showDivider) ...[
                  const SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: 58,
                    color: AdminArcticPalette.cardBorder.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 12),
                ] else
                  const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 34),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(
                                    right: actionReserve,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          displayName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: isCompact ? 15 : 16,
                                            fontWeight: FontWeight.w800,
                                            color:
                                                AdminArcticPalette.deepArctic,
                                            letterSpacing: -0.2,
                                            height: 1.2,
                                            fontFamilyFallback:
                                                AdminArcticPalette.fontFallback,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      PasswordVaultRoleBadge(
                                        role: user.role,
                                        compact: true,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    right: actionReserve,
                                  ),
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      PasswordStatusBadge(
                                        hasTemporaryPassword:
                                            hasTemporaryPassword,
                                      ),
                                      if (rollNo.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCF4FC),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                AppIcons.badgeOutline,
                                                size: 12,
                                                color: AdminArcticPalette
                                                    .oceanBlue,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Roll #$rollNo',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AdminArcticPalette
                                                      .deepArctic,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: _VaultUserOverflowMenu(
                              hasStoredTempPassword: hasStoredTempPassword,
                              primaryActionLabel: primaryActionLabel,
                              onResetPassword: onResetPassword,
                              onViewTempCredentials: onViewTempCredentials,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            AppIcons.mailOutline,
                            size: 14,
                            color: AdminArcticPalette.oceanBlue,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AdminArcticPalette.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onResetPassword,
                          icon: const Icon(AppIcons.lockReset, size: 15),
                          label: Text(primaryActionLabel),
                          style: TextButton.styleFrom(
                            foregroundColor: AdminArcticPalette.oceanBlue,
                            backgroundColor: AdminArcticPalette.frostWhite,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(
                                color: AdminArcticPalette.iceBlue,
                              ),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _VaultUserOverflowMenu extends StatelessWidget {
  const _VaultUserOverflowMenu({
    required this.hasStoredTempPassword,
    required this.primaryActionLabel,
    required this.onResetPassword,
    this.onViewTempCredentials,
  });

  final bool hasStoredTempPassword;
  final String primaryActionLabel;
  final VoidCallback onResetPassword;
  final VoidCallback? onViewTempCredentials;

  @override
  Widget build(BuildContext context) {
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
      child: PopupMenuButton<_VaultUserMenuAction>(
        tooltip: 'Password actions',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        onSelected: (action) {
          switch (action) {
            case _VaultUserMenuAction.viewTempCredentials:
              onViewTempCredentials?.call();
            case _VaultUserMenuAction.resetPassword:
              onResetPassword();
          }
        },
        itemBuilder: (ctx) => [
          if (hasStoredTempPassword && onViewTempCredentials != null)
            PopupMenuItem<_VaultUserMenuAction>(
              value: _VaultUserMenuAction.viewTempCredentials,
              height: 42,
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      AppIcons.key,
                      size: 15,
                      color: Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'View Temp Credentials',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AdminArcticPalette.deepArctic,
                    ),
                  ),
                ],
              ),
            ),
          PopupMenuItem<_VaultUserMenuAction>(
            value: _VaultUserMenuAction.resetPassword,
            height: 42,
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AdminArcticPalette.frostWhite,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    AppIcons.lockReset,
                    size: 16,
                    color: AdminArcticPalette.oceanBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  primaryActionLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.deepArctic,
                  ),
                ),
              ],
            ),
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

/// Desktop/Landscape-Tablet paginated data table reusing [ResponsiveAdminDataTable.builder].
class PasswordVaultDataTable extends StatelessWidget {
  const PasswordVaultDataTable({
    super.key,
    required this.users,
    required this.sortAscending,
    required this.resetPageKey,
    required this.hasTemporaryPasswordOf,
    required this.hasStoredTempPasswordOf,
    required this.onToggleNameSort,
    required this.onResetPassword,
    required this.onViewTempCredentials,
  });

  final List<AppUser> users;
  final bool sortAscending;
  final Object resetPageKey;
  final bool Function(AppUser) hasTemporaryPasswordOf;
  final bool Function(AppUser) hasStoredTempPasswordOf;
  final ValueChanged<bool> onToggleNameSort;
  final ValueChanged<AppUser> onResetPassword;
  final ValueChanged<AppUser> onViewTempCredentials;

  @override
  Widget build(BuildContext context) {
    return ResponsiveAdminDataTable.builder(
      minTableWidth: 880,
      alwaysShowPagination: true,
      initialRowsPerPage: 10,
      rowsPerPageOptions: const [10, 25, 50, 100],
      itemLabel: 'users',
      dataRowMinHeight: 54,
      dataRowMaxHeight: 60,
      headingRowHeight: 46,
      sortColumnIndex: 0,
      sortAscending: sortAscending,
      resetPageKey: resetPageKey,
      enableTextSelection: true,
      columns: [
        DataColumn(
          label: const Text('User'),
          onSort: (_, ascending) => onToggleNameSort(ascending),
        ),
        const DataColumn(label: Text('Role')),
        const DataColumn(label: Text('Email')),
        const DataColumn(label: Text('Password Status')),
        const DataColumn(label: Text('Actions')),
      ],
      itemCount: users.length,
      rowBuilder: (context, index) {
        final user = users[index];
        final displayName = (user.name != null && user.name!.trim().isNotEmpty)
            ? user.name!.trim()
            : 'User';
        final role = user.role.toLowerCase();
        final fallbackInitial = role.isNotEmpty ? role[0].toUpperCase() : 'U';
        final rollNo = (user.rollNo ?? '').trim();
        final hasTemp = hasTemporaryPasswordOf(user);
        final hasStored = hasStoredTempPasswordOf(user);
        final actionLabel = hasTemp
            ? 'Change Password'
            : 'Reissue / Set Password';

        return DataRow(
          cells: [
            DataCell(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdminUserAvatar(
                    name: displayName,
                    fallbackInitial: fallbackInitial,
                    isActive: user.isActive,
                    size: 34,
                    isCircular: true,
                  ),
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 210),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Tooltip(
                          message: displayName,
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AdminArcticPalette.deepArctic,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                        ),
                        if (rollNo.isNotEmpty)
                          Text(
                            'Roll #$rollNo',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AdminArcticPalette.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            DataCell(PasswordVaultRoleBadge(role: user.role)),
            DataCell(
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 230),
                child: Tooltip(
                  message: user.email,
                  child: Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AdminArcticPalette.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            DataCell(PasswordStatusBadge(hasTemporaryPassword: hasTemp)),
            DataCell(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: actionLabel,
                    child: TextButton.icon(
                      onPressed: () => onResetPassword(user),
                      icon: const Icon(AppIcons.lockReset, size: 15),
                      label: Text(actionLabel),
                      style: TextButton.styleFrom(
                        foregroundColor: AdminArcticPalette.oceanBlue,
                        backgroundColor: AdminArcticPalette.frostWhite,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(
                            color: AdminArcticPalette.iceBlue,
                          ),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (hasStored) ...[
                    const SizedBox(width: 6),
                    _VaultUserOverflowMenu(
                      hasStoredTempPassword: true,
                      primaryActionLabel: actionLabel,
                      onResetPassword: () => onResetPassword(user),
                      onViewTempCredentials: () => onViewTempCredentials(user),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Arctic Ice password reset / reissue modal dialog supporting loading & duplicate-submit guards.
class PasswordResetDialog extends StatefulWidget {
  const PasswordResetDialog({
    super.key,
    required this.user,
    required this.hasTemporaryPassword,
    required this.onConfirmReset,
    this.asBottomSheet = false,
  });

  final AppUser user;
  final bool hasTemporaryPassword;
  final Future<void> Function(String newPassword, bool requirePasswordChange)
  onConfirmReset;
  final bool asBottomSheet;

  @override
  State<PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<PasswordResetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _passwordController;
  bool _obscurePassword = true;
  bool _requirePasswordChange = true;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _passwordController = TextEditingController(text: _generatePassword());
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  String _generatePassword() {
    const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    return List.generate(8, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final newPass = _passwordController.text.trim();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      await widget.onConfirmReset(newPass, _requirePasswordChange);
      if (mounted) Navigator.pop(context, newPass);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorText = 'Error updating password: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        (widget.user.name != null && widget.user.name!.trim().isNotEmpty)
        ? widget.user.name!.trim()
        : widget.user.email;
    final title = widget.hasTemporaryPassword
        ? 'Change Password'
        : 'Reissue / Set Password';

    final titleRow = Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AdminArcticPalette.frostWhite,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AdminArcticPalette.iceBlue),
          ),
          alignment: Alignment.center,
          child: const Icon(
            AppIcons.lockReset,
            color: AdminArcticPalette.oceanBlue,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
        ),
      ],
    );

    final formBody = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AdminArcticPalette.innerPanelSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminArcticPalette.cardBorder),
            ),
            child: Row(
              children: [
                AdminUserAvatar(
                  name: displayName,
                  fallbackInitial: widget.user.role[0].toUpperCase(),
                  isActive: widget.user.isActive,
                  size: 38,
                  isCircular: true,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AdminArcticPalette.deepArctic,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminArcticPalette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PasswordVaultRoleBadge(role: widget.user.role, compact: true),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Assign a new password below. Saving updates login access immediately and copies credentials to your clipboard.',
            style: TextStyle(
              fontSize: 12.5,
              color: AdminArcticPalette.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  enabled: !_isSubmitting,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter a new password.';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(
                      AppIcons.lockOutline,
                      size: 19,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                    suffixIcon: IconButton(
                      tooltip:
                          _obscurePassword ? 'Show password' : 'Hide password',
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? AppIcons.visibility
                            : AppIcons.visibilityOff,
                        size: 19,
                        color: AdminArcticPalette.oceanBlue,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Generate Password',
                child: InkWell(
                  onTap: _isSubmitting
                      ? null
                      : () {
                          setState(() {
                            _passwordController.text = _generatePassword();
                          });
                        },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 46,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AdminArcticPalette.frostWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AdminArcticPalette.cardBorder),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.refresh,
                      size: 20,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _requirePasswordChange,
            enabled: !_isSubmitting,
            activeColor: AdminArcticPalette.oceanBlue,
            title: const Text(
              'Prompt user to change password on next login',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AdminArcticPalette.deepArctic,
              ),
            ),
            onChanged: (val) {
              setState(() => _requirePasswordChange = val ?? true);
            },
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminArcticPalette.error,
              ),
            ),
          ],
        ],
      ),
    );

    final actionButtons = Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminArcticPalette.oceanBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Confirm & Save'),
          ),
        ),
      ],
    );

    if (widget.asBottomSheet) {
      return AdminArcticThemeScope(
        child: Container(
          decoration: const BoxDecoration(
            color: AdminArcticPalette.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.paddingOf(context).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AdminArcticPalette.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                titleRow,
                const SizedBox(height: 14),
                formBody,
                const SizedBox(height: 18),
                actionButtons,
              ],
            ),
          ),
        ),
      );
    }

    return AdminArcticThemeScope(
      child: AlertDialog(
        backgroundColor: AdminArcticPalette.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AdminArcticPalette.cardBorder),
        ),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
        contentPadding: const EdgeInsets.fromLTRB(22, 4, 22, 16),
        actionsPadding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
        title: titleRow,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(child: formBody),
        ),
        actions: [actionButtons],
      ),
    );
  }
}

/// Authorized explicit viewer for an existing active temporary password,
/// masked by default until toggled or copied by the admin.
class TempCredentialInspectDialog extends StatefulWidget {
  const TempCredentialInspectDialog({super.key, required this.user});

  final AppUser user;

  @override
  State<TempCredentialInspectDialog> createState() =>
      _TempCredentialInspectDialogState();
}

class _TempCredentialInspectDialogState
    extends State<TempCredentialInspectDialog> {
  bool _revealed = false;
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final displayName =
        (widget.user.name != null && widget.user.name!.trim().isNotEmpty)
        ? widget.user.name!.trim()
        : widget.user.email;
    final tempPassword = widget.user.temporaryPassword ?? '';

    return AdminArcticThemeScope(
      child: AlertDialog(
        backgroundColor: AdminArcticPalette.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AdminArcticPalette.cardBorder),
        ),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: const Icon(
                AppIcons.key,
                size: 19,
                color: Color(0xFFB45309),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Temporary Credentials',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AdminArcticPalette.deepArctic,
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      displayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AdminArcticPalette.deepArctic,
                      ),
                    ),
                  ),
                  PasswordVaultRoleBadge(role: widget.user.role, compact: true),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                widget.user.email,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminArcticPalette.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AdminArcticPalette.frostWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminArcticPalette.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.key,
                      size: 18,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _revealed ? tempPassword : '••••••••••••',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: _revealed ? 0.8 : 2.0,
                          color: _revealed
                              ? AdminArcticPalette.oceanBlue
                              : AdminArcticPalette.deepArctic,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: _revealed ? 'Hide password' : 'Show password',
                      onPressed: () => setState(() => _revealed = !_revealed),
                      icon: Icon(
                        _revealed
                            ? AppIcons.visibilityOff
                            : AppIcons.visibility,
                        size: 19,
                        color: AdminArcticPalette.oceanBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: tempPassword.isEmpty
                ? null
                : () {
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            'Login Credentials\nRole: ${widget.user.role.toUpperCase()}\nEmail: ${widget.user.email}\nPassword: $tempPassword',
                      ),
                    );
                    setState(() => _copied = true);
                  },
            icon: Icon(
              _copied ? AppIcons.check : AppIcons.copy,
              size: 16,
            ),
            label: Text(_copied ? 'Copied' : 'Copy Credentials'),
          ),
        ],
      ),
    );
  }
}
