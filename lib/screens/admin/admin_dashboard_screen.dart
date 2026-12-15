import 'package:flutter/material.dart';
import 'admin_organizer_screen.dart';
import '../../models/app_profile.dart';
import '../../services/admin_event_service.dart';
import 'admin_event_form_screen.dart';
import 'admin_organizer_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AppProfile profile;

  const AdminDashboardScreen({super.key, required this.profile});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<Map<String, dynamic>> _events = [];
  bool _loading = true;
  String? _error;
  String _search = '';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final events = await AdminEventService.fetchEvents();
      if (!mounted) return;

      setState(() {
        _events = events;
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

  List<Map<String, dynamic>> get _filteredEvents {
    final query = _search.toLowerCase().trim();

    return _events.where((event) {
      final title = event['title']?.toString().toLowerCase() ?? '';
      final venue = event['venue']?.toString().toLowerCase() ?? '';
      final city = event['city']?.toString().toLowerCase() ?? '';
      final status = event['status']?.toString() ?? '';

      final matchesSearch =
          title.contains(query) ||
          venue.contains(query) ||
          city.contains(query);

      final matchesStatus = _statusFilter == 'all' || status == _statusFilter;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _openForm({Map<String, dynamic>? event}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdminEventFormScreen(event: event)),
    );

    if (changed == true) {
      await _loadEvents();
    }
  }

  Future<void> _changeStatus(Map<String, dynamic> event, String status) async {
    try {
      await AdminEventService.updateStatus(event['id'].toString(), status);

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Event status updated.')));
      await _loadEvents();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update status: $error')),
      );
    }
  }

  Future<void> _deleteEvent(Map<String, dynamic> event) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete event?'),
        content: Text(
          'Are you sure you want to delete "${event['title']}"? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await AdminEventService.deleteEvent(event['id'].toString());

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Event deleted.')));
      await _loadEvents();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  String _date(String value) {
    final date = DateTime.parse(value).toLocal();
    return '${date.day}/${date.month}/${date.year}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'published':
        return Colors.greenAccent;
      case 'rejected':
      case 'cancelled':
        return Colors.redAccent;
      case 'pending_review':
        return Colors.orangeAccent;
      case 'completed':
        return Colors.blueAccent;
      default:
        return Colors.white70;
    }
  }

  Widget _eventCard(Map<String, dynamic> event) {
    final status = event['status']?.toString() ?? 'draft';
    final category = event['event_categories'];
    final categoryName = category == null
        ? 'No category'
        : category['name'].toString();
    final tickets = (event['event_ticket_types'] as List?) ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: const Color(0xFF1B1B23),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    event['title']?.toString() ?? 'Untitled event',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Change status',
                  onSelected: (value) => _changeStatus(event, value),
                  itemBuilder: (context) {
                    return AdminEventService.statuses.map((value) {
                      return PopupMenuItem(
                        value: value,
                        child: Text(value.replaceAll('_', ' ').toUpperCase()),
                      );
                    }).toList();
                  },
                  icon: const Icon(Icons.more_vert),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$categoryName • ${event['city']}',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 5),
            Text(
              '${event['venue']} • ${_date(event['starts_at'].toString())}',
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(
                      color: _statusColor(status),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${tickets.length} ticket type(s)',
                  style: const TextStyle(color: Colors.white60),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit event',
                  onPressed: () => _openForm(event: event),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete event',
                  onPressed: () => _deleteEvent(event),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.profile.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin dashboard')),
        body: const Center(
          child: Text('Access denied. Administrator account required.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin dashboard'),
        actions: [
          IconButton(
  tooltip: 'Organizer applications',
  icon: const Icon(Icons.business_center_outlined),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminOrganizerScreen(profile: widget.profile),
      ),
    );
  },
),
          IconButton(
            onPressed: _loadEvents,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add event'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _search = value),
              decoration: const InputDecoration(
                hintText: 'Search events, venues or cities',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String>(
              initialValue: _statusFilter,
              decoration: const InputDecoration(
                labelText: 'Filter by status',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                  value: 'all',
                  child: Text('All statuses'),
                ),
                ...AdminEventService.statuses.map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Text(status.replaceAll('_', ' ').toUpperCase()),
                  ),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _statusFilter = value);
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Could not load events:\n$_error',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _loadEvents,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _filteredEvents.isEmpty
                ? const Center(child: Text('No matching events found.'))
                : RefreshIndicator(
                    onRefresh: _loadEvents,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                      itemCount: _filteredEvents.length,
                      itemBuilder: (context, index) =>
                          _eventCard(_filteredEvents[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
