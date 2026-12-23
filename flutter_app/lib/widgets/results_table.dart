// Table card with column headers (results, standings).
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class TableColumn {
  const TableColumn(this.label, {this.flex = 1, this.align = TextAlign.left});
  final String label;
  final int flex;
  final TextAlign align;
}

class TableRowData {
  const TableRowData(this.cells, {this.onTap, this.highlight = false, this.semanticsLabel});
  final List<Widget> cells;
  final VoidCallback? onTap;
  final bool highlight; // favourite driver/team
  final String? semanticsLabel;
}

class ResultsTable extends StatelessWidget {
  const ResultsTable({super.key, required this.columns, required this.rows});
  final List<TableColumn> columns;
  final List<TableRowData> rows;

  Alignment _align(TextAlign a) => switch (a) {
        TextAlign.right => Alignment.centerRight,
        TextAlign.center => Alignment.center,
        _ => Alignment.centerLeft,
      };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: Radii.largeRadius,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.md),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
            child: Row(children: [
              for (final c in columns)
                Expanded(
                  flex: c.flex,
                  child: Text(c.label,
                      textAlign: c.align,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 0.5)),
                ),
            ]),
          ),
          for (final r in rows) ...[
            const Divider(indent: Space.md, endIndent: Space.md),
            Semantics(
              label: r.semanticsLabel,
              button: r.onTap != null,
              child: InkWell(
                onTap: r.onTap,
                child: Container(
                  color: r.highlight ? AppColors.surfaceRaised.withValues(alpha: 0.6) : null,
                  padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 9),
                  child: Row(children: [
                    for (var i = 0; i < columns.length; i++)
                      Expanded(
                        flex: columns[i].flex,
                        child: Align(alignment: _align(columns[i].align), child: r.cells[i]),
                      ),
                  ]),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Default text style for table cells.
class CellText extends StatelessWidget {
  const CellText(this.text, {super.key, this.bold = false, this.muted = false});
  final String text;
  final bool bold;
  final bool muted;
  @override
  Widget build(BuildContext context) => Text(text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: muted ? AppColors.textSecondary : AppColors.textPrimary,
        fontSize: 13,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ));
}
