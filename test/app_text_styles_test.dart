import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';

/// These tokens replaced 133 inline `TextStyle(...)` literals across the app.
/// The replacement is only safe if each token holds exactly the values the
/// literal did, so each case below pins those values. A change here is a
/// deliberate restyle, and failing tests are the point: they say which call
/// sites are about to shift.
void main() {
  group('AppTextStyles matches the literals it replaced', () {
    void expectStyle(
      TextStyle actual,
      String name, {
      required double? fontSize,
      required FontWeight? fontWeight,
      required Color? color,
    }) {
      expect(actual.fontSize, fontSize, reason: '$name fontSize');
      expect(actual.fontWeight, fontWeight, reason: '$name fontWeight');
      expect(actual.color, color, reason: '$name color');
      expect(
        actual.inherit,
        isTrue,
        reason: '$name must inherit, so the ambient font family still applies',
      );
    }

    test('supporting / caption family', () {
      expectStyle(
        AppTextStyles.caption,
        'caption',
        fontSize: 12,
        fontWeight: null,
        color: AppColors.textSecondary,
      );
      expectStyle(
        AppTextStyles.captionTight,
        'captionTight',
        fontSize: 11,
        fontWeight: null,
        color: AppColors.textSecondary,
      );
      expectStyle(
        AppTextStyles.captionMid,
        'captionMid',
        fontSize: 11.5,
        fontWeight: null,
        color: AppColors.textSecondary,
      );
      expectStyle(
        AppTextStyles.captionStrong,
        'captionStrong',
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      );
      expectStyle(
        AppTextStyles.supportingMid,
        'supportingMid',
        fontSize: 12.5,
        fontWeight: null,
        color: AppColors.textSecondary,
      );
      expectStyle(
        AppTextStyles.supporting,
        'supporting',
        fontSize: 13,
        fontWeight: null,
        color: AppColors.textSecondary,
      );
      expectStyle(
        AppTextStyles.supportingStrong,
        'supportingStrong',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      );
    });

    test('title family', () {
      expectStyle(
        AppTextStyles.itemTitle,
        'itemTitle',
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );
      expectStyle(
        AppTextStyles.cardTitle,
        'cardTitle',
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );
      expectStyle(
        AppTextStyles.cardTitleBold,
        'cardTitleBold',
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      );
      expectStyle(
        AppTextStyles.sectionTitle,
        'sectionTitle',
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );
      expectStyle(
        AppTextStyles.screenTitle,
        'screenTitle',
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      );
    });

    test('tokens are const, so they stay usable in const widget trees', () {
      const probe = Text('x', style: AppTextStyles.caption);
      expect(probe.style, same(AppTextStyles.caption));
    });
  });

  group('AppRadius is a small scale, not a free-for-all', () {
    test('exposes exactly the intended steps in ascending order', () {
      final steps = [AppRadius.sm, AppRadius.md, AppRadius.lg, AppRadius.xl];
      // Rounder than the original 10/14/20/28: the chosen direction is
      // built on soft, chunky corners.
      expect(steps, [12.0, 16.0, 22.0, 28.0]);
      expect(steps, orderedEquals(List<double>.from(steps)..sort()));
      expect(steps.toSet().length, steps.length, reason: 'no duplicate steps');
    });
  });

  group('AppBreakpoints', () {
    test('classifies widths into one layout band each', () {
      expect(AppBreakpoints.compact, lessThan(AppBreakpoints.medium));
      expect(
        AppBreakpoints.contentMax,
        greaterThan(AppBreakpoints.formMax),
        reason: 'forms read narrower than full page content',
      );
    });

    testWidgets('columns grow with viewport width', (tester) async {
      Future<int> columnsAt(double width) async {
        late int result;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(size: Size(width, 800)),
            child: Builder(
              builder: (context) {
                result = AppBreakpoints.columns(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        return result;
      }

      expect(await columnsAt(400), 1);
      expect(await columnsAt(800), 2);
      expect(await columnsAt(1400), 3);
    });
  });
}
