import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/models/app_user.dart';

class AdminPasswordVaultScreen extends StatefulWidget {
  const AdminPasswordVaultScreen({super.key});

  @override
  State<AdminPasswordVaultScreen> createState() =>
      _AdminPasswordVaultScreenState();
}

class _AdminPasswordVaultScreenState extends State<AdminPasswordVaultScreen> {
  final _supabase = SupabaseService();
  final _searchController = TextEditingController();

  List<AppUser> _allUsers = [];
  bool _isLoading = true;
  String? _errorMessage;

  String _filterRole = 'all'; // 'all', 'teacher', 'student', 'admin'
  final Set<String> _revealedPasswords = {};

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      final list = await _supabase.getAllUsers();
      if (mounted) {
        setState(() {
          _allUsers = list;
          _errorMessage = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  List<AppUser> get _filteredUsers {
    final query = _searchController.text.trim().toLowerCase();
    return _allUsers.where((u) {
      // Role filter
      if (_filterRole != 'all' && u.role.toLowerCase() != _filterRole) {
        return false;
      }

      // Query filter
      if (query.isEmpty) return true;
      final name = (u.name ?? '').toLowerCase();
      final email = u.email.toLowerCase();
      final roll = (u.rollNo ?? '').toLowerCase();
      final tempPw = (u.temporaryPassword ?? '').toLowerCase();

      return name.contains(query) ||
          email.contains(query) ||
          roll.contains(query) ||
          tempPw.contains(query);
    }).toList();
  }

  void _showSetPasswordDialog(AppUser user) {
    String generateSimplePass() {
      const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ23456789';
      final rnd = Random();
      return List.generate(8, (_) => chars[rnd.nextInt(chars.length)]).join();
    }

    final passController = TextEditingController(
      text: user.isStudent ? '123456' : generateSimplePass(),
    );
    bool requirePasswordChange = true;

    showDialog(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: Row(
              children: [
                const Icon(
                  AppIcons.key,
                  color: AdminArcticPalette.oceanBlue,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Set Password: ${user.name ?? user.email}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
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
                    'Assign a known password for ${user.email}. You can immediately give this to the user for login.',
                    style: AppTextStyles.supporting,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: passController,
                          decoration: const InputDecoration(
                            labelText: 'New Password',
                            prefixIcon: Icon(AppIcons.lockOutline),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: () {
                          setDialogState(() {
                            passController.text = generateSimplePass();
                          });
                        },
                        icon: const Icon(AppIcons.refresh),
                        tooltip: 'Regenerate',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: requirePasswordChange,
                    title: const Text(
                      'Prompt user to change on next login',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onChanged: (val) {
                      setDialogState(() => requirePasswordChange = val ?? true);
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminArcticPalette.oceanBlue,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final newPass = passController.text.trim();
                  if (newPass.isEmpty) return;

                  Navigator.pop(ctx);
                  try {
                    await _supabase.adminSetUserPassword(
                      userId: user.id,
                      email: user.email,
                      newPassword: newPass,
                      mustChangePassword: requirePasswordChange,
                    );

                    // Copy to clipboard immediately
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            'Login Credentials\nEmail: ${user.email}\nPassword: $newPass',
                      ),
                    );

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'New password set for ${user.email}! Copied to clipboard.',
                          ),
                          backgroundColor: AdminArcticPalette.success,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    }
                    _loadUsers();
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error updating password: $e'),
                          backgroundColor: AdminArcticPalette.error,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Save & Copy'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _copyCredentials(AppUser user, String password) {
    Clipboard.setData(
      ClipboardData(
        text:
            'Login Credentials\nRole: ${user.role.toUpperCase()}\nEmail: ${user.email}\nPassword: $password',
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied login credentials for ${user.email} to clipboard!',
        ),
        backgroundColor: AdminArcticPalette.success,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredUsers;
    final total = _allUsers.length;
    final teachers = _allUsers.where((u) => u.role == 'teacher').length;
    final students = _allUsers.where((u) => u.role == 'student').length;

    return AdminArcticThemeScope(
      child: Scaffold(
        backgroundColor: AdminArcticPalette.pageBackgroundTop,
        appBar: AppBar(
          title: const Text('User Passwords & Vault'),
          actions: [
            IconButton(
              icon: const Icon(AppIcons.refresh),
              tooltip: 'Refresh',
              onPressed: _loadUsers,
            ),
          ],
        ),
        body: AdminArcticBackground(
          child: SafeArea(
            child: AnimatedPage(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final isWide = width >= 780;
                  final hPad = width < AdminBreakpoints.mobileMax ? 16.0 : 24.0;

                  return RefreshIndicator(
                    onRefresh: _loadUsers,
                    color: AdminArcticPalette.oceanBlue,
                    child: Scrollbar(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 80),
                        children: [
                          // Info Notice Banner
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AdminArcticPalette.cardSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AdminArcticPalette.cardBorder,
                              ),
                              boxShadow: AdminArcticPalette.cardShadow,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AdminArcticPalette.frostWhite,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    AppIcons.security,
                                    color: AdminArcticPalette.oceanBlue,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: const [
                                      Text(
                                        'Admin Password Vault',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: AdminArcticPalette.textPrimary,
                                        ),
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        'View active temporary passwords or immediately reissue a known password for any student or teacher who forgot their login credentials.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color:
                                              AdminArcticPalette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Search Bar & Filter Chips
                          if (isWide)
                            Row(
                              children: [
                                Expanded(child: _buildSearchField()),
                                const SizedBox(width: 12),
                                _buildFilterChipsRow(total, teachers, students),
                              ],
                            )
                          else ...[
                            _buildSearchField(),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: _buildFilterChipsRow(
                                total,
                                teachers,
                                students,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),

                          // Content States
                          if (_isLoading && _allUsers.isEmpty) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AdminArcticPalette.oceanBlue,
                                ),
                              ),
                            ),
                          ] else if (_errorMessage != null &&
                              _allUsers.isEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Icon(
                                      AppIcons.errorOutline,
                                      size: 48,
                                      color: AdminArcticPalette.error,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Error: $_errorMessage',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    const SizedBox(height: 12),
                                    ElevatedButton(
                                      onPressed: _loadUsers,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else if (filtered.isEmpty) ...[
                            AdminArcticCard(
                              padding: const EdgeInsets.symmetric(
                                vertical: 48,
                                horizontal: 24,
                              ),
                              child: Center(
                                child: Column(
                                  children: const [
                                    Icon(
                                      AppIcons.searchOff,
                                      size: 48,
                                      color: AdminArcticPalette.textMuted,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'No matching accounts found',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AdminArcticPalette.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else if (isWide) ...[
                            Builder(
                              builder: (context) {
                                final tileWidth = (width - hPad * 2 - 12) / 2;
                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: filtered
                                      .map(
                                        (user) => SizedBox(
                                          width: tileWidth,
                                          child: _buildVaultUserCard(user),
                                        ),
                                      )
                                      .toList(),
                                );
                              },
                            ),
                          ] else ...[
                            ...filtered.map(
                              (user) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildVaultUserCard(user),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search user by name, email, roll no...',
        hintStyle: const TextStyle(
          fontSize: 13,
          color: AdminArcticPalette.textMuted,
        ),
        prefixIcon: const Icon(AppIcons.search, size: 20),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(AppIcons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  Widget _buildFilterChipsRow(int total, int teachers, int students) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFilterChip('all', 'All Users ($total)'),
        const SizedBox(width: 8),
        _buildFilterChip('teacher', 'Teachers ($teachers)'),
        const SizedBox(width: 8),
        _buildFilterChip('student', 'Students ($students)'),
        const SizedBox(width: 8),
        _buildFilterChip('admin', 'Admins (${total - teachers - students})'),
      ],
    );
  }

  Widget _buildVaultUserCard(AppUser user) {
    final role = user.role.toLowerCase();
    final isTeacher = role == 'teacher';
    final isStudent = role == 'student';

    final roleColor = isTeacher
        ? AdminArcticPalette.oceanBlue
        : isStudent
        ? AdminArcticPalette.success
        : AdminArcticPalette.arcticBlue;

    final hasTempPassword =
        user.temporaryPassword != null &&
        user.temporaryPassword!.trim().isNotEmpty;
    final isRevealed = _revealedPasswords.contains(user.id);
    final passwordText = hasTempPassword ? user.temporaryPassword! : null;

    return AdminArcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: roleColor.withValues(alpha: 0.14),
                child: Text(
                  (user.name?.isNotEmpty == true ? user.name![0] : role[0])
                      .toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: roleColor,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Name & Email
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.name ?? 'User',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AdminArcticPalette.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            user.role.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: roleColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: AppTextStyles.supportingMid,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Credentials Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AdminArcticPalette.frostWhite,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AdminArcticPalette.cardBorder),
            ),
            child: Row(
              children: [
                Icon(
                  hasTempPassword ? AppIcons.key : AppIcons.lockOutline,
                  size: 18,
                  color: hasTempPassword
                      ? AdminArcticPalette.oceanBlue
                      : AdminArcticPalette.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: hasTempPassword
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Known / Temporary Password:',
                              style: AppTextStyles.captionTight,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isRevealed ? passwordText! : '••••••••••••',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isRevealed
                                    ? AdminArcticPalette.oceanBlue
                                    : AdminArcticPalette.textPrimary,
                                letterSpacing: isRevealed ? 1.0 : 2.0,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Permanent Password Set',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AdminArcticPalette.textPrimary,
                              ),
                            ),
                            Text(
                              'Stored as secure hash. Click "Reissue Pass" to assign a new known password.',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AdminArcticPalette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                ),

                if (hasTempPassword) ...[
                  IconButton(
                    icon: Icon(
                      isRevealed ? AppIcons.visibilityOff : AppIcons.visibility,
                      size: 18,
                      color: AdminArcticPalette.textSecondary,
                    ),
                    tooltip: isRevealed ? 'Hide' : 'Show',
                    onPressed: () {
                      setState(() {
                        if (isRevealed) {
                          _revealedPasswords.remove(user.id);
                        } else {
                          _revealedPasswords.add(user.id);
                        }
                      });
                    },
                  ),
                  IconButton(
                    icon: const Icon(
                      AppIcons.copy,
                      size: 18,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                    tooltip: 'Copy Credentials',
                    onPressed: () => _copyCredentials(user, passwordText!),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _showSetPasswordDialog(user),
                icon: const Icon(AppIcons.lockReset, size: 16),
                label: Text(
                  hasTempPassword
                      ? 'Change Password'
                      : 'Reissue / Set Password',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AdminArcticPalette.oceanBlue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _filterRole == value;
    return ChoiceChip(
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
        color: isSelected ? Colors.white : AdminArcticPalette.textPrimary,
      ),
      selected: isSelected,
      selectedColor: AdminArcticPalette.oceanBlue,
      backgroundColor: AdminArcticPalette.cardSurface,
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected
              ? AdminArcticPalette.oceanBlue
              : AdminArcticPalette.cardBorder,
        ),
      ),
      onSelected: (selected) {
        if (selected) setState(() => _filterRole = value);
      },
    );
  }
}
