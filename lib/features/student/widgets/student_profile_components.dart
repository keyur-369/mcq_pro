import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';

/// Descriptor for a single read-only entry in `StudentAcademicInfoCard`.
class AcademicInfoEntry {
  const AcademicInfoEntry({
    required this.icon,
    required this.label,
    required this.value,
    this.fullWidthOnDesktop = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool fullWidthOnDesktop;
}

/// Top gradient card showing the student's initials avatar, name, role,
/// standard & division, roll number, and institution.
class StudentProfileHeader extends StatefulWidget {
  const StudentProfileHeader({
    super.key,
    required this.name,
    required this.initial,
    required this.standardClass,
    required this.division,
    required this.rollNo,
    required this.institution,
    this.isActive = true,
    this.compactHorizontal = false,
  });

  final String name;
  final String initial;
  final String standardClass;
  final String division;
  final String rollNo;
  final String institution;
  final bool isActive;
  final bool compactHorizontal;

  @override
  State<StudentProfileHeader> createState() => _StudentProfileHeaderState();
}

class _StudentProfileHeaderState extends State<StudentProfileHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _avatarController;
  late final Animation<double> _avatarScale;
  late final Animation<double> _avatarFade;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _avatarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    );
    _avatarScale = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _avatarController, curve: Curves.easeOutCubic),
    );
    _avatarFade = CurvedAnimation(
      parent: _avatarController,
      curve: Curves.easeOut,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _avatarController.value = 1.0;
      } else {
        _avatarController.forward();
      }
    }
  }

  @override
  void dispose() {
    _avatarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final avatarSize = widget.compactHorizontal ? 64.0 : 76.0;
    final avatarWidget = ScaleTransition(
      scale: _avatarScale,
      child: FadeTransition(
        opacity: _avatarFade,
        child: Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            color: StudentArcticPalette.lightCyan,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.72),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            widget.initial,
            style: TextStyle(
              color: StudentArcticPalette.primaryNavy,
              fontSize: widget.compactHorizontal ? 26 : 30,
              fontWeight: FontWeight.w800,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
        ),
      ),
    );

    final roleBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: const Text(
        'Student',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );

    final activeBadge = widget.isActive
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: StudentArcticPalette.successGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                CircleAvatar(radius: 3, backgroundColor: Colors.white),
                SizedBox(width: 5),
                Text(
                  'Active',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          )
        : null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              StudentArcticPalette.primaryNavy,
              StudentArcticPalette.primaryBlue,
              StudentArcticPalette.tealAccent,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: StudentArcticPalette.primaryNavy.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _ProfileHeaderDecorPainter()),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(widget.compactHorizontal ? 16 : 22),
              child: widget.compactHorizontal
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        avatarWidget,
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  fontFamilyFallback:
                                      StudentArcticPalette.fontFallback,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Std ${widget.standardClass} \u2022 Div ${widget.division} \u2022 Roll #${widget.rollNo}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(
                                      AppIcons.institutionOutline,
                                      size: 13,
                                      color: StudentArcticPalette.lightCyan,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      widget.institution,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.88,
                                        ),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  roleBadge,
                                  ?activeBadge,
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        avatarWidget,
                        const SizedBox(height: 14),
                        Text(
                          widget.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.25,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            roleBadge,
                            ?activeBadge,
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Std ${widget.standardClass} \u2022 Div ${widget.division}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Roll #${widget.rollNo}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: StudentArcticPalette.lightCyan,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.institution,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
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
    );
  }
}

class _ProfileHeaderDecorPainter extends CustomPainter {
  const _ProfileHeaderDecorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final circlePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.90, h * 0.18), w * 0.22, circlePaint);

    final wavePaint = Paint()
      ..color = StudentArcticPalette.cyanAccent.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.45, h * 0.60, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Individual read-only academic metadata row/tile inside `StudentAcademicInfoCard`.
class AcademicInfoItem extends StatelessWidget {
  const AcademicInfoItem({
    super.key,
    required this.entry,
    this.boxed = false,
  });

  final AcademicInfoEntry entry;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: StudentArcticPalette.lightCyan,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(
            entry.icon,
            size: 18,
            color: StudentArcticPalette.primaryBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                entry.label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: StudentArcticPalette.secondaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                entry.value,
                softWrap: true,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: StudentArcticPalette.primaryText,
                  height: 1.3,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (!boxed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: content,
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FBFE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudentArcticPalette.rowDivider),
      ),
      child: content,
    );
  }
}

/// Dedicated white card presenting all read-only student academic metadata.
class ProfileAcademicInfoCard extends StatelessWidget {
  const ProfileAcademicInfoCard({
    super.key,
    required this.entries,
    required this.useTwoColumnGrid,
  });

  final List<AcademicInfoEntry> entries;
  final bool useTwoColumnGrid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(useTwoColumnGrid ? 20 : 16),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: const [
              Icon(
                AppIcons.schoolOutline,
                size: 20,
                color: StudentArcticPalette.primaryBlue,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Academic Information',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!useTwoColumnGrid)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      color: StudentArcticPalette.rowDivider,
                    ),
                  AcademicInfoItem(entry: entries[i], boxed: false),
                ],
              ],
            )
          else
            _buildDesktopGrid(),
        ],
      ),
    );
  }

  Widget _buildDesktopGrid() {
    final rows = <Widget>[];
    var i = 0;
    while (i < entries.length) {
      final current = entries[i];
      final hasNext = i + 1 < entries.length;
      if (current.fullWidthOnDesktop || !hasNext) {
        rows.add(AcademicInfoItem(entry: current, boxed: true));
        i += 1;
      } else {
        final next = entries[i + 1];
        if (next.fullWidthOnDesktop) {
          rows.add(AcademicInfoItem(entry: current, boxed: true));
          i += 1;
        } else {
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: AcademicInfoItem(entry: current, boxed: true)),
                  const SizedBox(width: 12),
                  Expanded(child: AcademicInfoItem(entry: next, boxed: true)),
                ],
              ),
            ),
          );
          i += 2;
        }
      }
      if (i < entries.length) {
        rows.add(const SizedBox(height: 12));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}

