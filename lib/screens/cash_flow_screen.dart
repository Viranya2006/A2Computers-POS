import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/cash_flow.dart';
import '../services/database_service.dart';
import '../providers/data_refresh_provider.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/app_data_table.dart';
import '../widgets/primary_button.dart';

class CashFlowScreen extends ConsumerStatefulWidget {
  const CashFlowScreen({super.key});

  @override
  ConsumerState<CashFlowScreen> createState() => _CashFlowScreenState();
}

class _CashFlowScreenState extends ConsumerState<CashFlowScreen> {
  late DateTime _startDate;
  late DateTime _endDate;
  String? _filterType;
  String? _filterMethod;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _startDate = DateTime(today.year, today.month, today.day);
    _endDate = DateTime(today.year, today.month, today.day);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dataRefreshProvider);
    
    final startOfDay = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endOfDay = DateTime(_endDate.year, _endDate.month, _endDate.day);
    
    var cashFlowEntries = DatabaseService.cashFlow.values
        .where((cf) {
          final cfDate = DateTime(cf.date.year, cf.date.month, cf.date.day);
          return cfDate.compareTo(startOfDay) >= 0 && cfDate.compareTo(endOfDay) <= 0;
        })
        .toList();

    if (_filterType != null) {
      cashFlowEntries = cashFlowEntries
          .where((cf) => cf.type == _filterType)
          .toList();
    }
    if (_filterMethod != null) {
      cashFlowEntries = cashFlowEntries
          .where((cf) => cf.paymentMethod == _filterMethod)
          .toList();
    }

    cashFlowEntries.sort((a, b) => b.date.compareTo(a.date));

    final totalInflow = cashFlowEntries
        .where((cf) => cf.amount > 0)
        .fold<double>(0, (sum, cf) => sum + cf.amount);

    final totalOutflow = cashFlowEntries
        .where((cf) => cf.amount < 0)
        .fold<double>(0, (sum, cf) => sum + cf.amount.abs());

    final netFlow = totalInflow - totalOutflow;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard('Total Inflow', totalInflow, Colors.green),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildSummaryCard('Total Outflow', totalOutflow, Colors.red),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildSummaryCard(
                  'Net Flow',
                  netFlow,
                  netFlow >= 0 ? Colors.blue : Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Filters and Table
          Expanded(
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppSectionTitle(title: 'Cash Flow Entries'),
                      PrimaryButton(
                        label: 'Add Transaction',
                        icon: Icons.add,
                        width: 180,
                        onPressed: () => _showAddTransactionDialog(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Date Range Filters
                  Row(
                    children: [
                      Expanded(
                        child: ListTile(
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
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ListTile(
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
                      ),
                    ],
                  ),
                  const Divider(),
                  // Type and Method Filters
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          value: _filterType,
                          decoration: const InputDecoration(
                            labelText: 'Filter by Type',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem<String?>(value: null, child: Text('All Types')),
                            DropdownMenuItem(value: 'SALE', child: Text('Sale')),
                            DropdownMenuItem(value: 'REFUND', child: Text('Refund')),
                            DropdownMenuItem(value: 'EXPENSE', child: Text('Expense')),
                            DropdownMenuItem(value: 'INSTALLMENT', child: Text('Installment')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _filterType = value;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          value: _filterMethod,
                          decoration: const InputDecoration(
                            labelText: 'Filter by Method',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem<String?>(value: null, child: Text('All Methods')),
                            DropdownMenuItem(value: 'cash', child: Text('Cash')),
                            DropdownMenuItem(value: 'card', child: Text('Card')),
                            DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                            DropdownMenuItem(value: 'credit', child: Text('Credit')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _filterMethod = value;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _filterType = null;
                            _filterMethod = null;
                          });
                        },
                        child: const Text('Clear Filters'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Data Table
                  Expanded(
                    child: cashFlowEntries.isEmpty
                        ? Center(
                            child: Text(
                              'No cash flow entries found',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                  ),
                            ),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: AppDataTable(
                              columns: const [
                                DataColumn(label: Text('Date')),
                                DataColumn(label: Text('Type')),
                                DataColumn(label: Text('Method')),
                                DataColumn(label: Text('Amount'), numeric: true),
                                DataColumn(label: Text('Description')),
                              ],
                              rows: cashFlowEntries.map((cf) {
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        DateFormat('yyyy-MM-dd').format(cf.date),
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        cf.type,
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        cf.paymentMethod,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        NumberFormat.currency(symbol: 'Rs. ').format(cf.amount),
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                              color: cf.amount >= 0 ? Colors.green : Colors.red,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 200,
                                        child: Text(
                                          cf.description,
                                          style: Theme.of(context).textTheme.bodySmall,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 2,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String label, double amount, Color color) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            NumberFormat.currency(symbol: 'Rs. ').format(amount),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddTransactionDialog() async {
    final parentContext = context;
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    String selectedType = 'EXPENSE';
    String selectedMethod = 'cash';
    DateTime selectedDate = DateTime.now();
    bool isExpense = true;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Manual Transaction'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<bool>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Income'),
                    value: false,
                    groupValue: isExpense,
                    onChanged: (value) {
                      setDialogState(() {
                        isExpense = false;
                        selectedType = 'SALE';
                      });
                    },
                  ),
                  RadioListTile<bool>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Expense'),
                    value: true,
                    groupValue: isExpense,
                    onChanged: (value) {
                      setDialogState(() {
                        isExpense = true;
                        selectedType = 'EXPENSE';
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: amountController,
                    decoration: const InputDecoration(
                      labelText: 'Amount *',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (double.tryParse(value) == null || double.parse(value) <= 0) {
                        return 'Must be a positive number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedMethod,
                    decoration: const InputDecoration(
                      labelText: 'Payment Method',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'cash', child: Text('Cash')),
                      DropdownMenuItem(value: 'card', child: Text('Card')),
                      DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                      DropdownMenuItem(value: 'credit', child: Text('Credit')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        selectedMethod = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Date'),
                    subtitle: Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                    trailing: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (date != null) {
                          setDialogState(() {
                            selectedDate = date;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  final amount = double.parse(amountController.text);
                  final finalAmount = isExpense ? -amount : amount;

                  final cashFlow = CashFlow(
                    id: const Uuid().v4(),
                    date: selectedDate,
                    type: selectedType,
                    paymentMethod: selectedMethod,
                    amount: finalAmount,
                    description: descriptionController.text,
                    invoiceId: null,
                    returnId: null,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                    synced: false,
                  );

                  DatabaseService.cashFlow.put(cashFlow.id, cashFlow);
                  SyncHelper.triggerSync();

                  Navigator.pop(parentContext);
                  refreshData(ref);

                  if (!mounted) return;
                  ScaffoldMessenger.of(parentContext).showSnackBar(
                    const SnackBar(
                      content: Text('Transaction added'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
