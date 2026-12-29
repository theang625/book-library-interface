import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Mobile-friendly Markdown renderer for AI chat responses.
/// Supports headings, bold/italic/code inline styling, bullet & numbered lists,
/// scrollable tables, blockquotes/callouts, and readable paragraph spacing.
class AiMarkdownText extends StatelessWidget {
  const AiMarkdownText({
    super.key,
    required this.text,
    required this.baseColor,
    required this.isDark,
  });

  final String text;
  final Color baseColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(text);
    if (blocks.isEmpty) {
      return SelectableText(
        text,
        style: TextStyle(color: baseColor, fontSize: 14, height: 1.45),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildBlock(blocks[i]),
        ],
      ],
    );
  }

  Widget _buildBlock(_MdBlock block) {
    switch (block.type) {
      case _MdBlockType.heading:
        final fontSize = block.level == 1
            ? 17.0
            : (block.level == 2 ? 15.5 : 14.5);
        return Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text.rich(
            _parseInline(
              block.lines.join(' '),
              baseStyle: TextStyle(
                color: isDark
                    ? const Color(0xFFE9D5FF)
                    : AppColors.aiAccent,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        );

      case _MdBlockType.blockquote:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.aiAccentSoft.withValues(
              alpha: isDark ? 0.2 : 0.65,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border(
              left: BorderSide(
                color: isDark ? const Color(0xFFC084FC) : AppColors.aiAccent,
                width: 3,
              ),
            ),
          ),
          child: Text.rich(
            _parseInline(
              block.lines.join(' '),
              baseStyle: TextStyle(
                color: baseColor,
                fontSize: 13.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );

      case _MdBlockType.bulletList:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in block.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: 8, left: 2),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFFC084FC)
                              : AppColors.aiAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text.rich(
                        _parseInline(
                          item,
                          baseStyle: TextStyle(
                            color: baseColor,
                            fontSize: 13.8,
                            height: 1.42,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

      case _MdBlockType.numberedList:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in block.numberedItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 1, right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.aiAccentSoft.withValues(
                          alpha: isDark ? 0.28 : 0.9,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        entry.number,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? const Color(0xFFE9D5FF)
                              : AppColors.aiAccent,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            _parseInline(
                              entry.text,
                              baseStyle: TextStyle(
                                color: baseColor,
                                fontSize: 13.8,
                                height: 1.42,
                              ),
                            ),
                          ),
                          for (final sub in entry.subBullets)
                            Padding(
                              padding: const EdgeInsets.only(top: 2, left: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text.rich(
                                      _parseInline(
                                        sub,
                                        baseStyle: TextStyle(
                                          color: isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.textSecondary,
                                          fontSize: 12.8,
                                          height: 1.38,
                                        ),
                                      ),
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
          ],
        );

      case _MdBlockType.table:
        return _buildTable(block.tableRows);

      case _MdBlockType.paragraph:
        return SelectableText.rich(
          _parseInline(
            block.lines.join('\n'),
            baseStyle: TextStyle(
              color: baseColor,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        );
    }
  }

  Widget _buildTable(List<List<String>> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final header = rows.first;
    final bodyRows = rows.length > 1 ? rows.sublist(1) : const <List<String>>[];
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 34,
          dataRowMinHeight: 32,
          dataRowMaxHeight: 54,
          horizontalMargin: 10,
          columnSpacing: 14,
          headingRowColor: WidgetStatePropertyAll(
            AppColors.aiAccentSoft.withValues(alpha: isDark ? 0.25 : 0.7),
          ),
          columns: [
            for (final cell in header)
              DataColumn(
                label: Text(
                  _stripInlineMarkers(cell),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
          ],
          rows: [
            for (var r = 0; r < bodyRows.length; r++)
              DataRow(
                color: WidgetStatePropertyAll(
                  r.isOdd
                      ? (isDark
                          ? Colors.white.withValues(alpha: 0.03)
                          : AppColors.surfaceMuted.withValues(alpha: 0.5))
                      : Colors.transparent,
                ),
                cells: [
                  for (var c = 0; c < header.length; c++)
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: Text.rich(
                          _parseInline(
                            c < bodyRows[r].length ? bodyRows[r][c] : '',
                            baseStyle: TextStyle(
                              fontSize: 12.5,
                              color: baseColor,
                              height: 1.3,
                            ),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  TextSpan _parseInline(String input, {required TextStyle baseStyle}) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'(\*\*[^*]+\*\*|\*[^*\n]+\*|`[^`]+`)');
    var cursor = 0;

    for (final match in pattern.allMatches(input)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: input.substring(cursor, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: (baseStyle.fontSize ?? 14) - 1.2,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFFD8B4FE) : AppColors.aiAccent,
            ),
          ),
        );
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor)));
    }

    return TextSpan(style: baseStyle, children: spans);
  }

  String _stripInlineMarkers(String input) =>
      input.replaceAll('**', '').replaceAll('`', '').replaceAll('*', '').trim();

  List<_MdBlock> _parseBlocks(String raw) {
    final lines = raw.replaceAll('\r\n', '\n').split('\n');
    final blocks = <_MdBlock>[];
    var i = 0;

    while (i < lines.length) {
      final line = lines[i].trimRight();
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        i++;
        continue;
      }

      // Heading
      final headingMatch = RegExp(r'^(#{1,3})\s+(.+)$').firstMatch(trimmed);
      if (headingMatch != null) {
        blocks.add(
          _MdBlock.heading(
            level: headingMatch.group(1)!.length,
            text: headingMatch.group(2)!,
          ),
        );
        i++;
        continue;
      }

      // Table
      if (trimmed.startsWith('|') &&
          trimmed.endsWith('|') &&
          i + 1 < lines.length &&
          RegExp(r'^\|[\s:|-]+\|$').hasMatch(lines[i + 1].trim())) {
        final rows = <List<String>>[];
        rows.add(_splitTableRow(trimmed));
        i += 2; // skip separator row
        while (i < lines.length) {
          final rowTrim = lines[i].trim();
          if (!rowTrim.startsWith('|') || !rowTrim.endsWith('|')) break;
          rows.add(_splitTableRow(rowTrim));
          i++;
        }
        blocks.add(_MdBlock.table(rows));
        continue;
      }

      // Blockquote
      if (trimmed.startsWith('>')) {
        final quoteLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          quoteLines.add(lines[i].trim().replaceFirst(RegExp(r'^>\s*'), ''));
          i++;
        }
        blocks.add(_MdBlock.blockquote(quoteLines));
        continue;
      }

      // Numbered list (supports indented sub-bullets!)
      final numMatch = RegExp(r'^(\d+)\.\s+(.+)$').firstMatch(trimmed);
      if (numMatch != null) {
        final items = <_NumberedItem>[];
        while (i < lines.length) {
          final currentTrim = lines[i].trim();
          final m = RegExp(r'^(\d+)\.\s+(.+)$').firstMatch(currentTrim);
          if (m == null) break;
          final subBullets = <String>[];
          i++;
          while (i < lines.length) {
            final nextLine = lines[i];
            final nextTrim = nextLine.trim();
            if (nextTrim.isEmpty) break;
            if (RegExp(r'^\s+[-*•]\s+(.+)$').hasMatch(nextLine)) {
              subBullets.add(
                nextTrim.replaceFirst(RegExp(r'^[-*•]\s+'), ''),
              );
              i++;
            } else {
              break;
            }
          }
          items.add(
            _NumberedItem(
              number: m.group(1)!,
              text: m.group(2)!,
              subBullets: subBullets,
            ),
          );
          while (i < lines.length && lines[i].trim().isEmpty) {
            // Peek to keep consecutive numbered items grouped together
            if (i + 1 < lines.length &&
                RegExp(r'^\d+\.\s+').hasMatch(lines[i + 1].trim())) {
              i++;
              break;
            } else {
              break;
            }
          }
        }
        blocks.add(_MdBlock.numbered(items));
        continue;
      }

      // Bullet list
      if (RegExp(r'^[-*•]\s+(.+)$').hasMatch(trimmed)) {
        final bullets = <String>[];
        while (i < lines.length) {
          final bTrim = lines[i].trim();
          if (!RegExp(r'^[-*•]\s+(.+)$').hasMatch(bTrim)) break;
          bullets.add(bTrim.replaceFirst(RegExp(r'^[-*•]\s+'), ''));
          i++;
        }
        blocks.add(_MdBlock.bullet(bullets));
        continue;
      }

      // Paragraph
      final paraLines = <String>[];
      while (i < lines.length) {
        final pTrim = lines[i].trim();
        if (pTrim.isEmpty ||
            RegExp(r'^(#{1,3}\s+|>\s*|[-*•]\s+|\d+\.\s+)').hasMatch(pTrim) ||
            (pTrim.startsWith('|') && pTrim.endsWith('|'))) {
          break;
        }
        paraLines.add(pTrim);
        i++;
      }
      blocks.add(_MdBlock.paragraph(paraLines));
    }

    return blocks;
  }

  List<String> _splitTableRow(String row) {
    final inner = row.substring(1, row.length - 1);
    return inner.split('|').map((c) => c.trim()).toList();
  }
}

enum _MdBlockType {
  heading,
  blockquote,
  bulletList,
  numberedList,
  table,
  paragraph,
}

class _NumberedItem {
  const _NumberedItem({
    required this.number,
    required this.text,
    this.subBullets = const [],
  });

  final String number;
  final String text;
  final List<String> subBullets;
}

class _MdBlock {
  const _MdBlock({
    required this.type,
    this.level = 3,
    this.lines = const [],
    this.numberedItems = const [],
    this.tableRows = const [],
  });

  final _MdBlockType type;
  final int level;
  final List<String> lines;
  final List<_NumberedItem> numberedItems;
  final List<List<String>> tableRows;

  factory _MdBlock.heading({required int level, required String text}) =>
      _MdBlock(type: _MdBlockType.heading, level: level, lines: [text]);

  factory _MdBlock.blockquote(List<String> lines) =>
      _MdBlock(type: _MdBlockType.blockquote, lines: lines);

  factory _MdBlock.bullet(List<String> lines) =>
      _MdBlock(type: _MdBlockType.bulletList, lines: lines);

  factory _MdBlock.numbered(List<_NumberedItem> items) =>
      _MdBlock(type: _MdBlockType.numberedList, numberedItems: items);

  factory _MdBlock.table(List<List<String>> rows) =>
      _MdBlock(type: _MdBlockType.table, tableRows: rows);

  factory _MdBlock.paragraph(List<String> lines) =>
      _MdBlock(type: _MdBlockType.paragraph, lines: lines);
}
