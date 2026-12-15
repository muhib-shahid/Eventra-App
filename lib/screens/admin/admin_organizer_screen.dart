
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/app_profile.dart';
import '../../services/auth_service.dart';
import '../../services/supabase_service.dart';

class AdminOrganizerScreen extends StatefulWidget {
  final AppProfile profile;

  const AdminOrganizerScreen({
    super.key,
    required this.profile,
  });

  @override
  State<AdminOrganizerScreen> createState() =>
      _AdminOrganizerScreenState();
}

class _AdminOrganizerScreenState extends State<AdminOrganizerScreen> {
  SupabaseClient get _client => SupabaseService.client;

  List<Map<String, dynamic>> _applications = [];
  bool _loading = true;
  String? _error;
  String? _workingId;

  static const String _contractText = '''
EVENTRA ORGANIZER AGREEMENT

This agreement is between Eventra and the applicant whose organizer application has been approved.

1. The organizer must provide accurate legal and organizational information.
2. The organizer is responsible for the accuracy of event details, venue information, dates, ticket prices, and ticket availability.
3. The organizer must comply with applicable laws, venue requirements, and safety requirements.
4. The organizer must not publish misleading, fraudulent, or prohibited events.
5. Eventra may review, reject, suspend, or remove events that violate its policies.
6. The organizer is responsible for fulfilling the ticket and event-related commitments made to attendees.
7. The organizer must protect attendee information and must not misuse personal data.
8. The organizer license is valid only for the period specified in the license record.
9. Eventra may revoke a license for serious or repeated violations.
10. The organizer confirms that they have read and accepted these terms.

By selecting "Accept and sign" in the Eventra application, the organizer confirms agreement to these terms.
''';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final rows = await _client
          .from('organizer_applications')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        _applications = List<Map<String, dynamic>>.from(rows);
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

  Future<void> _runAction(
    String applicationId,
    Future<void> Function() action,
    String successMessage,
  ) async {
    setState(() => _workingId = applicationId);

    try {
      await action();
      _message(successMessage);
      await _load();
    } catch (error) {
      _message('Action failed: $error');
    } finally {
      if (mounted) setState(() => _workingId = null);
    }
  }

