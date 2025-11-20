import 'package:flutter/material.dart';

/// Reusable data table wrapper with consistent styling
class AppDataTable extends StatelessWidget {
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final bool showCheckboxColumn;
  final double? headingRowHeight;
  final double? dataRowHeight;

  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.showCheckboxColumn = false,
    this.headingRowHeight,
    this.dataRowHeight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).dividerColor,
          width: 1,
        ),
      ),
      child: SingleChildScrollView(
        // Enable vertical scrolling when there are many rows
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          // Preserve existing horizontal scrolling for many columns
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: columns,
            rows: rows,
            showCheckboxColumn: showCheckboxColumn,
            headingRowHeight: headingRowHeight ?? 48,
            dataRowMinHeight: dataRowHeight ?? 48,
            dataRowMaxHeight: dataRowHeight ?? 48,
            horizontalMargin: 16,
            columnSpacing: 24,
          ),
        ),
      ),
    );
  }
}

