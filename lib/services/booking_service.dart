import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../models/event.dart';
import 'auth_service.dart';
import 'supabase_service.dart';

class BookingService {
  static Future<List<Map<String, dynamic>>> fetchTicketTypes(
    String eventId,
  ) async {
    final rows = await SupabaseService.client
        .from('event_ticket_types')
        .select('id, name, description, price, available_quantity')
        .eq('event_id', eventId)
        .gt('available_quantity', 0)
        .order('price');

    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<Map<String, dynamic>> createBooking({
    required String eventId,
    required String ticketTypeId,
    required int quantity,
  }) async {
    if (AuthService.currentUser == null) {
      throw Exception('Please sign in first.');
    }

    final result = await SupabaseService.client.rpc(
      'create_eventra_booking',
      params: {
        'p_event_id': eventId,
        'p_ticket_type_id': ticketTypeId,
        'p_quantity': quantity,
      },
    );

    return Map<String, dynamic>.from(result as Map);
  }

  static Future<List<Booking>> fetchMyBookings() async {
    final user = AuthService.currentUser;

    if (user == null) {
      throw Exception('Please sign in to view bookings.');
    }

    final rows = await SupabaseService.client
        .from('bookings')
        .select('''
          id,
          booking_reference,
          quantity,
          unit_price,
          total_amount,
          status,
          booked_at,
          events!inner(
            id,
            title,
            description,
            venue,
            city,
            starts_at,
            image_path,
            event_categories(name)
          ),
          event_ticket_types(name),
          payments(status, provider)
        ''')
        .eq('user_id', user.id)
        .order('booked_at', ascending: false);

    return (rows as List).map<Booking>((row) {
      final eventData = Map<String, dynamic>.from(row['events'] as Map);

      final categoryData = eventData['event_categories'];

      final category = categoryData == null
          ? 'Other'
          : categoryData['name'].toString();

      final startDate = DateTime.parse(
        eventData['starts_at'].toString(),
      ).toLocal();

      final ticketData = row['event_ticket_types'];

      final payments = (row['payments'] as List?) ?? [];

      final payment = payments.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(payments.first as Map);

      final imagePath = eventData['image_path']?.toString() ?? '';

      final imageUrl = imagePath.isEmpty
          ? null
          : SupabaseService.client.storage
              .from('event-images')
              .getPublicUrl(imagePath);

      final event = Event(
        id: eventData['id'].toString(),
        title: eventData['title'].toString(),
        category: category,
        location: '${eventData['venue']}, ${eventData['city']}',
        date:
            '${startDate.day} ${_month(startDate.month)} ${startDate.year}',
        price: 'Rs. ${_formatAmount(row['unit_price'])}',
        description: eventData['description']?.toString() ?? '',
        imagePath: _getLocalImage(eventData['title'].toString()),
        imageUrl: imageUrl,
        accentColor: _getCategoryColor(category),
      );

      return Booking(
        id: row['id'].toString(),
        reference: row['booking_reference'].toString(),
        event: event,
        ticketName: ticketData == null
            ? 'Ticket'
            : ticketData['name'].toString(),
        quantity: (row['quantity'] as num).toInt(),
        totalPrice: (row['total_amount'] as num).round(),
        bookedAt: DateTime.parse(
          row['booked_at'].toString(),
        ).toLocal(),
        status: row['status'].toString(),
        paymentStatus: payment['status']?.toString() ?? 'pending',
        paymentMethod: payment['provider']?.toString() ?? 'pay_at_venue',
      );
    }).toList();
  }

  static Future<void> cancelBooking(String bookingId) async {
    if (AuthService.currentUser == null) {
      throw Exception('Please sign in first.');
    }

    await SupabaseService.client.rpc(
      'cancel_eventra_booking',
      params: {
        'p_booking_id': bookingId,
      },
    );
  }

  static String _formatAmount(dynamic value) {
    final amount = (value as num).round();

    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
  }

  static String _month(int month) {
    return const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ][month - 1];
  }

  static String _getLocalImage(String title) {
    return const {
      'Music Beyond Limits':
          'assets/images/music_beyond_limits.jpg',
      'Future Tech Summit':
          'assets/images/future_tech_summit.jpg',
      'Champions Football Cup':
          'assets/images/champions_football_cup.jpg',
      'The Art Experience':
          'assets/images/the_art_experience.jpg',
      'Gaming Arena Championship':
          'assets/images/gaming_arena_championship.jpg',
      'The Food Festival':
          'assets/images/the_food_festival.jpg',
    }[title] ?? '';
  }

  static Color _getCategoryColor(String category) {
    return const {
      'Music': Color(0xFF9B72CF),
      'Technology': Color(0xFF5289D9),
      'Sports': Color(0xFF4EAD85),
      'Art': Color(0xFFD18A65),
      'Gaming': Color(0xFFB16ACB),
      'Food': Color(0xFFD69B51),
    }[category] ?? const Color(0xFF9B72CF);
  }
}