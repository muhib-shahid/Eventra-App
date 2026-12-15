
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'supabase_service.dart';

class OrganizerService {
  static SupabaseClient get _client => SupabaseService.client;
  static const String documentBucket = 'organizer-documents';

  static String get _userId {
    final user = AuthService.currentUser;
    if (user == null) throw Exception('You must be signed in.');
    return user.id;
  }

  static Future<String> _uploadDocument({
    required List<int> bytes,
    required String fileName,
    required String contentType,
  }) async {
    final safeName = fileName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );

    final path =
        '$_userId/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    await _client.storage.from(documentBucket).uploadBinary(
      path,
      Uint8List.fromList(bytes),
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: false,
      ),
    );

    return path;
  }

  static Future<Map<String, dynamic>?> fetchMyApplication() async {
    return await _client
        .from('organizer_applications')
        .select()
        .eq('applicant_id', _userId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
  }

  static Future<void> submitApplication({
    required String legalName,
    required String organizationName,
    required String email,
    required String phone,
    required String address,
    required String description,
    required List<int> verificationDocument,
    required String verificationFileName,
    required String verificationContentType,
    List<int>? additionalDocument,
    String? additionalFileName,
    String? additionalContentType,
  }) async {
    final existing = await fetchMyApplication();

    if (existing != null &&
        ['pending', 'under_review', 'approved'].contains(
          existing['status'],
        )) {
      throw Exception('You already have an unresolved organizer application.');
    }

    String? verificationPath;
    String? additionalPath;

    try {
      verificationPath = await _uploadDocument(
        bytes: verificationDocument,
        fileName: verificationFileName,
        contentType: verificationContentType,
      );

      if (additionalDocument != null &&
          additionalFileName != null &&
          additionalContentType != null) {
        additionalPath = await _uploadDocument(
          bytes: additionalDocument,
          fileName: additionalFileName,
          contentType: additionalContentType,
        );
      }

      await _client.from('organizer_applications').insert({
        'applicant_id': _userId,
        'legal_name': legalName.trim(),
        'organization_name': organizationName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'description': description.trim(),
        'verification_document_path': verificationPath,
        'additional_document_path': additionalPath,
        'status': 'pending',
      });
    } catch (error) {
      if (verificationPath != null) {
        await _client.storage.from(documentBucket).remove([
          verificationPath,
        ]).catchError((_) => <String>[]);
      }

      if (additionalPath != null) {
        await _client.storage.from(documentBucket).remove([
          additionalPath,
        ]).catchError((_) => <String>[]);
      }

      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> fetchContract(
    String applicationId,
  ) async {
    return await _client
        .from('organizer_contracts')
        .select()
        .eq('application_id', applicationId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
  }

  static Future<Map<String, dynamic>?> fetchLicense(
    String applicationId,
  ) async {
    return await _client
        .from('organizer_licenses')
        .select()
        .eq('application_id', applicationId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
  }

  static Future<void> signContract(String contractId) async {
    await _client.rpc(
      'sign_organizer_contract',
      params: {'p_contract_id': contractId},
    );
  }

  static Future<List<Map<String, dynamic>>> fetchMyEvents() async {
    final rows = await _client
        .from('events')
        .select('''
          id,
          organizer_id,
          category_id,
          title,
          description,
          venue,
          city,
          starts_at,
          ends_at,
          image_path,
          status,
          rejection_reason,
          event_categories(name),
          event_ticket_types(
            id,
            name,
            description,
            price,
            total_quantity,
            available_quantity
          )
        ''')
        .eq('organizer_id', _userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> fetchCategories() async {
    final rows = await _client
        .from('event_categories')
        .select('id, name')
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<void> saveEvent({
    String? eventId,
    String? ticketId,
    required int categoryId,
    required String title,
    required String description,
    required String venue,
    required String city,
    required DateTime startsAt,
    required DateTime endsAt,
    required String imagePath,
    required String ticketName,
    required String ticketDescription,
    required double ticketPrice,
    required int ticketQuantity,
  }) async {
    final profile = await AuthService.getProfile();

    if (profile?['role'] != 'organizer') {
      throw Exception('Only licensed organizers can manage events.');
    }

    final license = await _client
        .from('organizer_licenses')
        .select('id')
        .eq('organizer_id', _userId)
        .eq('status', 'active')
        .lte('starts_at', DateTime.now().toUtc().toIso8601String())
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .limit(1);

    if ((license as List).isEmpty) {
      throw Exception('You do not have an active organizer license.');
    }

    if (title.trim().isEmpty ||
        description.trim().isEmpty ||
        venue.trim().isEmpty ||
        city.trim().isEmpty ||
        ticketName.trim().isEmpty) {
      throw Exception('Please complete all required fields.');
    }

    if (ticketPrice < 0 || ticketQuantity <= 0) {
      throw Exception('Enter a valid ticket price and quantity.');
    }

    if (!endsAt.isAfter(startsAt)) {
      throw Exception('Event end time must be after its start time.');
    }

    final eventData = {
      'category_id': categoryId,
      'title': title.trim(),
      'description': description.trim(),
      'venue': venue.trim(),
      'city': city.trim(),
      'starts_at': startsAt.toUtc().toIso8601String(),
      'ends_at': endsAt.toUtc().toIso8601String(),
      'image_path': imagePath.trim().isEmpty ? null : imagePath.trim(),
      'status': 'pending_review',
      'rejection_reason': null,
      'reviewed_by': null,
      'reviewed_at': null,
    };

    if (eventId == null) {
      final inserted = await _client
          .from('events')
          .insert({
            ...eventData,
            'organizer_id': _userId,
          })
          .select('id')
          .single();

      final newEventId = inserted['id'].toString();

      try {
        await _client.from('event_ticket_types').insert({
          'event_id': newEventId,
          'name': ticketName.trim(),
          'description': ticketDescription.trim(),
          'price': ticketPrice,
          'total_quantity': ticketQuantity,
          'available_quantity': ticketQuantity,
        });
      } catch (_) {
        try {
          await _client.from('events').delete().eq('id', newEventId);
        } catch (_) {}
        rethrow;
      }

      return;
    }

    final existing = await _client
        .from('events')
        .select('id, organizer_id, status')
        .eq('id', eventId)
        .eq('organizer_id', _userId)
        .maybeSingle();

    if (existing == null) {
      throw Exception('Event not found or you do not own this event.');
    }

    if (!['draft', 'pending_review', 'rejected'].contains(
      existing['status'],
    )) {
      throw Exception('This event can no longer be edited.');
    }

    await _client
        .from('events')
        .update(eventData)
        .eq('id', eventId)
        .eq('organizer_id', _userId);

    final ticketData = {
      'name': ticketName.trim(),
      'description': ticketDescription.trim(),
      'price': ticketPrice,
    };

    if (ticketId != null) {
      final oldTicket = await _client
          .from('event_ticket_types')
          .select('total_quantity, available_quantity')
          .eq('id', ticketId)
          .eq('event_id', eventId)
          .single();

      final oldTotal = (oldTicket['total_quantity'] as num).toInt();
      final oldAvailable = (oldTicket['available_quantity'] as num).toInt();
      final sold = oldTotal - oldAvailable;

      if (ticketQuantity < sold) {
        throw Exception(
          'Ticket quantity cannot be lower than the number already sold ($sold).',
        );
      }

      await _client.from('event_ticket_types').update({
        ...ticketData,
        'total_quantity': ticketQuantity,
        'available_quantity': ticketQuantity - sold,
      }).eq('id', ticketId).eq('event_id', eventId);
    } else {
      await _client.from('event_ticket_types').insert({
        ...ticketData,
        'event_id': eventId,
        'total_quantity': ticketQuantity,
        'available_quantity': ticketQuantity,
      });
    }
  }
}
