import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/utils/scientific_formatter.dart';

/// Renders chemistry/math formatted text with proper sub/superscripts and
/// visual LaTeX math reconstruction (vertical fractions, tall brackets,
/// roots, blanks, Greek/math symbols, and Gujarati text).
class FormulaText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const FormulaText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final rawBase = style ?? DefaultTextStyle.of(context).style;
    final existingFallback = rawBase.fontFamilyFallback ?? const <String>[];
    final fallback = existingFallback.contains('NotoSansGujarati')
        ? existingFallback
        : <String>[...existingFallback, 'NotoSansGujarati'];
    final base = rawBase.copyWith(fontFamilyFallback: fallback);

    // Split into plain text and $...$ / $$...$$ math blocks
    final spans = _buildTopLevelSpans(text, base);
    return RichText(text: TextSpan(children: spans, style: base));
  }

  List<InlineSpan> _buildTopLevelSpans(String input, TextStyle base) {
    final spans = <InlineSpan>[];
    final mathRegex = RegExp(r'\$\$([^$]+)\$\$|\$([^$]+)\$');
    int cursor = 0;

    for (final match in mathRegex.allMatches(input)) {
      if (match.start > cursor) {
        final plain = input.substring(cursor, match.start);
        spans.addAll(_parsePlainText(ScientificFormatter.format(plain), base));
      }

      final latex = (match.group(1) ?? match.group(2) ?? '').trim();
      if (latex.isNotEmpty) {
        spans.addAll(_renderLatexInline(latex, base));
      }

      cursor = match.end;
    }

    if (cursor < input.length) {
      final tail = input.substring(cursor);
      // If a raw LaTeX command appears outside $...$, still render it visually
      if (tail.contains(r'\frac') ||
          tail.contains(r'\dfrac') ||
          tail.contains(r'\left') ||
          tail.contains(r'\underline') ||
          tail.contains(r'\sqrt')) {
        spans.addAll(_renderLatexInline(tail, base));
      } else {
        spans.addAll(_parsePlainText(ScientificFormatter.format(tail), base));
      }
    }

    return spans;
  }

  /// Parses plain (non-LaTeX) text with ^ / _ sub/superscripts.
  List<InlineSpan> _parsePlainText(String input, TextStyle base) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'(\^{[^}]+}|_{[^}]+}|\^[^\s^_]|_[^\s^_])');
    int cursor = 0;

    for (final match in regex.allMatches(input)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: input.substring(cursor, match.start), style: base),
        );
      }

      final token = match.group(0)!;
      final isSup = token.startsWith('^');
      String inner = token.substring(1);
      if (inner.startsWith('{') && inner.endsWith('}')) {
        inner = inner.substring(1, inner.length - 1);
      }

      spans.add(_subSupSpan(inner, isSup, base));
      cursor = match.end;
    }

    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor), style: base));
    }

    return spans;
  }

  WidgetSpan _subSupSpan(String inner, bool isSup, TextStyle base) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Transform.translate(
        offset: Offset(0, isSup ? -4 : 3),
        child: Text(
          inner,
          style: base.copyWith(fontSize: (base.fontSize ?? 14) * 0.68),
        ),
      ),
    );
  }

  /// Renders a LaTeX math expression into InlineSpans with true stacked
  /// fractions, tall brackets, roots, blanks, and sub/superscripts.
  List<InlineSpan> _renderLatexInline(String latex, TextStyle base) {
    final spans = <InlineSpan>[];
    int i = 0;

    while (i < latex.length) {
      final ch = latex[i];

      // Handle LaTeX commands starting with \
      if (ch == r'\') {
        // \frac{num}{den} or \dfrac{num}{den}
        if (latex.startsWith(r'\frac', i) || latex.startsWith(r'\dfrac', i)) {
          final cmdLen = latex.startsWith(r'\dfrac', i) ? 6 : 5;
          final numGroup = _readBraceGroup(latex, i + cmdLen);
          if (numGroup != null) {
            final denGroup = _readBraceGroup(latex, numGroup.nextIndex);
            if (denGroup != null) {
              spans.add(
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _buildFractionWidget(
                    numGroup.content,
                    denGroup.content,
                    base,
                  ),
                ),
              );
              i = denGroup.nextIndex;
              continue;
            }
          }
        }

        // \sqrt{expr}
        if (latex.startsWith(r'\sqrt', i)) {
          final grp = _readBraceGroup(latex, i + 5);
          if (grp != null) {
            spans.add(TextSpan(text: '√(', style: base));
            spans.addAll(_renderLatexInline(grp.content, base));
            spans.add(TextSpan(text: ')', style: base));
            i = grp.nextIndex;
            continue;
          }
        }

        // \underline{...}
        if (latex.startsWith(r'\underline', i)) {
          final grp = _readBraceGroup(latex, i + 10);
          if (grp != null) {
            final trimmed = grp.content
                .replaceAll(r'\quad', '')
                .replaceAll(r'\qquad', '')
                .replaceAll('_', '')
                .trim();
            if (trimmed.isEmpty) {
              spans.add(TextSpan(text: '______', style: base));
            } else {
              spans.addAll(
                _renderLatexInline(
                  trimmed,
                  base.copyWith(decoration: TextDecoration.underline),
                ),
              );
            }
            i = grp.nextIndex;
            continue;
          }
        }

        // \text{...}, \mathrm{...}, \mathbf{...}, \textbf{...}, \textit{...}
        final textCmdMatch = RegExp(
          r'^\\(text|mathrm|mathbf|textbf|textit|mathit)\s*',
        ).firstMatch(latex.substring(i));
        if (textCmdMatch != null) {
          final grp = _readBraceGroup(latex, i + textCmdMatch.end);
          if (grp != null) {
            spans.add(TextSpan(text: grp.content, style: base));
            i = grp.nextIndex;
            continue;
          }
        }

        // \left( ... \right) or \left[ ... \right] etc.
        if (latex.startsWith(r'\left', i)) {
          final delimStart = i + 5;
          if (delimStart < latex.length) {
            final openDelim = latex[delimStart];
            final closeIdx = _findMatchingRight(latex, delimStart + 1);
            if (closeIdx != null) {
              final innerLatex = latex.substring(delimStart + 1, closeIdx);
              final rightEnd = closeIdx + 6; // after \right
              final closeDelim = rightEnd < latex.length ? latex[rightEnd] : '';
              final nextIdx = rightEnd < latex.length ? rightEnd + 1 : rightEnd;

              final openStr = openDelim == '.' ? '' : openDelim;
              final closeStr = closeDelim == '.' ? '' : closeDelim;

              if (innerLatex.contains(r'\frac') ||
                  innerLatex.contains(r'\dfrac')) {
                spans.add(
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: _buildBracketedWidget(
                      openStr,
                      closeStr,
                      innerLatex,
                      base,
                    ),
                  ),
                );
              } else {
                if (openStr.isNotEmpty) {
                  spans.add(TextSpan(text: openStr, style: base));
                }
                spans.addAll(_renderLatexInline(innerLatex, base));
                if (closeStr.isNotEmpty) {
                  spans.add(TextSpan(text: closeStr, style: base));
                }
              }
              i = nextIdx;
              continue;
            }
          }
        }

        // Named symbol commands
        final cmdMatch = RegExp(r'^\\[a-zA-Z]+').firstMatch(latex.substring(i));
        if (cmdMatch != null) {
          final cmd = cmdMatch.group(0)!;
          final sym = _latexSymbols[cmd];
          if (sym != null) {
            spans.add(TextSpan(text: sym, style: base));
          }
          i += cmd.length;
          continue;
        }

        // Escaped punctuation like \, \; \! \% \{ \}
        if (i + 1 < latex.length) {
          final nextCh = latex[i + 1];
          if (nextCh == ',' || nextCh == ';' || nextCh == '!' || nextCh == ' ') {
            spans.add(TextSpan(text: ' ', style: base));
          } else {
            spans.add(TextSpan(text: nextCh, style: base));
          }
          i += 2;
          continue;
        }
      }

      // Superscripts ^ and subscripts _
      if (ch == '^' || ch == '_') {
        final isSup = ch == '^';
        final grp = _readBraceGroup(latex, i + 1);
        if (grp != null) {
          final cleanInner = grp.content
              .replaceAll(r'\circ', '°')
              .replaceAll(r'\degree', '°');
          spans.add(_subSupSpan(cleanInner, isSup, base));
          i = grp.nextIndex;
          continue;
        } else if (i + 1 < latex.length) {
          spans.add(_subSupSpan(latex[i + 1], isSup, base));
          i += 2;
          continue;
        }
      }

      // Braces used for grouping without command
      if (ch == '{' || ch == '}') {
        i++;
        continue;
      }

      // Collect run of plain characters
      final start = i;
      while (i < latex.length &&
          latex[i] != r'\' &&
          latex[i] != '^' &&
          latex[i] != '_' &&
          latex[i] != '{' &&
          latex[i] != '}') {
        i++;
      }
      spans.add(TextSpan(text: latex.substring(start, i), style: base));
    }

    return spans;
  }

  Widget _buildFractionWidget(String numLatex, String denLatex, TextStyle base) {
    final fracStyle = base.copyWith(
      fontSize: (base.fontSize ?? 14) * 0.84,
      height: 1.15,
    );
    final lineColor = base.color ?? Colors.black87;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  children: _renderLatexInline(numLatex, fracStyle),
                  style: fracStyle,
                ),
              ),
            ),
            Container(height: 1.2, color: lineColor),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  children: _renderLatexInline(denLatex, fracStyle),
                  style: fracStyle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBracketedWidget(
    String open,
    String close,
    String innerLatex,
    TextStyle base,
  ) {
    final bracketStyle = base.copyWith(
      fontSize: (base.fontSize ?? 14) * 1.45,
      fontWeight: FontWeight.w300,
      height: 1.0,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (open.isNotEmpty) Text(open, style: bracketStyle),
        RichText(
          text: TextSpan(
            children: _renderLatexInline(innerLatex, base),
            style: base,
          ),
        ),
        if (close.isNotEmpty) Text(close, style: bracketStyle),
      ],
    );
  }

  ({String content, int nextIndex})? _readBraceGroup(String s, int index) {
    int i = index;
    while (i < s.length && s[i] == ' ') {
      i++;
    }
    if (i >= s.length || s[i] != '{') return null;
    int depth = 0;
    final start = i + 1;
    for (int k = i; k < s.length; k++) {
      if (s[k] == '{' && (k == 0 || s[k - 1] != r'\')) {
        depth++;
      } else if (s[k] == '}' && (k == 0 || s[k - 1] != r'\')) {
        depth--;
        if (depth == 0) {
          return (content: s.substring(start, k), nextIndex: k + 1);
        }
      }
    }
    return null;
  }

  int? _findMatchingRight(String s, int start) {
    int depth = 1;
    int i = start;
    while (i < s.length) {
      if (s.startsWith(r'\left', i)) {
        depth++;
        i += 5;
        continue;
      }
      if (s.startsWith(r'\right', i)) {
        depth--;
        if (depth == 0) return i;
        i += 6;
        continue;
      }
      i++;
    }
    return null;
  }

  static const Map<String, String> _latexSymbols = {
    r'\quad': '  ',
    r'\qquad': '    ',
    r'\rightleftharpoons': '⇌',
    r'\leftrightarrow': '⇌',
    r'\rightarrow': '→',
    r'\leftarrow': '←',
    r'\implies': '⇒',
    r'\to': '→',
    r'\times': '×',
    r'\cdot': '·',
    r'\div': '÷',
    r'\pm': '±',
    r'\mp': '∓',
    r'\leq': '≤',
    r'\le': '≤',
    r'\geq': '≥',
    r'\ge': '≥',
    r'\neq': '≠',
    r'\ne': '≠',
    r'\approx': '≈',
    r'\equiv': '≡',
    r'\propto': '∝',
    r'\infty': '∞',
    r'\degree': '°',
    r'\circ': '°',
    r'\Delta': 'Δ',
    r'\alpha': 'α',
    r'\beta': 'β',
    r'\gamma': 'γ',
    r'\delta': 'δ',
    r'\theta': 'θ',
    r'\lambda': 'λ',
    r'\mu': 'μ',
    r'\pi': 'π',
    r'\sigma': 'σ',
    r'\omega': 'ω',
    r'\Omega': 'Ω',
    r'\therefore': '∴',
    r'\because': '∵',
    r'\in': '∈',
    r'\subset': '⊂',
    r'\cup': '∪',
    r'\cap': '∩',
  };
}