  Future<void> _setApplicationStatus(
    Map<String, dynamic> application,
    String status,
  ) async {
    final notesController = TextEditingController(
      text: application['admin_notes']?.toString() ?? '',
    );

    final notes = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(status == 'approved'
            ? 'Approve application'
            : status == 'rejected'
                ? 'Reject application'
                : 'Update application'),
        content: TextField(
          controller: notesController,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Admin notes (optional)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              notesController.text,
            ),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    notesController.dispose();

    if (notes == null) return;

    final applicationId = application['id'].toString();

    await _runAction(
      applicationId,
      () async {
        final userId = AuthService.currentUser?.id;
        if (userId == null) throw Exception('Admin session expired.');

        await _client.from('organizer_applications').update({
          'status': status,
          'admin_notes': notes.trim(),
          'reviewed_by': userId,
          'reviewed_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', applicationId);

        if (status == 'approved') {
          final existing = await _client
              .from('organizer_contracts')
              .select('id, status')
              .eq('application_id', applicationId)
              .order('created_at', ascending: false)
              .limit(1)
              .maybeSingle();

          if (existing == null) {
            await _client.from('organizer_contracts').insert({
              'application_id': applicationId,
              'organizer_id': application['applicant_id'],
              'contract_version': '1.0',
              'contract_text': _contractText,
              'status': 'sent',
            });
          } else if (existing['status'] == 'draft') {
            await _client.from('organizer_contracts').update({
              'contract_text': _contractText,
              'contract_version': '1.0',
              'status': 'sent',
            }).eq('id', existing['id']);
          }
        }
      },
      'Application ${status.replaceAll('_', ' ')}.',
    );
  }

  Future<void> _issueLicense(
    Map<String, dynamic> application,
  ) async {
    final applicationId = application['id'].toString();
    final organizerId = application['applicant_id'].toString();

    final daysController = TextEditingController(text: '365');

    final days = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Issue organizer license'),
        content: TextField(
          controller: daysController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'License duration (days)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(daysController.text.trim());
              if (value != null && value > 0 && value <= 3650) {
                Navigator.pop(context, value);
              }
            },
            child: const Text('Issue license'),
          ),
        ],
      ),
    );

    daysController.dispose();

    if (days == null) return;

    await _runAction(
      applicationId,
      () async {
        final contract = await _client
            .from('organizer_contracts')
            .select('id, status, signed_by')
            .eq('application_id', applicationId)
            .eq('organizer_id', organizerId)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (contract == null ||
            contract['status'] != 'signed' ||
            contract['signed_by'] != organizerId) {
          throw Exception(
            'The organizer must sign the contract before a license can be issued.',
          );
        }

        final now = DateTime.now().toUtc();
        final expiry = now.add(Duration(days: days));

        final oldLicenses = await _client
            .from('organizer_licenses')
            .select('id, expires_at, status')
            .eq('organizer_id', organizerId)
            .eq('status', 'active');

        for (final old in oldLicenses) {
          final oldExpiry = DateTime.tryParse(
            old['expires_at'].toString(),
          );

          if (oldExpiry != null && !oldExpiry.isAfter(now)) {
            await _client.from('organizer_licenses').update({
              'status': 'expired',
            }).eq('id', old['id']);
          } else {
            throw Exception(
              'This organizer already has a valid active license.',
            );
          }
        }

        final adminId = AuthService.currentUser?.id;
        if (adminId == null) {
          throw Exception('Admin session expired.');
        }

        await _client.from('organizer_licenses').insert({
          'organizer_id': organizerId,
          'application_id': applicationId,
          'status': 'active',
          'starts_at': now.toIso8601String(),
          'expires_at': expiry.toIso8601String(),
          'granted_by': adminId,
        });
      },
      'Organizer license issued successfully.',
    );
  }

  Future<void> _viewDocument(String? path) async {
    if (path == null || path.isEmpty) {
      _message('No document was uploaded.');
      return;
    }

    try {
      final url = await _client.storage
          .from('organizer-documents')
          .createSignedUrl(path, 60);

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Document link'),
          content: SelectableText(url),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      _message('Could not access document: $error');
    }
  }

  Widget _applicationCard(Map<String, dynamic> application) {
    final id = application['id'].toString();
    final status = application['status']?.toString() ?? 'pending';
    final busy = _workingId == id;

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      color: const Color(0xFF1B1B23),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              application['organization_name']?.toString() ?? 'Organization',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text('Applicant: ${application['legal_name'] ?? '-'}'),
            Text('Email: ${application['email'] ?? '-'}'),
            Text('Phone: ${application['phone'] ?? '-'}'),
            Text('Address: ${application['address'] ?? '-'}'),
            const SizedBox(height: 8),
            Text(
              application['description']?.toString() ?? '',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 10),
            Text(
              'Status: ${status.replaceAll('_', ' ').toUpperCase()}',
              style: const TextStyle(
                color: Color(0xFFB69CFF),
                fontWeight: FontWeight.bold,
              ),
            ),
            if ((application['admin_notes'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Admin notes: ${application['admin_notes']}'),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => _viewDocument(
                            application['verification_document_path']
                                ?.toString(),
                          ),
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Verification document'),
                ),
                if (application['additional_document_path'] != null)
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => _viewDocument(
                              application['additional_document_path']
                                  .toString(),
                            ),
                    icon: const Icon(Icons.attach_file),
                    label: const Text('Additional document'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (busy)
              const Center(child: CircularProgressIndicator())
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (status == 'pending')
                    OutlinedButton(
                      onPressed: () => _runAction(
                        id,
                        () async {
                          await _client
                              .from('organizer_applications')
                              .update({'status': 'under_review'})
                              .eq('id', id);
                        },
                        'Application moved to review.',
                      ),
                      child: const Text('Start review'),
                    ),
                  if (status == 'pending' || status == 'under_review')
                    FilledButton(
                      onPressed: () =>
                          _setApplicationStatus(application, 'approved'),
                      child: const Text('Approve and send contract'),
                    ),
                  if (status == 'pending' || status == 'under_review')
                    OutlinedButton(
                      onPressed: () =>
                          _setApplicationStatus(application, 'rejected'),
                      child: const Text('Reject'),
                    ),
                  if (status == 'approved')
                    FilledButton(
                      onPressed: () => _issueLicense(application),
                      child: const Text('Issue license'),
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
        appBar: AppBar(title: const Text('Organizer applications')),
        body: const Center(
          child: Text('You are not authorized to access this page.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organizer applications'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : _applications.isEmpty
                  ? const Center(
                      child: Text('No organizer applications found.'),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _applications.length,
                        itemBuilder: (context, index) =>
                            _applicationCard(_applications[index]),
                      ),
                    ),
    );
  }
}