/// Compact white card listing the student's actual enrolled subject chips.
class EnrolledSubjectsSection extends StatelessWidget {
  const EnrolledSubjectsSection({super.key, required this.subjects});

  final List<String> subjects;

  IconData _iconForSubject(String subject) {
    final s = subject.trim().toLowerCase();
    if (s.contains('phys')) return AppIcons.bolt;
    if (s.contains('chem')) return AppIcons.scienceOutline;
    if (s.contains('bio')) return AppIcons.biotech;
    if (s.contains('math')) return AppIcons.calculate;
    return AppIcons.menuBook;
  }

  String _displaySubjectName(String subject) {
    final clean = subject.trim();
    if (clean.toLowerCase() == 'math') return 'Mathematics';
    return clean;
  }

  @override
  Widget build(BuildContext context) {
    if (subjects.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: const [
              Icon(
                AppIcons.menuBook,
                size: 19,
                color: StudentArcticPalette.primaryBlue,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Enrolled Subjects',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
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
              for (final subject in subjects)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF7FC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: StudentArcticPalette.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _iconForSubject(subject),
                        size: 16,
                        color: StudentArcticPalette.tealAccent,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          _displaySubjectName(subject),
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: StudentArcticPalette.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Separate Account & Security card providing the existing Reset Password trigger.
class StudentAccountSecurityCard extends StatefulWidget {
  const StudentAccountSecurityCard({super.key, required this.onResetPassword});

  final VoidCallback onResetPassword;

  @override
  State<StudentAccountSecurityCard> createState() =>
      _StudentAccountSecurityCardState();
}

class _StudentAccountSecurityCardState
    extends State<StudentAccountSecurityCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: const [
              Icon(
                AppIcons.shieldOutline,
                size: 19,
                color: StudentArcticPalette.primaryBlue,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Account & Security',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                key: const ValueKey('profile_reset_password_row'),
                onTap: widget.onResetPassword,
                borderRadius: BorderRadius.circular(13),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: _hovered
                        ? StudentArcticPalette.lightCyan.withValues(alpha: 0.48)
                        : const Color(0xFFF6FBFE),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _hovered
                          ? StudentArcticPalette.cyanAccent
                          : StudentArcticPalette.cardBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: StudentArcticPalette.lightCyan,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          AppIcons.vpnKey,
                          size: 19,
                          color: StudentArcticPalette.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              'Reset Password',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: StudentArcticPalette.primaryText,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Manage your account password',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: StudentArcticPalette.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        AppIcons.chevronRight,
                        size: 18,
                        color: StudentArcticPalette.secondaryText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Separate restrained Log Out button with soft red surface and thin red border.
class StudentLogoutButton extends StatefulWidget {
  const StudentLogoutButton({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  State<StudentLogoutButton> createState() => _StudentLogoutButtonState();
}

class _StudentLogoutButtonState extends State<StudentLogoutButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: const ValueKey('profile_logout_button'),
          onTap: widget.onLogout,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              color: _hovered
                  ? const Color(0xFFFEE2E2)
                  : const Color(0xFFFFF5F5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hovered
                    ? StudentArcticPalette.errorRed.withValues(alpha: 0.55)
                    : const Color(0xFFFECACA),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  AppIcons.logout,
                  size: 19,
                  color: StudentArcticPalette.errorRed,
                ),
                SizedBox(width: 9),
                Text(
                  'Log Out',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.errorRed,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Loading skeleton matching both mobile single-column and desktop two-column layouts.
class StudentProfileSkeleton extends StatelessWidget {
  const StudentProfileSkeleton({super.key, required this.isTwoColumn});

  final bool isTwoColumn;

  @override
  Widget build(BuildContext context) {
    final leftCard = Container(
      height: isTwoColumn ? 270 : 124,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StudentArcticPalette.cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          _ProfileSkeletonBar(width: 66, height: 66, circle: true),
          SizedBox(height: 14),
          _ProfileSkeletonBar(width: 150, height: 18),
          SizedBox(height: 8),
          _ProfileSkeletonBar(width: 110, height: 13),
        ],
      ),
    );

    final rightCards = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: StudentArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: StudentArcticPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _ProfileSkeletonBar(width: 170, height: 18),
              SizedBox(height: 16),
              _ProfileSkeletonBar(width: double.infinity, height: 54),
              SizedBox(height: 12),
              _ProfileSkeletonBar(width: double.infinity, height: 54),
              SizedBox(height: 12),
              _ProfileSkeletonBar(width: double.infinity, height: 54),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 118,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: StudentArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: StudentArcticPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _ProfileSkeletonBar(width: 160, height: 16),
              SizedBox(height: 14),
              _ProfileSkeletonBar(width: double.infinity, height: 48),
            ],
          ),
        ),
      ],
    );

    if (isTwoColumn) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 320, child: leftCard),
          const SizedBox(width: 24),
          Expanded(child: rightCards),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [leftCard, const SizedBox(height: 16), rightCards],
    );
  }
}

class _ProfileSkeletonBar extends StatelessWidget {
  const _ProfileSkeletonBar({
    required this.width,
    required this.height,
    this.circle = false,
  });

  final double width;
  final double height;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: StudentArcticPalette.lightCyan.withValues(alpha: 0.7),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(10),
      ),
    );
  }
}
