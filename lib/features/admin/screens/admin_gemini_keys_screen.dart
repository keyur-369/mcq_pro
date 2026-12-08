import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/ai_generator_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/ai_keys_components.dart';
import 'package:mcq_test_app/models/api_key.dart';

/// Responsive Admin screen for managing AI provider keys across Mobile, Tablet, and Desktop.
class AdminGeminiKeysScreen extends StatefulWidget {
  const AdminGeminiKeysScreen({
    super.key,
    this.loadKeysOverride,
    this.addKeyOverride,
    this.updateKeyOverride,
    this.toggleStatusOverride,
    this.deleteKeyOverride,
    this.verifyKeyOverride,
  });

  @visibleForTesting
  final Future<List<ApiKey>> Function()? loadKeysOverride;

  @visibleForTesting
  final Future<void> Function(String name, String key, {bool isActive})?
  addKeyOverride;

  @visibleForTesting
  final Future<void> Function({
    required String id,
    required String name,
    required String key,
    required bool isActive,
  })?
  updateKeyOverride;

  @visibleForTesting
  final Future<void> Function(String id, bool isActive)? toggleStatusOverride;

  @visibleForTesting
  final Future<void> Function(String id)? deleteKeyOverride;

  @visibleForTesting
  final Future<bool> Function(String apiKey)? verifyKeyOverride;

  @override
  State<AdminGeminiKeysScreen> createState() => _AdminGeminiKeysScreenState();
}

class _AdminGeminiKeysScreenState extends State<AdminGeminiKeysScreen> {
  static const double _mobileMaxWidth = 600.0;
  static const double _desktopMinWidth = 1024.0;
  static const double _maxContentWidth = 1360.0;

  final _supabase = SupabaseService();
  final _aiService = AiGeneratorService();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  List<ApiKey> _allKeys = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _filter = 'all'; // 'all', 'active', 'inactive'

  // Set of key IDs whose raw string is temporarily revealed in the UI.
  final Set<String> _revealedKeys = {};

