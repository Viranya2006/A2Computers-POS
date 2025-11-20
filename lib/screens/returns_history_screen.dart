import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../providers/data_refresh_provider.dart';

class ReturnsHistoryScreen extends ConsumerStatefulWidget {
  final DateTime? startDate;
  final DateTime? endDate;

  const ReturnsHistoryScreen({
    super.key,
    this.startDate,
    this.endDate,
  });

  @override
  ConsumerState<ReturnsHistoryScreen> createState() => _ReturnsHistoryScreenState();
}

class _ReturnsHistoryScreenState extends ConsumerState<ReturnsHistoryScreen> {
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    _endDate = widget.endDate;
  }

  @override
  Widget build(BuildContext context) {
    // Watch refresh provider to rebuild when data changes
    ref.watch(dataRefreshProvider);

    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    // Use provided dates or default to today
    final filterStart = _startDate ?? todayStart;
    final filterEnd = _endDate ?? todayEnd;

    var returns = DatabaseService.returns.values.where((ret) {
      return ret.date.isAfter(filterStart.subtract(const Duration(days: 1))) &&
          ret.date.isBefore(filterEnd.add(const Duration(days: 1)));
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: Text(_startDate == null && _endDate == null
            ? 'Returns Today'
            : 'Returns History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showDateFilterDialog(),
          ),
        ],
      ),
      body: returns.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.assignment_return,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No returns found',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _startDate == null && _endDate == null
                        ? 'No returns were processed today'
                        : 'No returns found for the selected date range',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: returns.length,
              itemBuilder: (context, index) {
                final returnRecord = returns[index];
                final invoice = DatabaseService.invoices.get(returnRecord.invoiceId);
                final customer = DatabaseService.customers.get(returnRecord.customerId);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    title: Text(
                      'Return #${returnRecord.id.substring(0, 8)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (invoice != null)
                          Text('Invoice: ${invoice.invoiceNumber}'),
                        if (customer != null)
                          Text('Customer: ${customer.companyName}'),
                        Text(
                          'Date: ${DateFormat('yyyy-MM-dd HH:mm').format(returnRecord.date)}',
                        ),
                        Text(
                          'Refund: ${NumberFormat.currency(symbol: 'Rs. ').format(returnRecord.refundAmount)}',
                          style: TextStyle(
                            color: Colors.orange.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Type: ${returnRecord.refundType.toUpperCase()}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Returned Items:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...returnRecord.itemsReturned.map((item) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${item.name} x ${item.qty.toStringAsFixed(0)}',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                    Text(
                                      NumberFormat.currency(symbol: 'Rs. ').format(
                                        item.refundAmountPerItem * item.qty,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Refund:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  NumberFormat.currency(symbol: 'Rs. ')
                                      .format(returnRecord.refundAmount),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                              ],
                            ),
                            if (returnRecord.creditNoteId != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Credit Note ID: ${returnRecord.creditNoteId}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                            if (returnRecord.notes != null && returnRecord.notes!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Notes: ${returnRecord.notes}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showDateFilterDialog() async {
    final result = await showDialog<Map<String, DateTime?>>(
      context: context,
      builder: (context) => _DateFilterDialog(
        startDate: _startDate,
        endDate: _endDate,
      ),
    );

    if (result != null) {
      setState(() {
        _startDate = result['start'];
        _endDate = result['end'];
      });
    }
  }
}

class _DateFilterDialog extends StatefulWidget {
  final DateTime? startDate;
  final DateTime? endDate;

  const _DateFilterDialog({
    required this.startDate,
    required this.endDate,
  });

  @override
  State<_DateFilterDialog> createState() => _DateFilterDialogState();
}

class _DateFilterDialogState extends State<_DateFilterDialog> {
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    _endDate = widget.endDate;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filter by Date'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Start Date'),
            subtitle: Text(
              _startDate != null
                  ? DateFormat('yyyy-MM-dd').format(_startDate!)
                  : 'Not set',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _startDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (date != null) {
                  setState(() {
                    _startDate = date;
                  });
                }
              },
            ),
          ),
          ListTile(
            title: const Text('End Date'),
            subtitle: Text(
              _endDate != null
                  ? DateFormat('yyyy-MM-dd').format(_endDate!)
                  : 'Not set',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _endDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (date != null) {
                  setState(() {
                    _endDate = date;
                  });
                }
              },
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _startDate = null;
                _endDate = null;
              });
            },
            child: const Text('Clear Filters'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'start': _startDate,
              'end': _endDate,
            });
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

