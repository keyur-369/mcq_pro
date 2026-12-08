import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/screens/admin_gemini_keys_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_institutions_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_materials_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_sidebar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_filter_toolbar.dart';
import 'package:mcq_test_app/features/admin/widgets/password_vault_components.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_paged_grid.dart';
import 'package:mcq_test_app/features/admin/widgets/teacher_form_components.dart';
import 'package:mcq_test_app/models/app_user.dart';

enum VaultSortOption { nameAsc, nameDesc }

/// Responsive Arctic Ice Admin Password Vault across Mobile, Tablet, and Web.
class AdminPasswordVaultScreen extends StatefulWidget {
  const AdminPasswordVaultScreen({
    super.key,
    this.initialUsers,
    this.returnToMaterials = false,
  });

  final bool returnToMaterials;

  /// Optional fixture list used in offline widget tests.
  final List<AppUser>? initialUsers;

  @override
  State<AdminPasswordVaultScreen> createState() =>
      _AdminPasswordVaultScreenState();
}

class _AdminPasswordVaultScreenState extends State<AdminPasswordVaultScreen>
    with SingleTickerProviderStateMixin {
  static const int _mobilePageSize = 15;

  final _supabase = SupabaseService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _spinController;

  List<AppUser> _allUsers = const [];
  List<AppUser> _filteredCache = const [];
  bool _isLoading = true;
  String? _errorMessage;

  String _filterRole = 'all'; // all, student, teacher, admin
  String _filterPasswordStatus = 'all'; // all, permanent, temporary
  VaultSortOption _sortOption = VaultSortOption.nameAsc;
  int _filterVersion = 0;
  int _mobilePage = 0;

  bool? _userCollapsedSidebar;

  int _studentCount = 0;
  int _teacherCount = 0;
  int _adminCount = 0;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.initialUsers != null) {
      _allUsers = widget.initialUsers!;
      _isLoading = false;
      _recomputeStats();
      _recomputeFiltered();
    } else {
      _loadUsers();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _hasStoredTempPassword(AppUser user) =>
      user.temporaryPassword != null &&
      user.temporaryPassword!.trim().isNotEmpty;

  bool _hasTemporaryPassword(AppUser user) =>
      _hasStoredTempPassword(user) || user.mustChangePassword;

  void _recomputeStats() {
    var students = 0;
    var teachers = 0;
    var admins = 0;
    for (final u in _allUsers) {
      final role = u.role.toLowerCase();
      if (role == 'student') {
        students++;
      } else if (role == 'teacher') {
        teachers++;
      } else {
        admins++;
      }
    }
    _studentCount = students;
    _teacherCount = teachers;
    _adminCount = admins;
  }

  void _recomputeFiltered() {
    final query = _searchController.text.trim().toLowerCase();

    final list = _allUsers.where((u) {
      final role = u.role.toLowerCase();
      if (_filterRole != 'all') {
        if (_filterRole == 'admin') {
          if (role == 'student' || role == 'teacher') return false;
        } else if (role != _filterRole) {
          return false;
        }
      }

      if (_filterPasswordStatus == 'temporary' && !_hasTemporaryPassword(u)) {
        return false;
      }
      if (_filterPasswordStatus == 'permanent' && _hasTemporaryPassword(u)) {
        return false;
      }

      if (query.isEmpty) return true;
      final name = (u.name ?? '').toLowerCase();
      final email = u.email.toLowerCase();
      final roll = (u.rollNo ?? '').toLowerCase();
      return name.contains(query) ||
          email.contains(query) ||
          roll.contains(query);
    }).toList();

    list.sort((a, b) {
      final nameA = (a.name ?? a.email).trim().toLowerCase();
      final nameB = (b.name ?? b.email).trim().toLowerCase();
      final cmp = nameA.compareTo(nameB);
      if (cmp != 0) {
        return _sortOption == VaultSortOption.nameAsc ? cmp : -cmp;
      }
      return a.email.toLowerCase().compareTo(b.email.toLowerCase());
    });

    _filteredCache = list;
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    _spinController.repeat();
    try {
      final list = await _supabase.getAllUsers();
      if (mounted) {
        _spinController
          ..stop()
          ..reset();
        setState(() {
          _allUsers = list;
          _errorMessage = null;
          _isLoading = false;
          _mobilePage = 0;
          _recomputeStats();
          _recomputeFiltered();
        });
      }
    } catch (e) {
      if (mounted) {
        _spinController
          ..stop()
          ..reset();
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _clearAllFilters() {
    _searchController.clear();
    setState(() {
      _filterRole = 'all';
      _filterPasswordStatus = 'all';
      _mobilePage = 0;
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  void _onSearchChanged(String _) {
    setState(() {
      _mobilePage = 0;
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  void _setRoleFilter(String value) {
    setState(() {
      _filterRole = value;
      _mobilePage = 0;
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  void _setPasswordStatusFilter(String value) {
    setState(() {
      _filterPasswordStatus = value;
      _mobilePage = 0;
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  void _setSortOption(VaultSortOption option) {
    setState(() {
      _sortOption = option;
      _mobilePage = 0;
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  String _sortLabel(VaultSortOption option) {
    return switch (option) {
      VaultSortOption.nameAsc => 'Name (A–Z)',
      VaultSortOption.nameDesc => 'Name (Z–A)',
    };
  }

  int get _activeFilterCount {
    var count = 0;
    if (_filterRole != 'all') count++;
    if (_filterPasswordStatus != 'all') count++;
    return count;
  }

  Future<void> _openResetPasswordFlow(AppUser user) async {
    final isMobile = MediaQuery.sizeOf(context).width < AdminBreakpoints.mobileMax;
    final hasTemp = _hasTemporaryPassword(user);

    Future<void> performReset(
      String newPassword,
      bool requirePasswordChange,
    ) async {
      await _supabase.adminSetUserPassword(
        userId: user.id,
        email: user.email,
        newPassword: newPassword,
        mustChangePassword: requirePasswordChange,
      );
    }

    String? updatedPassword;
    if (isMobile) {
      updatedPassword = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: PasswordResetDialog(
            user: user,
            hasTemporaryPassword: hasTemp,
            onConfirmReset: performReset,
            asBottomSheet: true,
          ),
        ),
      );
    } else {
      updatedPassword = await showDialog<String>(
        context: context,
        builder: (ctx) => PasswordResetDialog(
          user: user,
          hasTemporaryPassword: hasTemp,
          onConfirmReset: performReset,
        ),
      );
    }

    if (updatedPassword != null && updatedPassword.isNotEmpty) {
      await Clipboard.setData(
        ClipboardData(
          text:
              'Login Credentials\nEmail: ${user.email}\nPassword: $updatedPassword',
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'New password set for ${user.email}! Copied to clipboard.',
              ),
              backgroundColor: AdminArcticPalette.success,
              duration: const Duration(seconds: 4),
            ),
          );
      }
      if (widget.initialUsers == null) {
        await _loadUsers();
      }
    }
  }

  void _openViewTempCredentials(AppUser user) {
    if (!_hasStoredTempPassword(user)) return;
    showDialog<void>(
      context: context,
      builder: (_) => TempCredentialInspectDialog(user: user),
    );
  }

  void _showFiltersSheet() {
    var draftRole = _filterRole;
    var draftStatus = _filterPasswordStatus;
    final total = _allUsers.length;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AdminArcticThemeScope(
        child: StatefulBuilder(
          builder: (ctx, setSheetState) {
            Widget choicePill({
              required String label,
              required bool selected,
              required VoidCallback onTap,
            }) {
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => onTap(),
                selectedColor: AdminArcticPalette.oceanBlue,
                backgroundColor: AdminArcticPalette.frostWhite,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : AdminArcticPalette.deepArctic,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: selected
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.cardBorder,
                  ),
                ),
              );
            }

            return Container(
              decoration: const BoxDecoration(
                color: AdminArcticPalette.cardSurface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.paddingOf(ctx).bottom + 20,
              ),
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
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Filter Vault Accounts',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AdminArcticPalette.deepArctic,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            draftRole = 'all';
                            draftStatus = 'all';
                          });
                        },
                        child: const Text('Reset Filters'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Role',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AdminArcticPalette.deepArctic,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      choicePill(
                        label: 'All Users ($total)',
                        selected: draftRole == 'all',
                        onTap: () => setSheetState(() => draftRole = 'all'),
                      ),
                      choicePill(
                        label: 'Students ($_studentCount)',
                        selected: draftRole == 'student',
                        onTap: () => setSheetState(() => draftRole = 'student'),
                      ),
                      choicePill(
                        label: 'Teachers ($_teacherCount)',
                        selected: draftRole == 'teacher',
                        onTap: () => setSheetState(() => draftRole = 'teacher'),
                      ),
                      choicePill(
                        label: 'Admins ($_adminCount)',
                        selected: draftRole == 'admin',
                        onTap: () => setSheetState(() => draftRole = 'admin'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Password Status',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AdminArcticPalette.deepArctic,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      choicePill(
                        label: 'All Statuses',
                        selected: draftStatus == 'all',
                        onTap: () => setSheetState(() => draftStatus = 'all'),
                      ),
                      choicePill(
                        label: 'Permanent Password Set',
                        selected: draftStatus == 'permanent',
                        onTap: () =>
                            setSheetState(() => draftStatus = 'permanent'),
                      ),
                      choicePill(
                        label: 'Temporary Password Active',
                        selected: draftStatus == 'temporary',
                        onTap: () =>
                            setSheetState(() => draftStatus = 'temporary'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _clearAllFilters();
                          },
                          child: const Text('Reset Filters'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminArcticPalette.oceanBlue,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _filterRole = draftRole;
                              _filterPasswordStatus = draftStatus;
                              _mobilePage = 0;
                              _filterVersion++;
                              _recomputeFiltered();
                            });
                          },
                          child: const Text('Apply Filters'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildDesktopFilterControls(bool isFiltering) {
    final total = _allUsers.length;
    return [
      AdminFilterSheetButton(
        activeCount: _activeFilterCount,
        onTap: _showFiltersSheet,
      ),
      AdminFilterPillDropdown(
        label: 'Role',
        currentValue: _filterRole,
        displayValue: switch (_filterRole) {
          'student' => 'Students',
          'teacher' => 'Teachers',
          'admin' => 'Admins',
          _ => null,
        },
        items: [
          AdminFilterOption('all', 'All Users ($total)'),
          AdminFilterOption('student', 'Students ($_studentCount)'),
          AdminFilterOption('teacher', 'Teachers ($_teacherCount)'),
          AdminFilterOption('admin', 'Admins ($_adminCount)'),
        ],
        onSelected: _setRoleFilter,
      ),
      AdminFilterPillDropdown(
        label: 'Status',
        currentValue: _filterPasswordStatus,
        displayValue: switch (_filterPasswordStatus) {
          'permanent' => 'Permanent',
          'temporary' => 'Temporary',
          _ => null,
        },
        items: const [
          AdminFilterOption('all', 'All Statuses'),
          AdminFilterOption('permanent', 'Permanent Password Set'),
          AdminFilterOption('temporary', 'Temporary Password Active'),
        ],
        onSelected: _setPasswordStatusFilter,
      ),
      if (isFiltering) AdminResetFiltersPill(onTap: _clearAllFilters),
    ];
  }

  Widget _buildMobileRoleChip(String value, String label) {
    final selected = _filterRole == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _setRoleFilter(value),
      selectedColor: AdminArcticPalette.oceanBlue,
      backgroundColor: AdminArcticPalette.cardSurface,
      checkmarkColor: Colors.white,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        color: selected ? Colors.white : AdminArcticPalette.deepArctic,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected
              ? AdminArcticPalette.oceanBlue
              : AdminArcticPalette.cardBorder,
        ),
      ),
    );
  }

  Widget _buildDesktopHeaderBar({
    required bool sidebarCollapsed,
    required double horizontalPadding,
    required VoidCallback onToggleSidebar,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        16,
        horizontalPadding,
        12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _VaultHeaderIconButton(
                icon: sidebarCollapsed
                    ? Icons.menu_rounded
                    : Icons.menu_open_rounded,
                tooltip: sidebarCollapsed
                    ? 'Expand sidebar'
                    : 'Collapse sidebar',
                onPressed: onToggleSidebar,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'User Passwords & Vault',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AdminArcticPalette.deepArctic,
                        letterSpacing: -0.35,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Manage temporary credentials and securely reset passwords',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AdminArcticPalette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(AppIcons.arrowBack, size: 16),
                label: const Text('Back'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminArcticPalette.deepArctic,
                  side: const BorderSide(color: AdminArcticPalette.cardBorder),
                  backgroundColor: AdminArcticPalette.cardSurface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _VaultHeaderIconButton(
                tooltip: 'Refresh',
                onPressed: _isLoading ? null : _loadUsers,
                iconWidget: RotationTransition(
                  turns: _spinController,
                  child: const Icon(
                    AppIcons.refresh,
                    size: 19,
                    color: AdminArcticPalette.deepArctic,
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: const LinearProgressIndicator(
                minHeight: 3,
                backgroundColor: AdminArcticPalette.frostWhite,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AdminArcticPalette.arcticBlue,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVaultBody({required double width}) {
    final isMobile = width < AdminBreakpoints.mobileMax;
    final useTable = width >= 900;
    final useTwoColumns = !useTable && width >= 600;
    final horizontalPadding = isMobile
        ? AdminArcticPalette.screenPaddingMobile
        : AdminArcticPalette.screenPaddingDesktop;

    final filtered = _filteredCache;
    final total = _allUsers.length;
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final isFiltering = hasQuery || _activeFilterCount > 0;

    final mobilePageCount = math.max(
      1,
      (filtered.length / _mobilePageSize).ceil(),
    );
    final safeMobilePage = _mobilePage.clamp(0, mobilePageCount - 1);
    final mobileStart = safeMobilePage * _mobilePageSize;
    final mobileEnd = math.min(
      filtered.length,
      mobileStart + _mobilePageSize,
    );
    final visibleMobileUsers = filtered.isEmpty
        ? const <AppUser>[]
        : filtered.sublist(mobileStart, mobileEnd);

    return RefreshIndicator(
      onRefresh: _loadUsers,
      color: AdminArcticPalette.oceanBlue,
      backgroundColor: AdminArcticPalette.cardSurface,
      child: Scrollbar(
        controller: _scrollController,
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            isMobile ? 14 : 6,
            horizontalPadding,
            32,
          ),
          children: [
            // ── Compact Security Notice Banner ──
            const PasswordVaultSecurityBanner(),
            SizedBox(height: isMobile ? 12 : 16),

            // ── Four Role Statistics Cards ──
            PasswordVaultStatisticsGrid(
              totalUsers: total,
              students: _studentCount,
              teachers: _teacherCount,
              admins: _adminCount,
            ),
            SizedBox(height: isMobile ? 14 : 18),

            // ── Search, Role & Password Status Filters ──
            if (isMobile) ...[
              Row(
                children: [
                  Expanded(
                    child: AdminUserSearchBar(
                      controller: _searchController,
                      hintText: 'Search user by name, email, or roll no...',
                      onChanged: _onSearchChanged,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AdminFilterSheetButton(
                    activeCount: _activeFilterCount,
                    onTap: _showFiltersSheet,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildMobileRoleChip('all', 'All Users ($total)'),
                  _buildMobileRoleChip('student', 'Students ($_studentCount)'),
                  _buildMobileRoleChip('teacher', 'Teachers ($_teacherCount)'),
                  _buildMobileRoleChip('admin', 'Admins ($_adminCount)'),
                ],
              ),
              if (isFiltering) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AdminResetFiltersPill(onTap: _clearAllFilters),
                ),
              ],
            ] else
              AdminUserFilterToolbar(
                availableWidth: width,
                searchBar: AdminUserSearchBar(
                  controller: _searchController,
                  hintText: 'Search user by name, email, or roll no...',
                  onChanged: _onSearchChanged,
                ),
                filterControls: _buildDesktopFilterControls(isFiltering),
              ),
            const SizedBox(height: 14),

            // ── Result Count & Sort Control ──
            if (_allUsers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AdminUserResultHeader(
                  title: isFiltering
                      ? '${filtered.length} of $total users'
                      : 'All users ($total)',
                  isMobile: isMobile,
                  sortControl: AdminSortPillDropdown<VaultSortOption>(
                    tooltip: 'Sort users',
                    currentValue: _sortOption,
                    options: VaultSortOption.values,
                    labelOf: _sortLabel,
                    onSelected: _setSortOption,
                  ),
                ),
              ),

            // ── Content States / Table / Paged Cards ──
            if (_isLoading && _allUsers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AdminArcticPalette.oceanBlue,
                  ),
                ),
              )
            else if (_errorMessage != null && _allUsers.isEmpty)
              AdminArcticCard(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(
                      AppIcons.errorOutline,
                      size: 46,
                      color: AdminArcticPalette.error,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Failed to load Password Vault',
                      style: AppTextStyles.screenTitle,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.supporting,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _loadUsers,
                      icon: const Icon(AppIcons.refresh, size: 17),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (filtered.isEmpty)
              AdminArcticCard(
                padding: const EdgeInsets.symmetric(
                  vertical: 42,
                  horizontal: 24,
                ),
                child: Column(
                  children: [
                    const Icon(
                      AppIcons.searchOff,
                      size: 44,
                      color: AdminArcticPalette.textMuted,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No matching accounts found',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AdminArcticPalette.deepArctic,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Try adjusting your search query, role, or password status filter.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.supporting,
                    ),
                    if (isFiltering) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _clearAllFilters,
                        icon: const Icon(AppIcons.filterOff, size: 16),
                        label: const Text('Reset Filters'),
                      ),
                    ],
                  ],
                ),
              )
            else if (useTable)
              PasswordVaultDataTable(
                users: filtered,
                sortAscending: _sortOption == VaultSortOption.nameAsc,
                resetPageKey: _filterVersion,
                hasTemporaryPasswordOf: _hasTemporaryPassword,
                hasStoredTempPasswordOf: _hasStoredTempPassword,
                onToggleNameSort: (ascending) => _setSortOption(
                  ascending ? VaultSortOption.nameAsc : VaultSortOption.nameDesc,
                ),
                onResetPassword: _openResetPasswordFlow,
                onViewTempCredentials: _openViewTempCredentials,
              )
            else if (useTwoColumns)
              ResponsiveAdminPagedGrid(
                key: ValueKey('vault-grid-$_filterVersion'),
                availableWidth: width - horizontalPadding * 2,
                spacing: 14,
                pageSize: 20,
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final user = filtered[index];
                  return PasswordVaultUserCard(
                    user: user,
                    hasTemporaryPassword: _hasTemporaryPassword(user),
                    hasStoredTempPassword: _hasStoredTempPassword(user),
                    onResetPassword: () => _openResetPasswordFlow(user),
                    onViewTempCredentials: () => _openViewTempCredentials(user),
                  );
                },
              )
            else ...[
              ...visibleMobileUsers.map(
                (user) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PasswordVaultUserCard(
                    user: user,
                    hasTemporaryPassword: _hasTemporaryPassword(user),
                    hasStoredTempPassword: _hasStoredTempPassword(user),
                    onResetPassword: () => _openResetPasswordFlow(user),
                    onViewTempCredentials: () => _openViewTempCredentials(user),
                  ),
                ),
              ),
              if (filtered.length > _mobilePageSize)
                _MobilePaginationFooter(
                  start: mobileStart + 1,
                  end: mobileEnd,
                  total: filtered.length,
                  currentPage: safeMobilePage,
                  pageCount: mobilePageCount,
                  onPageChanged: (page) => setState(() => _mobilePage = page),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminArcticThemeScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isMobile = AdminBreakpoints.isMobile(width);
          final isDesktop = AdminBreakpoints.isDesktop(width);
          final collapsed = _userCollapsedSidebar ?? !isDesktop;

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: isMobile
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: AdminArcticPalette.pageBackgroundTop,
              body: isMobile
                  ? Column(
                      children: [
                        ArcticWaveHeader(
                          title: 'User Passwords & Vault',
                          subtitle:
                              'Manage temporary credentials and reset access',
                          isCompact: true,
                          onBack: () => Navigator.maybePop(context),
                          actions: [
                            IconButton(
                              onPressed: _isLoading ? null : _loadUsers,
                              tooltip: 'Refresh',
                              style: IconButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: RotationTransition(
                                turns: _spinController,
                                child: const Icon(AppIcons.refresh, size: 19),
                              ),
                            ),
                          ],
                        ),
                        Expanded(
                          child: AdminArcticBackground(
                            constrainContent: false,
                            child: SafeArea(
                              top: false,
                              child: LayoutBuilder(
                                builder: (context, inner) =>
                                    _buildVaultBody(width: inner.maxWidth),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        AdminDesktopSidebar(
                          selectedTabIndex: -1,
                          selectedSecondaryIndex: 0,
                          collapsed: collapsed,
                          onSelectTab: (tabIndex) {
                            Navigator.pop(context, tabIndex);
                          },
                          onOpenPasswordVault: () {},
                          onOpenMaterials: () async {
                            if (widget.returnToMaterials) {
                              Navigator.pop(context);
                              return;
                            }
                            final tab = await Navigator.push<int>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AdminMaterialsScreen(
                                  initialSidebarCollapsed: collapsed,
                                  returnToVault: true,
                                ),
                              ),
                            );
                            if (context.mounted && tab != null) {
                              Navigator.pop(context, tab);
                            }
                          },
                          onOpenGeminiKeys: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminGeminiKeysScreen(),
                              ),
                            );
                          },
                          onOpenInstitutions: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminInstitutionsScreen(),
                              ),
                            );
                          },
                        ),
                        Expanded(
                          child: AdminArcticBackground(
                            constrainContent: false,
                            showHeaderWaves: true,
                            child: SafeArea(
                              left: false,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: AdminBreakpoints.desktopContentMax,
                                  ),
                                  child: Column(
                                    children: [
                                      _buildDesktopHeaderBar(
                                        sidebarCollapsed: collapsed,
                                        horizontalPadding: isDesktop
                                            ? AdminArcticPalette
                                                  .screenPaddingDesktop
                                            : AdminArcticPalette
                                                  .screenPaddingMobile,
                                        onToggleSidebar: () {
                                          setState(
                                            () => _userCollapsedSidebar =
                                                !collapsed,
                                          );
                                        },
                                      ),
                                      Expanded(
                                        child: LayoutBuilder(
                                          builder: (context, pane) =>
                                              _buildVaultBody(
                                                width: pane.maxWidth,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _VaultHeaderIconButton extends StatelessWidget {
  const _VaultHeaderIconButton({
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.iconWidget,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          mouseCursor: SystemMouseCursors.click,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminArcticPalette.cardBorder),
            ),
            alignment: Alignment.center,
            child:
                iconWidget ??
                Icon(icon, size: 19, color: AdminArcticPalette.deepArctic),
          ),
        ),
      ),
    );
  }
}

class _MobilePaginationFooter extends StatelessWidget {
  const _MobilePaginationFooter({
    required this.start,
    required this.end,
    required this.total,
    required this.currentPage,
    required this.pageCount,
    required this.onPageChanged,
  });

  final int start;
  final int end;
  final int total;
  final int currentPage;
  final int pageCount;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final canPrev = currentPage > 0;
    final canNext = currentPage < pageCount - 1;

    return AdminArcticCard(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          Text(
            'Showing $start–$end of $total users',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AdminArcticPalette.textSecondary,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: canPrev ? () => onPageChanged(currentPage - 1) : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text('Prev', style: TextStyle(fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '${currentPage + 1} / $pageCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminArcticPalette.deepArctic,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: canNext ? () => onPageChanged(currentPage + 1) : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text('Next', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
