import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/ai_generator_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/models/api_key.dart';

class AdminGeminiKeysScreen extends StatefulWidget {
  const AdminGeminiKeysScreen({super.key});

  @override
  State<AdminGeminiKeysScreen> createState() => _AdminGeminiKeysScreenState();
}

class _AdminGeminiKeysScreenState extends State<AdminGeminiKeysScreen> {
  final _supabase = SupabaseService();
  final _aiService = AiGeneratorService();
  final _searchController = TextEditingController();

  List<ApiKey> _allKeys = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _filter = 'all'; // 'all', 'active', 'inactive'

  // Set of key IDs whose actual string is temporarily revealed
  final Set<String> _revealedKeys = {};

  // Map of key ID -> testing status ('testing', 'valid', 'invalid')
  final Map<String, String> _testStatus = {};

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadKeys() async {
    setState(() => _isLoading = true);
    try {
      final keys = await _supabase.getAllApiKeysForAdmin();
      if (mounted) {
        setState(() {
          _allKeys = keys;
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

  List<ApiKey> get _filteredKeys {
    final query = _searchController.text.trim().toLowerCase();
    return _allKeys.where((k) {
      if (_filter == 'active' && !k.isActive) return false;
      if (_filter == 'inactive' && k.isActive) return false;
      if (query.isEmpty) return true;
      return k.name.toLowerCase().contains(query) ||
          k.key.toLowerCase().contains(query);
    }).toList();
  }

  String _maskKey(String raw) {
    if (raw.length <= 10) return '••••••••';
    return '${raw.substring(0, 7)}••••••••${raw.substring(raw.length - 4)}';
  }

  Future<void> _testKey(ApiKey key) async {
    setState(() => _testStatus[key.id] = 'testing');
    try {
      final isValid = await _aiService.verifyApiKey(key.key);
      if (mounted) {
        setState(() {
          _testStatus[key.id] = isValid ? 'valid' : 'invalid';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _testStatus[key.id] = 'invalid');
      }
    }
  }

  Future<void> _toggleKeyStatus(ApiKey key, bool newStatus) async {
    try {
      await _supabase.toggleApiKeyStatus(key.id, newStatus);
      await _loadKeys();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${key.name} marked as ${newStatus ? 'Active' : 'Inactive'}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AdminArcticPalette.error,
          ),
        );
      }
    }
  }

  Future<void> _deleteKey(ApiKey key) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdminArcticPalette.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  AppIcons.deleteForever,
                  color: AdminArcticPalette.error,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Delete Key?',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AdminArcticPalette.textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to permanently delete "${key.name}"?\nTeachers will no longer be able to generate tests with this key.',
            style: const TextStyle(
              fontSize: 14,
              color: AdminArcticPalette.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminArcticPalette.error,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        await _supabase.deleteApiKey(key.id);
        await _loadKeys();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Deleted "${key.name}"')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete key: $e'),
              backgroundColor: AdminArcticPalette.error,
            ),
          );
        }
      }
    }
  }

  void _showAddOrEditKeyDialog({ApiKey? existingKey}) {
    final isEdit = existingKey != null;
    final defaultName = isEdit
        ? existingKey.name
        : 'Gemini Key ${_allKeys.length + 1}';

    final nameController = TextEditingController(text: defaultName);
    final keyController = TextEditingController(
      text: isEdit ? existingKey.key : '',
    );
    bool isActive = isEdit ? existingKey.isActive : true;
    bool isVerifying = false;
    String? verifyResult; // 'valid', 'invalid'

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AdminArcticThemeScope(
        child: StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AdminArcticPalette.frostWhite,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isEdit ? AppIcons.edit : AppIcons.addCircleOutline,
                    color: AdminArcticPalette.oceanBlue,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isEdit ? 'Edit Gemini API Key' : 'Add Gemini API Key',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: AdminArcticPalette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Key Label / Name',
                      style: AppTextStyles.supportingStrong,
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Gemini 2.5 Flash Production',
                        prefixIcon: Icon(AppIcons.labelOutline, size: 20),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Text(
                          'Gemini API Key',
                          style: AppTextStyles.supportingStrong,
                        ),
                        const Spacer(),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () async {
                            final data = await Clipboard.getData(
                              Clipboard.kTextPlain,
                            );
                            if (data != null &&
                                data.text != null &&
                                data.text!.isNotEmpty) {
                              keyController.text = data.text!.trim();
                              setDialogState(() {
                                verifyResult = null;
                              });
                            }
                          },
                          icon: const Icon(AppIcons.paste, size: 16),
                          label: const Text(
                            'Paste',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: keyController,
                      onChanged: (_) {
                        if (verifyResult != null) {
                          setDialogState(() => verifyResult = null);
                        }
                      },
                      decoration: const InputDecoration(
                        hintText: 'AIzaSy...',
                        prefixIcon: Icon(AppIcons.key, size: 20),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Test Verification Button inside dialog
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: isVerifying
                              ? null
                              : () async {
                                  final text = keyController.text.trim();
                                  if (text.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter an API key to test',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  setDialogState(() {
                                    isVerifying = true;
                                    verifyResult = null;
                                  });
                                  final isValid = await _aiService.verifyApiKey(
                                    text,
                                  );
                                  setDialogState(() {
                                    isVerifying = false;
                                    verifyResult = isValid
                                        ? 'valid'
                                        : 'invalid';
                                  });
                                },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: AdminArcticPalette.oceanBlue,
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          icon: isVerifying
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  AppIcons.checkCircleOutline,
                                  size: 16,
                                ),
                          label: Text(
                            isVerifying ? 'Verifying...' : 'Test Connection',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (verifyResult == 'valid')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AdminArcticPalette.success.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  AppIcons.checkCircle,
                                  color: AdminArcticPalette.success,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Valid Key',
                                  style: TextStyle(
                                    color: AdminArcticPalette.success,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (verifyResult == 'invalid')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AdminArcticPalette.error.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  AppIcons.cancel,
                                  color: AdminArcticPalette.error,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Invalid or Expired',
                                  style: TextStyle(
                                    color: AdminArcticPalette.error,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Active Switch
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AdminArcticPalette.frostWhite,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AdminArcticPalette.cardBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Active Status',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AdminArcticPalette.textPrimary,
                                ),
                              ),
                              Text(
                                'Teachers can only select active keys',
                                style: AppTextStyles.captionTight,
                              ),
                            ],
                          ),
                          Switch(
                            value: isActive,
                            activeThumbColor: AdminArcticPalette.oceanBlue,
                            onChanged: (val) {
                              setDialogState(() => isActive = val);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final name = nameController.text.trim();
                  final key = keyController.text.trim();

                  if (name.isEmpty || key.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please enter both key name and API key string',
                        ),
                        backgroundColor: AdminArcticPalette.error,
                      ),
                    );
                    return;
                  }

                  try {
                    if (isEdit) {
                      await _supabase.updateApiKey(
                        id: existingKey.id,
                        name: name,
                        key: key,
                        isActive: isActive,
                      );
                    } else {
                      await _supabase.addApiKey(name, key, isActive: isActive);
                    }

                    if (!ctx.mounted || !mounted) return;
                    Navigator.pop(ctx);
                    await _loadKeys();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isEdit
                              ? 'Key "$name" updated successfully'
                              : 'Key "$name" added successfully',
                        ),
                      ),
                    );
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to save key: $e'),
                          backgroundColor: AdminArcticPalette.error,
                        ),
                      );
                    }
                  }
                },
                child: Text(isEdit ? 'Save Changes' : 'Add Key'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _allKeys.where((k) => k.isActive).length;
    final totalTokens = _allKeys.fold<int>(
      0,
      (sum, item) => sum + item.tokensUsed,
    );

    return AdminArcticThemeScope(
      child: Scaffold(
        backgroundColor: AdminArcticPalette.pageBackgroundTop,
        body: AdminArcticBackground(
          child: SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: AnimatedPage(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final isWide = width >= 840;
                        final hPad =
                            width < AdminBreakpoints.mobileMax ? 16.0 : 24.0;

                        return RefreshIndicator(
                          onRefresh: _loadKeys,
                          color: AdminArcticPalette.oceanBlue,
                          child: Scrollbar(
                            child: ListView(
                              padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 80),
                              children: [
                                _buildSummaryCards(activeCount, totalTokens),
                                const SizedBox(height: 16),
                                _buildSearchAndFilters(isWide: isWide),
                                const SizedBox(height: 16),
                                if (_isLoading)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 40),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AdminArcticPalette.oceanBlue,
                                      ),
                                    ),
                                  )
                                else if (_errorMessage != null)
                                  _buildErrorView()
                                else if (_filteredKeys.isEmpty)
                                  _buildEmptyView()
                                else if (isWide)
                                  Builder(
                                    builder: (context) {
                                      final tileWidth =
                                          (width - hPad * 2 - 12) / 2;
                                      return Wrap(
                                        spacing: 12,
                                        runSpacing: 12,
                                        children: _filteredKeys
                                            .map(
                                              (k) => SizedBox(
                                                width: tileWidth,
                                                child: _buildKeyCard(k),
                                              ),
                                            )
                                            .toList(),
                                      );
                                    },
                                  )
                                else
                                  ..._filteredKeys.map((k) => _buildKeyCard(k)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showAddOrEditKeyDialog(),
          icon: const Icon(AppIcons.add),
          label: const Text('Add Gemini Key'),
          backgroundColor: AdminArcticPalette.oceanBlue,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        border: const Border(
          bottom: BorderSide(color: AdminArcticPalette.cardBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              AppIcons.arrowBack,
              color: AdminArcticPalette.textPrimary,
            ),
            onPressed: () => Navigator.pop(context),
            tooltip: 'Back to Dashboard',
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gemini AI Keys',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AdminArcticPalette.textPrimary,
                  ),
                ),
                Text(
                  'Only Admin can manage keys • Teachers can select & use',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AdminArcticPalette.textSecondary.withValues(
                      alpha: 0.9,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              AppIcons.refresh,
              color: AdminArcticPalette.oceanBlue,
            ),
            onPressed: _isLoading ? null : _loadKeys,
            tooltip: 'Refresh',
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(int activeCount, int totalTokens) {
    return Row(
      children: [
        Expanded(
          child: _metricTile(
            label: 'Total Keys',
            value: '${_allKeys.length}',
            icon: AppIcons.vpnKey,
            color: AdminArcticPalette.oceanBlue,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _metricTile(
            label: 'Active Keys',
            value: '$activeCount',
            icon: AppIcons.checkCircle,
            color: AdminArcticPalette.success,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _metricTile(
            label: 'Total Tokens',
            value: _formatTokens(totalTokens),
            icon: AppIcons.bolt,
            color: AdminArcticPalette.arcticBlue,
          ),
        ),
      ],
    );
  }

  String _formatTokens(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return '$count';
  }

  Widget _metricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminArcticPalette.cardBorder),
        boxShadow: AdminArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters({required bool isWide}) {
    final searchField = TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search by key name or snippet...',
        prefixIcon: const Icon(
          AppIcons.search,
          color: AdminArcticPalette.textSecondary,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(AppIcons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );

    final chips = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _filterChip('All', 'all', _allKeys.length),
        const SizedBox(width: 8),
        _filterChip(
          'Active',
          'active',
          _allKeys.where((k) => k.isActive).length,
        ),
        const SizedBox(width: 8),
        _filterChip(
          'Inactive',
          'inactive',
          _allKeys.where((k) => !k.isActive).length,
        ),
      ],
    );

    if (isWide) {
      return Row(
        children: [
          Expanded(child: searchField),
          const SizedBox(width: 12),
          chips,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [searchField, const SizedBox(height: 10), chips],
    );
  }

  Widget _filterChip(String title, String value, int count) {
    final isSelected = _filter == value;
    return InkWell(
      onTap: () => setState(() => _filter = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AdminArcticPalette.oceanBlue : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AdminArcticPalette.oceanBlue
                : AdminArcticPalette.cardBorder,
          ),
        ),
        child: Text(
          '$title ($count)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : AdminArcticPalette.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildKeyCard(ApiKey key) {
    final isRevealed = _revealedKeys.contains(key.id);
    final status = _testStatus[key.id];

    return AdminArcticCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:
                      (key.isActive
                              ? AdminArcticPalette.oceanBlue
                              : AdminArcticPalette.textMuted)
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  AppIcons.vpnKey,
                  color: key.isActive
                      ? AdminArcticPalette.oceanBlue
                      : AdminArcticPalette.textMuted,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      key.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AdminArcticPalette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: key.isActive
                                ? AdminArcticPalette.success.withValues(
                                    alpha: 0.12,
                                  )
                                : AdminArcticPalette.error.withValues(
                                    alpha: 0.12,
                                  ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            key.isActive ? 'Active' : 'Inactive',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: key.isActive
                                  ? AdminArcticPalette.success
                                  : AdminArcticPalette.error,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${key.tokensUsed} tokens used',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AdminArcticPalette.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Switch(
                value: key.isActive,
                activeThumbColor: AdminArcticPalette.oceanBlue,
                onChanged: (val) => _toggleKeyStatus(key, val),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // API Key snippet container
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AdminArcticPalette.frostWhite,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AdminArcticPalette.cardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    isRevealed ? key.key : _maskKey(key.key),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isRevealed
                          ? AdminArcticPalette.textPrimary
                          : AdminArcticPalette.textSecondary,
                      letterSpacing: isRevealed ? 0 : 1.2,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isRevealed ? AppIcons.visibilityOff : AppIcons.visibility,
                    size: 18,
                    color: AdminArcticPalette.textSecondary,
                  ),
                  tooltip: isRevealed ? 'Hide Key' : 'Reveal Key',
                  onPressed: () {
                    setState(() {
                      if (isRevealed) {
                        _revealedKeys.remove(key.id);
                      } else {
                        _revealedKeys.add(key.id);
                      }
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(
                    AppIcons.copy,
                    size: 18,
                    color: AdminArcticPalette.textSecondary,
                  ),
                  tooltip: 'Copy Key',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: key.key));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Copied "${key.name}" to clipboard'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Action row: Test / Edit / Delete
          Row(
            children: [
              // Test verification button
              InkWell(
                onTap: status == 'testing' ? null : () => _testKey(key),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AdminArcticPalette.cardSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AdminArcticPalette.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (status == 'testing')
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (status == 'valid')
                        const Icon(
                          AppIcons.checkCircle,
                          color: AdminArcticPalette.success,
                          size: 15,
                        )
                      else if (status == 'invalid')
                        const Icon(
                          AppIcons.errorOutline,
                          color: AdminArcticPalette.error,
                          size: 15,
                        )
                      else
                        const Icon(
                          AppIcons.playCircleOutline,
                          color: AdminArcticPalette.oceanBlue,
                          size: 15,
                        ),
                      const SizedBox(width: 5),
                      Text(
                        status == 'testing'
                            ? 'Testing...'
                            : status == 'valid'
                            ? 'Key Working'
                            : status == 'invalid'
                            ? 'Failed'
                            : 'Test Key',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: status == 'valid'
                              ? AdminArcticPalette.success
                              : status == 'invalid'
                              ? AdminArcticPalette.error
                              : AdminArcticPalette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),

              // Edit Button
              IconButton(
                icon: const Icon(
                  AppIcons.editOutline,
                  size: 20,
                  color: AdminArcticPalette.oceanBlue,
                ),
                tooltip: 'Edit Key',
                onPressed: () => _showAddOrEditKeyDialog(existingKey: key),
              ),

              // Delete Button
              IconButton(
                icon: const Icon(
                  AppIcons.deleteOutline,
                  size: 20,
                  color: AdminArcticPalette.error,
                ),
                tooltip: 'Delete Key',
                onPressed: () => _deleteKey(key),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AdminArcticPalette.frostWhite,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.vpnKey,
                size: 44,
                color: AdminArcticPalette.oceanBlue,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Gemini Keys Found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tap the "+ Add Gemini Key" button below to add an API key.',
              textAlign: TextAlign.center,
              style: AppTextStyles.supporting,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(
              AppIcons.errorOutline,
              size: 40,
              color: AdminArcticPalette.error,
            ),
            const SizedBox(height: 12),
            Text(
              'Failed to load keys: $_errorMessage',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AdminArcticPalette.error,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _loadKeys, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
