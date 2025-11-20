import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../models/job_note.dart';
import '../models/customer.dart';
import '../services/database_service.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/primary_button.dart';

class JobNotesScreen extends StatefulWidget {
  const JobNotesScreen({super.key});

  @override
  State<JobNotesScreen> createState() => _JobNotesScreenState();
}

class _JobNotesScreenState extends State<JobNotesScreen> {
  JobNote? _editingNote;

  @override
  Widget build(BuildContext context) {
    final notes = DatabaseService.jobNotes.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel - Notes List
          Expanded(
            flex: 2,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppSectionTitle(title: 'Job Notes'),
                      PrimaryButton(
                        label: 'Add Note',
                        icon: Icons.add,
                        width: 140,
                        onPressed: () {
                          setState(() {
                            _editingNote = null;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: notes.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.note_outlined,
                                  size: 64,
                                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No job notes yet',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                      ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: notes.length,
                            itemBuilder: (context, index) {
                              final note = notes[index];
                              final customer = note.customerId != null
                                  ? DatabaseService.customers.get(note.customerId!)
                                  : null;
                              final isSelected = _editingNote?.id == note.id;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  border: isSelected
                                      ? Border.all(
                                          color: Theme.of(context).colorScheme.primary,
                                          width: 2,
                                        )
                                      : Border.all(
                                          color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
                                          width: 1,
                                        ),
                                  borderRadius: BorderRadius.circular(8),
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05)
                                      : null,
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(12),
                                  title: Text(
                                    note.title,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        note.details,
                                        style: Theme.of(context).textTheme.bodySmall,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Text(
                                            DateFormat('yyyy-MM-dd').format(note.date),
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                          if (customer != null) ...[
                                            const SizedBox(width: 16),
                                            Text(
                                              'Customer: ${customer.companyName}',
                                              style: Theme.of(context).textTheme.bodySmall,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(note.status).withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      note.status,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: _getStatusColor(note.status),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  onTap: () {
                                    setState(() {
                                      _editingNote = note;
                                    });
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Right Panel - Form
          Expanded(
            flex: 1,
            child: AppCard(
              child: _JobNoteForm(
                note: _editingNote,
                onSave: (note) {
                  _saveNote(note);
                  setState(() {
                    _editingNote = null;
                  });
                },
                onCancel: () {
                  setState(() {
                    _editingNote = null;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'OPEN':
        return Colors.orange;
      case 'IN_PROGRESS':
        return Colors.blue;
      case 'DONE':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  void _saveNote(JobNote note) {
    DatabaseService.jobNotes.put(note.id, note);
    SyncHelper.triggerSync();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Job note saved'),
        backgroundColor: Colors.green,
      ),
    );
  }
}

class _JobNoteForm extends StatefulWidget {
  final JobNote? note;
  final Function(JobNote) onSave;
  final VoidCallback onCancel;

  const _JobNoteForm({
    required this.note,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_JobNoteForm> createState() => _JobNoteFormState();
}

class _JobNoteFormState extends State<_JobNoteForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _detailsController;
  late String _status;
  String? _customerId;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _detailsController = TextEditingController();
    _updateControllers();
  }

  @override
  void didUpdateWidget(_JobNoteForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note?.id != widget.note?.id) {
      _updateControllers();
    }
  }

  void _updateControllers() {
    _titleController.text = widget.note?.title ?? '';
    _detailsController.text = widget.note?.details ?? '';
    _status = widget.note?.status ?? 'OPEN';
    _customerId = widget.note?.customerId;
    _date = widget.note?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customers = DatabaseService.customers.values.toList();

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.note == null ? 'New Job Note' : 'Edit Job Note',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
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
              controller: _detailsController,
              decoration: const InputDecoration(
                labelText: 'Details *',
              ),
              maxLines: 5,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(
                labelText: 'Status',
              ),
              items: const [
                DropdownMenuItem(value: 'OPEN', child: Text('Open')),
                DropdownMenuItem(value: 'IN_PROGRESS', child: Text('In Progress')),
                DropdownMenuItem(value: 'DONE', child: Text('Done')),
              ],
              onChanged: (value) {
                setState(() {
                  _status = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            Autocomplete<Customer>(
              optionsBuilder: (TextEditingValue textEditingValue) {
                final query = textEditingValue.text.toLowerCase();
                if (query.isEmpty) {
                  return customers;
                }
                return customers.where((Customer customer) =>
                    customer.companyName.toLowerCase().contains(query) ||
                    customer.salesPersonName.toLowerCase().contains(query));
              },
              displayStringForOption: (Customer customer) =>
                  '${customer.companyName} - ${customer.salesPersonName}',
              onSelected: (Customer customer) {
                setState(() {
                  _customerId = customer.id;
                });
              },
              fieldViewBuilder:
                  (BuildContext context,
                      TextEditingController textEditingController,
                      FocusNode focusNode,
                      VoidCallback onFieldSubmitted) {
                return TextFormField(
                  controller: textEditingController,
                  focusNode: focusNode,
                  decoration: const InputDecoration(
                    labelText: 'Customer (Optional)',
                  ),
                  onFieldSubmitted: (_) => onFieldSubmitted(),
                );
              },
              optionsViewBuilder: (
                BuildContext context,
                AutocompleteOnSelected<Customer> onSelected,
                Iterable<Customer> options,
              ) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxHeight: 300, maxWidth: 400),
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: options.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Customer customer = options.elementAt(index);
                          return ListTile(
                            title: Text(customer.companyName),
                            subtitle: Text(customer.salesPersonName),
                            onTap: () => onSelected(customer),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(DateFormat('yyyy-MM-dd').format(_date)),
              trailing: IconButton(
                icon: const Icon(Icons.calendar_today, size: 20),
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() {
                      _date = date;
                    });
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'Save',
                    icon: Icons.save,
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        final now = DateTime.now();
                        final note = JobNote(
                          id: widget.note?.id ?? const Uuid().v4(),
                          date: _date,
                          title: _titleController.text,
                          details: _detailsController.text,
                          status: _status,
                          customerId: _customerId,
                          createdAt: widget.note?.createdAt ?? now,
                          updatedAt: now,
                          synced: widget.note?.synced ?? false,
                        );
                        widget.onSave(note);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onCancel,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
