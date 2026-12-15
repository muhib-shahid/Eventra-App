
import 'package:flutter/material.dart';

import '../../services/organizer_service.dart';

class OrganizerEventFormScreen extends StatefulWidget {
  final Map<String, dynamic>? event;

  const OrganizerEventFormScreen({super.key, this.event});

  @override
  State<OrganizerEventFormScreen> createState() =>
      _OrganizerEventFormScreenState();
}

class _OrganizerEventFormScreenState
    extends State<OrganizerEventFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _venue = TextEditingController();
  final _city = TextEditingController();
  final _imagePath = TextEditingController();
  final _ticketName = TextEditingController(text: 'General Admission');
  final _ticketDescription = TextEditingController();
  final _ticketPrice = TextEditingController(text: '0');
  final _ticketQuantity = TextEditingController(text: '100');

  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  String? _ticketId;

  DateTime _startsAt = DateTime.now().add(const Duration(days: 7));
  DateTime _endsAt = DateTime.now().add(const Duration(days: 7, hours: 3));

  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final categories = await OrganizerService.fetchCategories();

      if (categories.isEmpty) {
        throw Exception('No event categories are available.');
      }

      final event = widget.event;

      if (event != null) {
        _title.text = event['title']?.toString() ?? '';
        _description.text = event['description']?.toString() ?? '';
        _venue.text = event['venue']?.toString() ?? '';
        _city.text = event['city']?.toString() ?? '';
        _imagePath.text = event['image_path']?.toString() ?? '';

        _categoryId = (event['category_id'] as num?)?.toInt();

        final start = DateTime.tryParse(event['starts_at']?.toString() ?? '');
        final end = DateTime.tryParse(event['ends_at']?.toString() ?? '');

        if (start != null) _startsAt = start.toLocal();
        if (end != null) _endsAt = end.toLocal();

        final tickets = event['event_ticket_types'];

        if (tickets is List && tickets.isNotEmpty) {
          final ticket = Map<String, dynamic>.from(tickets.first);
          _ticketId = ticket['id']?.toString();
          _ticketName.text = ticket['name']?.toString() ?? '';
          _ticketDescription.text =
              ticket['description']?.toString() ?? '';
          _ticketPrice.text =
              (ticket['price'] as num?)?.toString() ?? '0';
          _ticketQuantity.text =
              (ticket['total_quantity'] as num?)?.toString() ?? '100';
        }
      }

      if (_categoryId == null ||
          !categories.any((c) => c['id'] == _categoryId)) {
        _categoryId = (categories.first['id'] as num).toInt();
      }

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(DateTime.now())
          ? DateTime.now()
          : initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );

    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );

    if (time == null) return null;

    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: lines,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: validator ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return '$label is required.';
            }
            return null;
          },
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_categoryId == null) {
      _message('Please select an event category.');
      return;
    }

    final price = double.tryParse(_ticketPrice.text.trim());
    final quantity = int.tryParse(_ticketQuantity.text.trim());

    if (price == null || price < 0) {
      _message('Enter a valid ticket price.');
      return;
    }

    if (quantity == null || quantity <= 0) {
      _message('Enter a valid ticket quantity.');
      return;
    }

    if (!_endsAt.isAfter(_startsAt)) {
      _message('Event end time must be after start time.');
      return;
    }

    setState(() => _saving = true);

    try {
      await OrganizerService.saveEvent(
        eventId: widget.event?['id']?.toString(),
        ticketId: _ticketId,
        categoryId: _categoryId!,
        title: _title.text,
        description: _description.text,
        venue: _venue.text,
        city: _city.text,
        startsAt: _startsAt,
        endsAt: _endsAt,
        imagePath: _imagePath.text,
        ticketName: _ticketName.text,
        ticketDescription: _ticketDescription.text,
        ticketPrice: price,
        ticketQuantity: quantity,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      _message('Could not save event: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _dateText(DateTime date) {
    final local = date.toLocal();
    return '${local.day}/${local.month}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _venue.dispose();
    _city.dispose();
    _imagePath.dispose();
    _ticketName.dispose();
    _ticketDescription.dispose();
    _ticketPrice.dispose();
    _ticketQuantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit event' : 'Create event'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Event details',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            _field(_title, 'Event title'),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              value: _categoryId,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: _categories.map((category) {
                return DropdownMenuItem<int>(
                  value: (category['id'] as num).toInt(),
                  child: Text(category['name'].toString()),
                );
              }).toList(),
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: 14),
            _field(_description, 'Description', lines: 4),
            const SizedBox(height: 14),
            _field(_venue, 'Venue'),
            const SizedBox(height: 14),
            _field(_city, 'City'),
            const SizedBox(height: 14),
            _field(
              _imagePath,
              'Image path or URL (optional)',
              validator: (_) => null,
            ),
            const SizedBox(height: 22),
            const Text(
              'Schedule',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final value = await _pickDateTime(_startsAt);
                if (value != null) setState(() => _startsAt = value);
              },
              icon: const Icon(Icons.calendar_today),
              label: Text('Starts: ${_dateText(_startsAt)}'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final value = await _pickDateTime(_endsAt);
                if (value != null) setState(() => _endsAt = value);
              },
              icon: const Icon(Icons.event_available),
              label: Text('Ends: ${_dateText(_endsAt)}'),
            ),
            const SizedBox(height: 22),
            const Text(
              'Ticket details',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _field(_ticketName, 'Ticket name'),
            const SizedBox(height: 14),
            _field(
              _ticketDescription,
              'Ticket description (optional)',
              lines: 2,
              validator: (_) => null,
            ),
            const SizedBox(height: 14),
            _field(
              _ticketPrice,
              'Ticket price',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                final number = double.tryParse(value ?? '');
                if (number == null || number < 0) {
                  return 'Enter a valid price.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            _field(
              _ticketQuantity,
              'Total ticket quantity',
              keyboard: TextInputType.number,
              validator: (value) {
                final number = int.tryParse(value ?? '');
                if (number == null || number <= 0) {
                  return 'Enter a quantity greater than zero.';
                }
                return null;
              },
            ),
            const SizedBox(height: 25),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEditing ? 'Update event' : 'Submit event'),
            ),
          ],
        ),
      ),
    );
  }
}
