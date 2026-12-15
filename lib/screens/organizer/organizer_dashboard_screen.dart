
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../models/app_profile.dart';
import '../../services/auth_service.dart';
import '../../services/organizer_service.dart';
import 'organizer_event_form_screen.dart';

class _PickedDocument {
  final String name;
  final Uint8List bytes;

  const _PickedDocument({
    required this.name,
    required this.bytes,
  });
}

class OrganizerDashboardScreen extends StatefulWidget {
  final AppProfile profile;

  const OrganizerDashboardScreen({
    super.key,
    required this.profile,
  });

  @override
  State<OrganizerDashboardScreen> createState() =>
      _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState
    extends State<OrganizerDashboardScreen> {
  final _formKey = GlobalKey<FormState>();

  final _legalName = TextEditingController();
  final _organizationName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _description = TextEditingController();

  _PickedDocument? _verificationFile;
  _PickedDocument? _additionalFile;

  Map<String, dynamic>? _application;
  Map<String, dynamic>? _contract;
  Map<String, dynamic>? _license;

  List<Map<String, dynamic>> _events = [];

  bool _isOrganizer = false;
  bool _loading = true;
  bool _submitting = false;
  bool _signing = false;

  String? _error;

  bool get _licenseActive {
    if (_license == null || _license!['status'] != 'active') {
      return false;
    }

    final start = DateTime.tryParse(
      _license!['starts_at']?.toString() ?? '',
    );

    final expiry = DateTime.tryParse(
      _license!['expires_at']?.toString() ?? '',
    );

    if (start == null || expiry == null) {
      return false;
    }

    final now = DateTime.now().toUtc();

    return !start.toUtc().isAfter(now) &&
        expiry.toUtc().isAfter(now);
  }

  @override
  void initState() {
    super.initState();

    _legalName.text = widget.profile.fullName;
    _email.text = widget.profile.email;

    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final application =
          await OrganizerService.fetchMyApplication();

      final profileData = await AuthService.getProfile();

      Map<String, dynamic>? contract;
      Map<String, dynamic>? license;

      if (application != null) {
        final applicationId = application['id'].toString();

        contract =
            await OrganizerService.fetchContract(applicationId);

        license =
            await OrganizerService.fetchLicense(applicationId);
      }

      final isOrganizer =
          profileData?['role'] == 'organizer';

      List<Map<String, dynamic>> events = [];

      if (isOrganizer) {
        events = await OrganizerService.fetchMyEvents();
      }

      if (!mounted) return;

      setState(() {
        _application = application;
        _contract = contract;
        _license = license;
        _isOrganizer = isOrganizer;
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

  Future<void> _pickDocument(bool additional) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        _message('Unable to read the selected file.');
        return;
      }

      if (bytes.length > 10 * 1024 * 1024) {
        _message('Please select a file smaller than 10 MB.');
        return;
      }

      final document = _PickedDocument(
        name: file.name,
        bytes: bytes,
      );

      if (!mounted) return;

      setState(() {
        if (additional) {
          _additionalFile = document;
        } else {
          _verificationFile = document;
        }
      });
    } catch (error) {
      _message('Could not select document: $error');
    }
  }

  String _contentType(String fileName) {
    switch (fileName.split('.').last.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_verificationFile == null) {
      _message('Please select your verification document.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final verification = _verificationFile!;
      final additional = _additionalFile;

      await OrganizerService.submitApplication(
        legalName: _legalName.text.trim(),
        organizationName: _organizationName.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        description: _description.text.trim(),
        verificationDocument: verification.bytes,
        verificationFileName: verification.name,
        verificationContentType:
            _contentType(verification.name),
        additionalDocument: additional?.bytes,
        additionalFileName: additional?.name,
        additionalContentType: additional == null
            ? null
            : _contentType(additional.name),
      );

      if (!mounted) return;

      _message('Your organizer application has been submitted.');

      await _load();
    } catch (error) {
      _message('Could not submit application: $error');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _signContract() async {
    if (_contract == null || _signing) return;

    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign organizer contract'),
        content: const Text(
          'By continuing, you confirm that you have read and agree to the contract displayed on this screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('I agree and sign'),
          ),
        ],
      ),
    );

    if (accepted != true || !mounted) return;

    setState(() => _signing = true);

    try {
      await OrganizerService.signContract(
        _contract!['id'].toString(),
      );

      if (!mounted) return;

      _message('Contract signed successfully.');

      await _load();
    } catch (error) {
      _message('Could not sign contract: $error');
    } finally {
      if (mounted) {
        setState(() => _signing = false);
      }
    }
  }

  Future<void> _openEventForm({
    Map<String, dynamic>? event,
  }) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OrganizerEventFormScreen(event: event),
      ),
    );

    if (changed == true && mounted) {
      await _load();
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
    TextInputType? keyboard,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: lines,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return '$label is required.';
        }

        return null;
      },
    );
  }

  Widget _documentButton({
    required String title,
    required _PickedDocument? file,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: _submitting ? null : onTap,
      icon: const Icon(Icons.upload_file),
      label: Text(
        file == null ? title : file.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _applicationForm() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Become an Eventra organizer',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Submit your details and verification document. The Eventra admin team will review your application.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 24),
          _field(_legalName, 'Legal name'),
          const SizedBox(height: 14),
          _field(_organizationName, 'Organization name'),
          const SizedBox(height: 14),
          _field(
            _email,
            'Contact email',
            keyboard: TextInputType.emailAddress,
          ),
          const SizedBox(height: 14),
          _field(
            _phone,
            'Phone number',
            keyboard: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          _field(_address, 'Address', lines: 2),
          const SizedBox(height: 14),
          _field(
            _description,
            'About your organization',
            lines: 4,
          ),
          const SizedBox(height: 20),
          _documentButton(
            title: 'Upload verification document (required)',
            file: _verificationFile,
            onTap: () => _pickDocument(false),
          ),
          const SizedBox(height: 10),
          _documentButton(
            title: 'Upload additional document (optional)',
            file: _additionalFile,
            onTap: () => _pickDocument(true),
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed:
                  _submitting ? null : _submitApplication,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Submit application'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _applicationStatus() {
    final status =
        _application?['status']?.toString() ?? 'unknown';

    final notes = _application?['admin_notes']?.toString();

    return Card(
      color: const Color(0xFF1B1B23),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Application status',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              status.replaceAll('_', ' ').toUpperCase(),
              style: const TextStyle(
                color: Color(0xFFB69CFF),
                fontWeight: FontWeight.bold,
              ),
            ),
            if (notes != null && notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Admin notes: $notes'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _contractCard() {
    if (_contract == null) {
      return const SizedBox.shrink();
    }

    final status = _contract!['status']?.toString() ?? '';

    final contractText =
        _contract!['contract_text']?.toString() ?? '';

    return Card(
      color: const Color(0xFF1B1B23),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Organizer contract',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('Status: ${status.toUpperCase()}'),
            const SizedBox(height: 12),
            SelectableText(contractText),
            if (status == 'sent') ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _signing ? null : _signContract,
                  child: _signing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Accept and sign contract'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _licenseCard() {
    if (_license == null) {
      return const SizedBox.shrink();
    }

    final expiry = DateTime.tryParse(
      _license!['expires_at']?.toString() ?? '',
    )?.toLocal();

    return Card(
      color: const Color(0xFF1B1B23),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Organizer license',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Status: ${_license!['status'].toString().toUpperCase()}',
            ),
            if (expiry != null)
              Text(
                'Expires: ${expiry.day}/${expiry.month}/${expiry.year}',
              ),
            if (!_licenseActive)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Your license is not currently active. You cannot submit or edit events.',
                  style: TextStyle(color: Colors.orangeAccent),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _eventList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'My events',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (_licenseActive)
              FilledButton.icon(
                onPressed: () => _openEventForm(),
                icon: const Icon(Icons.add),
                label: const Text('Create'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_events.isEmpty)
          const Text(
            'You have not submitted any events yet.',
            style: TextStyle(color: Colors.white70),
          )
        else
          ..._events.map((event) {
            final status =
                event['status']?.toString() ?? 'draft';

            final canEdit = [
              'draft',
              'pending_review',
              'rejected',
            ].contains(status);

            return Card(
              color: const Color(0xFF1B1B23),
              child: ListTile(
                title: Text(
                  event['title']?.toString() ?? 'Untitled event',
                ),
                subtitle: Text(
                  '${event['city'] ?? ''} • '
                  '${status.replaceAll('_', ' ').toUpperCase()}',
                ),
                trailing: canEdit
                    ? IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: _licenseActive
                            ? () => _openEventForm(event: event)
                            : null,
                      )
                    : null,
              ),
            );
          }),
      ],
    );
  }

  @override
  void dispose() {
    _legalName.dispose();
    _organizationName.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    _description.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Organizer')),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Organizer')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _load,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final applicationStatus =
        _application?['status']?.toString();

    if (!_isOrganizer &&
        (_application == null ||
            applicationStatus == 'rejected')) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Organizer application'),
        ),
        body: _applicationForm(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organizer dashboard'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_application != null) _applicationStatus(),
            const SizedBox(height: 12),
            _contractCard(),
            const SizedBox(height: 12),
            _licenseCard(),
            if (_isOrganizer) ...[
              const SizedBox(height: 20),
              _eventList(),
            ] else if (applicationStatus == 'approved' &&
                _contract?['status'] == 'signed') ...[
              const Text(
                'Your contract is signed. Your organizer license is awaiting admin issuance.',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
