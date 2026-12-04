import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';

/// Named text tokens for the styles the app already repeats.
///
/// The screens carried 755 inline `TextStyle(...)` literals across 390
/// distinct signatures, while the carefully built `textTheme` in
/// [AppTheme] was read 5 times. This class does not restyle anything: each
/// token holds exactly the values already in use at those call sites, so
/// swapping a literal for a token is pixel-identical.
///
/// What it buys is a single place to change them. Note how many near-identical
/// sizes the small-secondary family needs (11, 11.5, 12, 12.5, 13) — that
/// spread is the inconsistency itself, and collapsing it is now a handful of
/// one-line edits here instead of a hunt through 40 files.
///
/// New code should prefer `Theme.of(context).textTheme`; these tokens exist to
/// get the existing literals under control first.
class AppTextStyles {
  AppTextStyles._();

  // ── Supporting / secondary copy ──────────────────────────────────────────
  // Labels, captions, metadata lines under a title.

  /// 12 / secondary. The most common style in the app (36 call sites).
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    color: AppColors.textSecondary,
  );

  /// 11 / secondary.
  static const TextStyle captionTight = TextStyle(
    fontSize: 11,
    color: AppColors.textSecondary,
  );

  /// 11.5 / secondary.
  static const TextStyle captionMid = TextStyle(
    fontSize: 11.5,
    color: AppColors.textSecondary,
  );

  /// 11.5 / semibold / secondary.
  static const TextStyle captionStrong = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  /// 12.5 / secondary.
  static const TextStyle supportingMid = TextStyle(
    fontSize: 12.5,
    color: AppColors.textSecondary,
  );

  /// 13 / secondary (28 call sites).
  static const TextStyle supporting = TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  /// 13 / semibold / secondary.
  static const TextStyle supportingStrong = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  // ── Titles ───────────────────────────────────────────────────────────────

  /// 15 / extrabold / primary. Row and list-item headings.
  static const TextStyle itemTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  /// 16 / extrabold / primary. Card headings.
  static const TextStyle cardTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  /// 16 / bold / primary.
  static const TextStyle cardTitleBold = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  /// 17 / extrabold / primary. Section headings within a screen.
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  /// 18 / bold / primary. Screen and dialog headings.
  static const TextStyle screenTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
}
