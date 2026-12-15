import 'package:flutter/material.dart';

import '../../services/admin_event_service.dart';

class AdminEventFormScreen extends StatefulWidget {
  final Map<String, dynamic>? event;

  const AdminEventFormScreen({super.key, this.event});

  @override
  State<AdminEventFormScreen> createState() => _AdminEventFormScreenState();
}

class _AdminEventFormScreenState extends State<AdminEventFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _venueController = TextEditingController();
  final _cityController = TextEditingController();
  final _imagePathController = TextEditingController();
  final _ticketNameController = TextEditingController();
  final _ticketDescriptionController = TextEditingController();
  final _ticketPriceController = TextEditingController();
  final _ticketQuantityController = TextEditingController();

  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  String _status = 'draft';
  String? _ticketId;
  DateTime _startsAt = DateTime.now().add(const Duration(days: 7));
  DateTime _endsAt = DateTime.now().add(const Duration(days: 7, hours: 2));

  bool _loading = true;
  bool _saving = false;
  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    _loadForm();
  }

  Future<void> _loadForm() async {
    try {
      _categories = await AdminEventService.fetchCategories();

      final event = widget.event;

      if (event != null) {
        _titleController.text = event['title']?.toString() ?? '';
        _descriptionController.text = event['description']?.toString() ?? '';
        _venueController.text = event['venue']?.toString() ?? '';
        _cityController.text = event['city']?.toString() ?? '';
        _imagePathController.text = event['image_path']?.toString() ?? '';
        _categoryId = (event['category_id'] as num?)?.toInt();
        _status = event['status']?.toString() ?? 'draft';
        _startsAt = DateTime.parse(event['starts_at'].toString()).toLocal();
        _endsAt = DateTime.parse(event['ends_at'].toString()).toLocal();

        final tickets = (event['event_ticket_types'] as List?) ?? [];

        if (tickets.isNotEmpty) {
          final ticket = Map<String, dynamic>.from(tickets.first);
          _ticketId = ticket['id']?.toString();
          _ticketNameController.text = ticket['name']?.toString() ?? '';
          _ticketDescriptionController.text =
              ticket['description']?.toString() ?? '';
          _ticketPriceController.text = ticket['price']?.toString() ?? '0';
          _ticketQuantityController.text =
              ticket['total_quantity']?.toString() ?? '0';
        }
      } else if (_categories.isNotEmpty) {
        _categoryId = (_categories.first['id'] as num).toInt();
        _ticketNameController.text = 'General';
        _ticketPriceController.text = '0';
        _ticketQuantityController.text = '100';
      }

      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load form data: $error')),
      );
    }
  }

  Future<void> _pickDateTime(bool isStart) async {
    final current = isStart ? _startsAt : _endsAt;

    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );

    if (time == null || !mounted) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        _startsAt = selected;
        if (!_endsAt.isAfter(_startsAt)) {
          _endsAt = _startsAt.add(const Duration(hours: 2));
        }
      } else {
        _endsAt = selected;
      }
    });
  }

  String _formatDateTime(DateTime value) {
    final date =
        '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/${value.year}';
    final time =
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
    return '$date  $time';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category.')),
      );
      return;
    }

    if (!_endsAt.isAfter(_startsAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }

    final price = double.tryParse(_ticketPriceController.text.trim());
    final quantity = int.tryParse(_ticketQuantityController.text.trim());

    if (price == null || price < 0 || quantity == null || quantity < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid ticket price and quantity.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await AdminEventService.saveEvent(
        eventId: widget.event?['id']?.toString(),
        ticketId: _ticketId,
        categoryId: _categoryId!,
        title: _titleController.text,
        description: _descriptionController.text,
        venue: _venueController.text,
        city: _cityController.text,
        startsAt: _startsAt,
        endsAt: _endsAt,
        status: _status,
        imagePath: _imagePathController.text,
        ticketName: _ticketNameController.text,
        ticketDescription: _ticketDescriptionController.text,
        ticketPrice: price,
        ticketQuantity: quantity,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save event: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (required && (value == null || value.trim().isEmpty)) {
          return '$label is required.';
        }
        return null;
      },
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    _cityController.dispose();
    _imagePathController.dispose();
    _ticketNameController.dispose();
    _ticketDescriptionController.dispose();
    _ticketPriceController.dispose();
    _ticketQuantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit event' : 'Add event')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Event information',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            _field(_titleController, 'Event title'),
            const SizedBox(height: 14),
            _field(_descriptionController, 'Description', maxLines: 4),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _categoryId,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: _categories.map((category) {
                final id = (category['id'] as num).toInt();
                return DropdownMenuItem<int>(
                  value: id,
                  child: Text(category['name'].toString()),
                );
              }).toList(),
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: 14),
            _field(_venueController, 'Venue'),
            const SizedBox(height: 14),
            _field(_cityController, 'City'),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => _pickDateTime(true),
              child: Text('Starts: ${_formatDateTime(_startsAt)}'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _pickDateTime(false),
              child: Text('Ends: ${_formatDateTime(_endsAt)}'),
            ),
            const SizedBox(height: 14),
            _field(
              _imagePathController,
              'Storage image path (optional)',
              required: false,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Event status',
                border: OutlineInputBorder(),
              ),
              items: AdminEventService.statuses.map((status) {
                return DropdownMenuItem(
                  value: status,
                  child: Text(status.replaceAll('_', ' ').toUpperCase()),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _status = value);
              },
            ),
            const SizedBox(height: 28),
            const Text(
              'Ticket information',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            _field(_ticketNameController, 'Ticket name'),
            const SizedBox(height: 14),
            _field(
              _ticketDescriptionController,
              'Ticket description',
              required: false,
            ),
            const SizedBox(height: 14),
            _field(
              _ticketPriceController,
              'Ticket price (Rs.)',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: 14),
            _field(
              _ticketQuantityController,
              'Ticket quantity',
              keyboardType: TextInputType.number,
              required: !_isEditing || _ticketId == null,
            ),
            if (_isEditing && _ticketId != null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Existing ticket capacity is not changed during editing, '
                  'to protect inventory for existing bookings.',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Save changes' : 'Create event'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
