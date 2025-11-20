import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import '../services/database_service.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/app_data_table.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late DateTime _startDate;
  late DateTime _endDate;
  String _selectedReport = 'sales';

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _startDate = DateTime(today.year, today.month, today.day);
    _endDate = DateTime(today.year, today.month, today.day);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel - Report Type & Filters
          Expanded(
            flex: 1,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSectionTitle(
                    title: 'Report Type',
                    trailing: IconButton(
                      icon: const Icon(Icons.download),
                      tooltip: 'Export to CSV',
                      onPressed: _exportToCsv,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...['sales', 'payments', 'installments', 'returns', 'profit_expenses']
                      .map((report) {
                    return RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_getReportTitle(report)),
                      value: report,
                      groupValue: _selectedReport,
                      onChanged: (value) {
                        setState(() {
                          _selectedReport = value!;
                        });
                      },
                    );
                  }),
                  const SizedBox(height: 24),
                  const AppSectionTitle(title: 'Date Range'),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Start Date'),
                    subtitle: Text(DateFormat('yyyy-MM-dd').format(_startDate)),
                    trailing: IconButton(
                      icon: const Icon(Icons.calendar_today, size: 20),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime(2020),
                          lastDate: _endDate,
                        );
                        if (date != null) {
                          setState(() {
                            _startDate = DateTime(date.year, date.month, date.day);
                          });
                        }
                      },
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('End Date'),
                    subtitle: Text(DateFormat('yyyy-MM-dd').format(_endDate)),
                    trailing: IconButton(
                      icon: const Icon(Icons.calendar_today, size: 20),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _endDate,
                          firstDate: _startDate,
                          lastDate: DateTime.now(),
                        );
                        if (date != null) {
                          setState(() {
                            _endDate = DateTime(date.year, date.month, date.day);
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Right Panel - Report Content
          Expanded(
            flex: 2,
            child: AppCard(
              child: _buildReportContent(),
            ),
          ),
        ],
      ),
    );
  }

  String _getReportTitle(String report) {
    switch (report) {
      case 'sales':
        return 'Sales Report';
      case 'payments':
        return 'Payment Method Breakdown';
      case 'installments':
        return 'Installment Aging';
      case 'returns':
        return 'Returns Report';
      case 'profit_expenses':
        return 'Daily Profit & Expenses';
      default:
        return report;
    }
  }

  Widget _buildReportContent() {
    switch (_selectedReport) {
      case 'sales':
        return _buildSalesReport();
      case 'payments':
        return _buildPaymentsReport();
      case 'installments':
        return _buildInstallmentsReport();
      case 'returns':
        return _buildReturnsReport();
      case 'profit_expenses':
        return _buildProfitExpensesReport();
      default:
        return Center(
          child: Text(
            'Select a report',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
          ),
        );
    }
  }

  Widget _buildSalesReport() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    
    final invoices = DatabaseService.invoices.values
        .where((inv) {
          final invDate = DateTime(inv.date.year, inv.date.month, inv.date.day);
          return invDate.compareTo(startOfDay) >= 0 && invDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final totalSales = invoices.fold<double>(
      0,
      (sum, inv) => sum + inv.grandTotal,
    );

    double totalCost = 0;
    for (final invoice in invoices) {
      for (final item in invoice.items) {
        final product = DatabaseService.products.get(item.productId);
        if (product != null) {
          totalCost += product.cost * item.qty;
        }
      }
    }

    final totalProfit = totalSales - totalCost;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionTitle(title: 'Sales Report'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Sales: ${NumberFormat.currency(symbol: 'Rs. ').format(totalSales)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                'Total Profit: ${NumberFormat.currency(symbol: 'Rs. ').format(totalProfit)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: totalProfit >= 0 ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Cost of Goods Sold: ${NumberFormat.currency(symbol: 'Rs. ').format(totalCost)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (totalSales > 0) ...[
                const SizedBox(height: 4),
                Text(
                  'Profit Margin: ${((totalProfit / totalSales) * 100).toStringAsFixed(2)}%',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: AppDataTable(
              columns: const [
                DataColumn(label: Text('Invoice')),
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Customer')),
                DataColumn(label: Text('Total'), numeric: true),
                DataColumn(label: Text('Status')),
              ],
              rows: invoices.map((inv) {
                final customer = inv.customerId != null
                    ? DatabaseService.customers.get(inv.customerId!)
                    : null;
                return DataRow(
                  cells: [
                    DataCell(Text(inv.invoiceNumber)),
                    DataCell(Text(DateFormat('yyyy-MM-dd').format(inv.date))),
                    DataCell(Text(customer?.companyName ?? 'Walk-in')),
                    DataCell(
                      Text(
                        NumberFormat.currency(symbol: 'Rs. ').format(inv.grandTotal),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    DataCell(Text(inv.status)),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentsReport() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    
    final payments = DatabaseService.payments.values
        .where((p) {
          final pDate = DateTime(p.date.year, p.date.month, p.date.day);
          return pDate.compareTo(startOfDay) >= 0 && pDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final methodTotals = <String, double>{};
    for (final payment in payments) {
      methodTotals[payment.method] =
          (methodTotals[payment.method] ?? 0) + payment.amount;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionTitle(title: 'Payment Method Breakdown'),
        const SizedBox(height: 16),
        if (methodTotals.isEmpty)
          Center(
            child: Text(
              'No payments found',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
            ),
          )
        else
          ...methodTotals.entries.map((entry) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key.toUpperCase(),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    NumberFormat.currency(symbol: 'Rs. ').format(entry.value),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildInstallmentsReport() {
    final outstandingInvoices = DatabaseService.invoices.values
        .where((inv) => inv.remainingBalance > 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionTitle(title: 'Installment Aging Report'),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: AppDataTable(
              columns: const [
                DataColumn(label: Text('Invoice')),
                DataColumn(label: Text('Customer')),
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Remaining'), numeric: true),
                DataColumn(label: Text('Days Overdue')),
                DataColumn(label: Text('Next Due')),
              ],
              rows: outstandingInvoices.map((inv) {
                final customer = inv.customerId != null
                    ? DatabaseService.customers.get(inv.customerId!)
                    : null;
                final daysOverdue = inv.nextDueDate != null
                    ? DateTime.now().difference(inv.nextDueDate!).inDays
                    : 0;
                return DataRow(
                  cells: [
                    DataCell(Text(inv.invoiceNumber)),
                    DataCell(Text(customer?.companyName ?? 'Walk-in')),
                    DataCell(Text(DateFormat('yyyy-MM-dd').format(inv.date))),
                    DataCell(
                      Text(
                        NumberFormat.currency(symbol: 'Rs. ').format(inv.remainingBalance),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    DataCell(
                      Text(
                        daysOverdue > 0 ? daysOverdue.toString() : '0',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: daysOverdue > 0 ? Colors.red : null,
                              fontWeight: daysOverdue > 0 ? FontWeight.w600 : null,
                            ),
                      ),
                    ),
                    DataCell(Text(
                      inv.nextDueDate != null
                          ? DateFormat('yyyy-MM-dd').format(inv.nextDueDate!)
                          : '-',
                    )),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReturnsReport() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    
    final returns = DatabaseService.returns.values
        .where((ret) {
          final retDate = DateTime(ret.date.year, ret.date.month, ret.date.day);
          return retDate.compareTo(startOfDay) >= 0 && retDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final totalRefunded = returns.fold<double>(
      0,
      (sum, ret) => sum + ret.refundAmount,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionTitle(title: 'Returns Report'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'Total Refunded: ${NumberFormat.currency(symbol: 'Rs. ').format(totalRefunded)}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: AppDataTable(
              columns: const [
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Invoice')),
                DataColumn(label: Text('Refund Type')),
                DataColumn(label: Text('Amount'), numeric: true),
              ],
              rows: returns.map((ret) {
                final invoice = DatabaseService.invoices.get(ret.invoiceId);
                return DataRow(
                  cells: [
                    DataCell(Text(DateFormat('yyyy-MM-dd').format(ret.date))),
                    DataCell(Text(invoice?.invoiceNumber ?? '-')),
                    DataCell(Text(ret.refundType.toUpperCase())),
                    DataCell(
                      Text(
                        NumberFormat.currency(symbol: 'Rs. ').format(ret.refundAmount),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfitExpensesReport() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day);

    final invoices = DatabaseService.invoices.values
        .where((inv) {
          final invDate = DateTime(inv.date.year, inv.date.month, inv.date.day);
          return invDate.compareTo(startOfDay) >= 0 && invDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final totalSales = invoices.fold<double>(
      0,
      (sum, inv) => sum + inv.grandTotal,
    );

    double totalCost = 0;
    for (final invoice in invoices) {
      for (final item in invoice.items) {
        final product = DatabaseService.products.get(item.productId);
        if (product != null) {
          totalCost += product.cost * item.qty;
        }
      }
    }
    final totalProfit = totalSales - totalCost;

    final expenses = DatabaseService.cashFlow.values
        .where((cf) {
          final cfDate = DateTime(cf.date.year, cf.date.month, cf.date.day);
          return (cfDate.compareTo(startOfDay) >= 0 && cfDate.compareTo(endOfDay) <= 0) &&
                 (cf.amount < 0 || cf.type == 'EXPENSE' || cf.type == 'RENT' || 
                  cf.type == 'LUNCH' || cf.type == 'UTILITY' || cf.type == 'OTHER');
        })
        .toList();

    final totalExpenses = expenses.fold<double>(
      0,
      (sum, exp) => sum + exp.amount.abs(),
    );

    final dailyData = <DateTime, Map<String, double>>{};
    
    for (final invoice in invoices) {
      final date = DateTime(invoice.date.year, invoice.date.month, invoice.date.day);
      if (!dailyData.containsKey(date)) {
        dailyData[date] = {'sales': 0, 'expenses': 0, 'profit': 0, 'cost': 0};
      }
      dailyData[date]!['sales'] = (dailyData[date]!['sales'] ?? 0) + invoice.grandTotal;
      
      double invoiceCost = 0;
      for (final item in invoice.items) {
        final product = DatabaseService.products.get(item.productId);
        if (product != null) {
          invoiceCost += product.cost * item.qty;
        }
      }
      dailyData[date]!['cost'] = (dailyData[date]!['cost'] ?? 0) + invoiceCost;
      dailyData[date]!['profit'] = (dailyData[date]!['profit'] ?? 0) + (invoice.grandTotal - invoiceCost);
    }

    for (final expense in expenses) {
      final date = DateTime(expense.date.year, expense.date.month, expense.date.day);
      if (!dailyData.containsKey(date)) {
        dailyData[date] = {'sales': 0, 'expenses': 0, 'profit': 0, 'cost': 0};
      }
      dailyData[date]!['expenses'] = (dailyData[date]!['expenses'] ?? 0) + expense.amount.abs();
    }

    final netProfit = totalProfit - totalExpenses;
    final sortedDates = dailyData.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionTitle(title: 'Daily Profit & Expenses Report'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Sales: ${NumberFormat.currency(symbol: 'Rs. ').format(totalSales)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Total Expenses: ${NumberFormat.currency(symbol: 'Rs. ').format(totalExpenses)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Total Profit (Sales - COGS): ${NumberFormat.currency(symbol: 'Rs. ').format(totalProfit)}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: totalProfit >= 0 ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Net Profit (Profit - Expenses): ${NumberFormat.currency(symbol: 'Rs. ').format(netProfit)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: netProfit >= 0 ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: AppDataTable(
              columns: const [
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Sales'), numeric: true),
                DataColumn(label: Text('Cost (COGS)'), numeric: true),
                DataColumn(label: Text('Profit'), numeric: true),
                DataColumn(label: Text('Expenses'), numeric: true),
                DataColumn(label: Text('Net Profit'), numeric: true),
              ],
              rows: sortedDates.map((date) {
                final data = dailyData[date]!;
                final dailySales = data['sales'] ?? 0;
                final dailyCost = data['cost'] ?? 0;
                final dailyProfit = data['profit'] ?? 0;
                final dailyExpenses = data['expenses'] ?? 0;
                final dailyNetProfit = dailyProfit - dailyExpenses;
                
                return DataRow(
                  cells: [
                    DataCell(Text(DateFormat('yyyy-MM-dd').format(date))),
                    DataCell(Text(NumberFormat.currency(symbol: 'Rs. ').format(dailySales))),
                    DataCell(Text(NumberFormat.currency(symbol: 'Rs. ').format(dailyCost))),
                    DataCell(Text(
                      NumberFormat.currency(symbol: 'Rs. ').format(dailyProfit),
                      style: TextStyle(
                        color: dailyProfit >= 0 ? Colors.green : Colors.red,
                      ),
                    )),
                    DataCell(Text(
                      NumberFormat.currency(symbol: 'Rs. ').format(dailyExpenses),
                      style: const TextStyle(color: Colors.red),
                    )),
                    DataCell(Text(
                      NumberFormat.currency(symbol: 'Rs. ').format(dailyNetProfit),
                      style: TextStyle(
                        color: dailyNetProfit >= 0 ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    )),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _exportToCsv() async {
    try {
      String csvContent = '';
      final dateRange = _startDate.year == _endDate.year &&
              _startDate.month == _endDate.month &&
              _startDate.day == _endDate.day
          ? DateFormat('yyyy-MM-dd').format(_startDate)
          : '${DateFormat('yyyy-MM-dd').format(_startDate)}_to_${DateFormat('yyyy-MM-dd').format(_endDate)}';
      String fileName = '';

      switch (_selectedReport) {
        case 'sales':
          csvContent = _exportSalesReportToCsv();
          fileName = 'Sales_Report_$dateRange.csv';
          break;
        case 'payments':
          csvContent = _exportPaymentsReportToCsv();
          fileName = 'Payments_Report_$dateRange.csv';
          break;
        case 'installments':
          csvContent = _exportInstallmentsReportToCsv();
          fileName = 'Installments_Report_$dateRange.csv';
          break;
        case 'returns':
          csvContent = _exportReturnsReportToCsv();
          fileName = 'Returns_Report_$dateRange.csv';
          break;
        case 'profit_expenses':
          csvContent = _exportProfitExpensesReportToCsv();
          fileName = 'Profit_Expenses_Report_$dateRange.csv';
          break;
        default:
          return;
      }

      String? outputPath;
      try {
        outputPath = await FilePicker.platform.saveFile(
          dialogTitle: 'Save Report as CSV',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: ['csv'],
        );
      } catch (e) {
        try {
          final directory = await getDownloadsDirectory();
          if (directory != null) {
            final file = File('${directory.path}/$fileName');
            await file.writeAsString(csvContent);
            
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Report saved to Downloads: ${file.path}'),
                  backgroundColor: Colors.green,
                ),
              );
            }
            return;
          }
        } catch (e2) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error saving file: $e2'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }

      if (outputPath != null && outputPath.isNotEmpty) {
        final file = File(outputPath);
        await file.writeAsString(csvContent);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Report saved: ${file.path}'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _exportSalesReportToCsv() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    
    final invoices = DatabaseService.invoices.values
        .where((inv) {
          final invDate = DateTime(inv.date.year, inv.date.month, inv.date.day);
          return invDate.compareTo(startOfDay) >= 0 && invDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final buffer = StringBuffer();
    buffer.writeln('Invoice,Date,Customer,Total,Status');

    for (final inv in invoices) {
      final customer = inv.customerId != null
          ? DatabaseService.customers.get(inv.customerId!)
          : null;
      buffer.writeln(
        '"${inv.invoiceNumber}","${DateFormat('yyyy-MM-dd').format(inv.date)}",'
        '"${customer?.companyName ?? 'Walk-in'}","${inv.grandTotal.toStringAsFixed(2)}","${inv.status}"',
      );
    }

    return buffer.toString();
  }

  String _exportPaymentsReportToCsv() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    
    final payments = DatabaseService.payments.values
        .where((p) {
          final pDate = DateTime(p.date.year, p.date.month, p.date.day);
          return pDate.compareTo(startOfDay) >= 0 && pDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final buffer = StringBuffer();
    buffer.writeln('Date,Method,Amount,Invoice');

    for (final payment in payments) {
      buffer.writeln(
        '"${DateFormat('yyyy-MM-dd').format(payment.date)}","${payment.method}",'
        '"${payment.amount.toStringAsFixed(2)}","${payment.invoiceId}"',
      );
    }

    return buffer.toString();
  }

  String _exportInstallmentsReportToCsv() {
    final outstandingInvoices = DatabaseService.invoices.values
        .where((inv) => inv.remainingBalance > 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final buffer = StringBuffer();
    buffer.writeln('Invoice,Customer,Date,Remaining,Days Overdue,Next Due');

    for (final inv in outstandingInvoices) {
      final customer = inv.customerId != null
          ? DatabaseService.customers.get(inv.customerId!)
          : null;
      final daysOverdue = inv.nextDueDate != null
          ? DateTime.now().difference(inv.nextDueDate!).inDays
          : 0;
      buffer.writeln(
        '"${inv.invoiceNumber}","${customer?.companyName ?? 'Walk-in'}",'
        '"${DateFormat('yyyy-MM-dd').format(inv.date)}","${inv.remainingBalance.toStringAsFixed(2)}",'
        '"${daysOverdue > 0 ? daysOverdue : 0}","${inv.nextDueDate != null ? DateFormat('yyyy-MM-dd').format(inv.nextDueDate!) : '-'}"',
      );
    }

    return buffer.toString();
  }

  String _exportReturnsReportToCsv() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    
    final returns = DatabaseService.returns.values
        .where((ret) {
          final retDate = DateTime(ret.date.year, ret.date.month, ret.date.day);
          return retDate.compareTo(startOfDay) >= 0 && retDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final buffer = StringBuffer();
    buffer.writeln('Date,Invoice,Refund Type,Amount');

    for (final ret in returns) {
      final invoice = DatabaseService.invoices.get(ret.invoiceId);
      buffer.writeln(
        '"${DateFormat('yyyy-MM-dd').format(ret.date)}","${invoice?.invoiceNumber ?? '-'}",'
        '"${ret.refundType.toUpperCase()}","${ret.refundAmount.toStringAsFixed(2)}"',
      );
    }

    return buffer.toString();
  }

  String _exportProfitExpensesReportToCsv() {
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day);

    final invoices = DatabaseService.invoices.values
        .where((inv) {
          final invDate = DateTime(inv.date.year, inv.date.month, inv.date.day);
          return invDate.compareTo(startOfDay) >= 0 && invDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    final expenses = DatabaseService.cashFlow.values
        .where((cf) {
          final cfDate = DateTime(cf.date.year, cf.date.month, cf.date.day);
          return (cfDate.compareTo(startOfDay) >= 0 && cfDate.compareTo(endOfDay) <= 0) &&
                 (cf.amount < 0 || cf.type == 'EXPENSE' || cf.type == 'RENT' || 
                  cf.type == 'LUNCH' || cf.type == 'UTILITY' || cf.type == 'OTHER');
        })
        .toList();

    final dailyData = <DateTime, Map<String, double>>{};
    
    for (final invoice in invoices) {
      final date = DateTime(invoice.date.year, invoice.date.month, invoice.date.day);
      if (!dailyData.containsKey(date)) {
        dailyData[date] = {'sales': 0, 'expenses': 0, 'profit': 0, 'cost': 0};
      }
      dailyData[date]!['sales'] = (dailyData[date]!['sales'] ?? 0) + invoice.grandTotal;
      
      double invoiceCost = 0;
      for (final item in invoice.items) {
        final product = DatabaseService.products.get(item.productId);
        if (product != null) {
          invoiceCost += product.cost * item.qty;
        }
      }
      dailyData[date]!['cost'] = (dailyData[date]!['cost'] ?? 0) + invoiceCost;
      dailyData[date]!['profit'] = (dailyData[date]!['profit'] ?? 0) + (invoice.grandTotal - invoiceCost);
    }

    for (final expense in expenses) {
      final date = DateTime(expense.date.year, expense.date.month, expense.date.day);
      if (!dailyData.containsKey(date)) {
        dailyData[date] = {'sales': 0, 'expenses': 0, 'profit': 0, 'cost': 0};
      }
      dailyData[date]!['expenses'] = (dailyData[date]!['expenses'] ?? 0) + expense.amount.abs();
    }

    final sortedDates = dailyData.keys.toList()..sort();

    final buffer = StringBuffer();
    buffer.writeln('Date,Sales,Cost (COGS),Profit,Expenses,Net Profit');

    for (final date in sortedDates) {
      final data = dailyData[date]!;
      final dailySales = data['sales'] ?? 0;
      final dailyCost = data['cost'] ?? 0;
      final dailyProfit = data['profit'] ?? 0;
      final dailyExpenses = data['expenses'] ?? 0;
      final dailyNetProfit = dailyProfit - dailyExpenses;
      
      buffer.writeln(
        '"${DateFormat('yyyy-MM-dd').format(date)}","${dailySales.toStringAsFixed(2)}",'
        '"${dailyCost.toStringAsFixed(2)}","${dailyProfit.toStringAsFixed(2)}",'
        '"${dailyExpenses.toStringAsFixed(2)}","${dailyNetProfit.toStringAsFixed(2)}"',
      );
    }

    return buffer.toString();
  }
}