  // Map of key ID -> connection verification state ('testing', 'valid', 'invalid').
  final Map<String, String> _testStatus = {};

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadKeys() async {
    setState(() => _isLoading = true);
    try {
      final loader =
          widget.loadKeysOverride ?? _supabase.getAllApiKeysForAdmin;
      final keys = await loader();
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
      final providerMeta = detectAiProvider(k);
      return k.name.toLowerCase().contains(query) ||
          k.key.toLowerCase().contains(query) ||
          providerMeta.searchKeywords.contains(query);
    }).toList();
  }

  Future<bool> _verifyRawKey(String apiKey) {
    final verifier = widget.verifyKeyOverride ?? _aiService.verifyApiKey;
    return verifier(apiKey);
  }

  Future<void> _testKey(ApiKey apiKey) async {
    setState(() => _testStatus[apiKey.id] = 'testing');
    try {
      final isValid = await _verifyRawKey(apiKey.key);
      if (!mounted) return;
      setState(() {
        _testStatus[apiKey.id] = isValid ? 'valid' : 'invalid';
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isValid
                  ? '"${apiKey.name}" is valid and reachable.'
                  : '"${apiKey.name}" failed verification. Check credentials or network.',
            ),
            backgroundColor: isValid
                ? AiKeysPalette.activeGreen
                : AiKeysPalette.deleteRed,
            duration: const Duration(seconds: 3),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() => _testStatus[apiKey.id] = 'invalid');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '"${apiKey.name}" verification failed due to a network or API error.',
            ),
            backgroundColor: AiKeysPalette.deleteRed,
            duration: const Duration(seconds: 3),
          ),
        );
    }
  }

  Future<void> _toggleKeyStatus(ApiKey key, bool newStatus) async {
    try {
      final toggler =
          widget.toggleStatusOverride ?? _supabase.toggleApiKeyStatus;
      await toggler(key.id, newStatus);
      await _loadKeys();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${key.name} marked as ${newStatus ? 'Active' : 'Inactive'}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AiKeysPalette.deleteRed,
          ),
        );
    }
  }

  Future<void> _deleteKey(ApiKey key) async {
    final confirmed = await AiKeyDeleteDialog.show(
      context,
      keyName: key.name,
    );
    if (!confirmed || !mounted) return;

    try {
      final deleter = widget.deleteKeyOverride ?? _supabase.deleteApiKey;
      await deleter(key.id);
      await _loadKeys();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Deleted "${key.name}"')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to delete key: $e'),
            backgroundColor: AiKeysPalette.deleteRed,
          ),
        );
    }
  }

  Future<void> _openAddOrEditDialog({ApiKey? existingKey}) async {
    final isEdit = existingKey != null;
    String? savedLabel;

    final saved = await AiKeyFormDialog.show(
      context: context,
      existingKey: existingKey,
      suggestedDefaultName: 'AI Key ${_allKeys.length + 1}',
      onVerifyKey: _verifyRawKey,
      onSaveKey: ({
        required String name,
        required String key,
        required bool isActive,
      }) async {
        savedLabel = name;
        if (isEdit) {
          final updater = widget.updateKeyOverride ?? _supabase.updateApiKey;
          await updater(
            id: existingKey.id,
            name: name,
            key: key,
            isActive: isActive,
          );
        } else {
          final adder = widget.addKeyOverride ?? _supabase.addApiKey;
          await adder(name, key, isActive: isActive);
        }
      },
    );

    if (!saved || !mounted) return;
    await _loadKeys();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isEdit
                ? 'Key "${savedLabel ?? existingKey.name}" updated successfully'
                : 'Key "${savedLabel ?? 'AI Key'}" added successfully',
          ),
          backgroundColor: AiKeysPalette.activeGreen,
        ),
      );
  }

  void _copyKeyToClipboard(ApiKey key) {
    Clipboard.setData(ClipboardData(text: key.key));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied "${key.name}" to clipboard'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _toggleRevealKey(String id) {
    setState(() {
      if (_revealedKeys.contains(id)) {
        _revealedKeys.remove(id);
      } else {
        _revealedKeys.add(id);
      }
    });
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _filter = 'all';
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = _allKeys.length;
    final activeCount = _allKeys.where((k) => k.isActive).length;
    final inactiveCount = totalCount - activeCount;
    final totalTokens = _allKeys.fold<int>(
      0,
      (sum, item) => sum + item.tokensUsed,
    );
    final filtered = _filteredKeys;

    return AdminArcticThemeScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isMobile = width < _mobileMaxWidth;
          final isDesktop = width >= _desktopMinWidth;
          final hPad = isMobile ? 16.0 : (isDesktop ? 28.0 : 20.0);

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
              backgroundColor: AiKeysPalette.pageBackground,
              bottomNavigationBar: isMobile
                  ? _MobileBottomAddBar(
                      onPressed: () => _openAddOrEditDialog(),
                    )
                  : null,
              body: AdminArcticBackground(
                constrainContent: false,
                showHeaderWaves: !isMobile,
                child: Column(
                  children: [
                    AiKeysHeader(
                      isMobile: isMobile,
                      isDesktop: isDesktop,
                      isLoading: _isLoading,
                      maxContentWidth: _maxContentWidth,
                      horizontalPadding: hPad,
                      onBack: () => Navigator.maybePop(context),
                      onRefresh: _loadKeys,
                      onAddKey: () => _openAddOrEditDialog(),
                    ),
                    Expanded(
                      child: AnimatedPage(
                        child: RefreshIndicator(
                          onRefresh: _loadKeys,
                          color: AiKeysPalette.primaryBlue,
                          child: Scrollbar(
                            controller: _scrollController,
                            child: SingleChildScrollView(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: EdgeInsets.fromLTRB(
                                hPad,
                                isMobile ? 14 : 18,
                                hPad,
                                isMobile ? 24 : 36,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: _maxContentWidth,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      AiKeysStatsRow(
                                        totalKeys: totalCount,
                                        activeKeys: activeCount,
                                        totalTokens: totalTokens,
                                        isMobile: width < 680,
                                      ),
                                      SizedBox(height: isMobile ? 12 : 16),
                                      _buildSearchAndFilters(
                                        viewportWidth: width,
                                        isMobile: isMobile,
                                        totalCount: totalCount,
                                        activeCount: activeCount,
                                        inactiveCount: inactiveCount,
                                      ),
                                      SizedBox(height: isMobile ? 12 : 16),
                                      if (_isLoading)
                                        AiKeysLoadingSkeleton(
                                          isDesktop: isDesktop,
                                        )
                                      else if (_errorMessage != null)
                                        AiKeysErrorState(
                                          message: _errorMessage!,
                                          onRetry: _loadKeys,
                                        )
                                      else if (filtered.isEmpty)
                                        AiKeysEmptyState(
                                          hasAnyKeys: _allKeys.isNotEmpty,
                                          onAddKey: () =>
                                              _openAddOrEditDialog(),
                                          onResetFilters: _resetFilters,
                                        )
                                      else if (isDesktop)
                                        AiKeyDesktopTable(
                                          keys: filtered,
                                          revealedKeyIds: _revealedKeys,
                                          testStatusById: _testStatus,
                                          onToggleReveal: _toggleRevealKey,
                                          onCopyKey: _copyKeyToClipboard,
                                          onToggleStatus: _toggleKeyStatus,
                                          onTestKey: _testKey,
                                          onEditKey: (key) =>
                                              _openAddOrEditDialog(
                                                existingKey: key,
                                              ),
                                          onDeleteKey: _deleteKey,
                                        )
                                      else if (!isMobile && width >= 720)
                                        _buildTabletTwoColumnGrid(
                                          viewportWidth: width,
                                          hPad: hPad,
                                          keys: filtered,
                                        )
                                      else
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            for (
                                              int i = 0;
                                              i < filtered.length;
                                              i++
                                            ) ...[
                                              if (i > 0)
                                                const SizedBox(height: 11),
                                              _buildCardItem(filtered[i]),
                                            ],
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchAndFilters({
    required double viewportWidth,
    required bool isMobile,
    required int totalCount,
    required int activeCount,
    required int inactiveCount,
  }) {
    final searchBar = AiKeySearchBar(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      onClear: () => setState(() => _searchController.clear()),
      isMobile: isMobile,
    );

    final statusFilters = AiKeyStatusFilter(
      selectedFilter: _filter,
      totalCount: totalCount,
      activeCount: activeCount,
      inactiveCount: inactiveCount,
      isMobile: isMobile,
      onChanged: (val) => setState(() => _filter = val),
    );

    final inlineRow = !isMobile && viewportWidth >= 740;
    if (inlineRow) {
      return Row(
        children: [
          Expanded(child: searchBar),
          const SizedBox(width: 14),
          statusFilters,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        searchBar,
        const SizedBox(height: 10),
        Align(
          alignment: isMobile ? Alignment.center : Alignment.centerLeft,
          child: statusFilters,
        ),
      ],
    );
  }

  Widget _buildTabletTwoColumnGrid({
    required double viewportWidth,
    required double hPad,
    required List<ApiKey> keys,
  }) {
    const spacing = 14.0;
    final contentWidth = math.min(_maxContentWidth, viewportWidth - hPad * 2);
    final tileWidth = (contentWidth - spacing) / 2;

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: [
        for (final k in keys)
          SizedBox(
            width: tileWidth,
            child: _buildCardItem(k),
          ),
      ],
    );
  }

  Widget _buildCardItem(ApiKey k) {
    return AiKeyMobileCard(
      key: ValueKey('ai-card-${k.id}'),
      apiKey: k,
      isRevealed: _revealedKeys.contains(k.id),
      testStatus: _testStatus[k.id],
      onToggleReveal: () => _toggleRevealKey(k.id),
      onCopyKey: () => _copyKeyToClipboard(k),
      onToggleStatus: (val) => _toggleKeyStatus(k, val),
      onTestKey: () => _testKey(k),
      onEditKey: () => _openAddOrEditDialog(existingKey: k),
      onDeleteKey: () => _deleteKey(k),
    );
  }
}

class _MobileBottomAddBar extends StatelessWidget {
  const _MobileBottomAddBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AiKeysPalette.cardBackground,
        border: const Border(top: BorderSide(color: AiKeysPalette.border)),
        boxShadow: [
          BoxShadow(
            color: AiKeysPalette.primaryNavy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  AiKeysPalette.primaryBlue,
                  AiKeysPalette.tealAccent,
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AiKeysPalette.primaryBlue.withValues(alpha: 0.24),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onPressed,
                borderRadius: BorderRadius.circular(12),
                child: const SizedBox(
                  height: 50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(AppIcons.add, color: Colors.white, size: 19),
                      SizedBox(width: 8),
                      Text(
                        'Add AI Key',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
