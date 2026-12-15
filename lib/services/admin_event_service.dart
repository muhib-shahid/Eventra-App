import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'supabase_service.dart';

class AdminEventService {
  static SupabaseClient get _client => SupabaseService.client;

  static const List<String> statuses = [
    'draft',
    'pending_review',
    'published',
    'rejected',
    'cancelled',
    'completed',
  ];

  static Future<List<Map<String, dynamic>>> fetchEvents() async {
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
          created_at,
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
    required String status,
    required String imagePath,
    required String ticketName,
    required String ticketDescription,
    required double ticketPrice,
    required int ticketQuantity,
  }) async {
    final user = AuthService.currentUser;

    if (user == null) {
      throw Exception('You must be signed in.');
    }

    if (endsAt.isBefore(startsAt) || endsAt.isAtSameMomentAs(startsAt)) {
      throw Exception('The event end time must be after its start time.');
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
      'status': status,
    };

    if (eventId == null) {
      final inserted = await _client
          .from('events')
          .insert({...eventData, 'organizer_id': user.id})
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
      } catch (error) {
        // Remove the event if its initial ticket could not be created.
        try {
          await _client.from('events').delete().eq('id', newEventId);
        } catch (_) {}
        rethrow;
      }

      return;
    }

    await _client.from('events').update(eventData).eq('id', eventId);

    final ticketData = {
      'name': ticketName.trim(),
      'description': ticketDescription.trim(),
      'price': ticketPrice,
    };

    if (ticketId != null) {
      // Keep ticket quantity unchanged when editing. This avoids
      // accidentally changing inventory for tickets already booked.
      await _client
          .from('event_ticket_types')
          .update(ticketData)
          .eq('id', ticketId);
    } else {
      await _client.from('event_ticket_types').insert({
        ...ticketData,
        'event_id': eventId,
        'total_quantity': ticketQuantity,
        'available_quantity': ticketQuantity,
      });
    }
  }

  static Future<void> updateStatus(String eventId, String status) async {
    if (!statuses.contains(status)) {
      throw Exception('Invalid event status.');
    }

    await _client.from('events').update({'status': status}).eq('id', eventId);
  }

  static Future<void> deleteEvent(String eventId) async {
    final bookings = await _client
        .from('bookings')
        .select('id')
        .eq('event_id', eventId)
        .limit(1);

    if ((bookings as List).isNotEmpty) {
      throw Exception(
        'This event has booking records. Change its status to cancelled instead of deleting it.',
      );
    }

    await _client.from('events').delete().eq('id', eventId);
  }
}
