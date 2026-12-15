import 'package:flutter/material.dart';

import '../models/event.dart';
import 'auth_service.dart';
import 'supabase_service.dart';

class EventService {
  static const String imageBucket = 'event-images';

  static Future<List<String>> fetchCategories() async {
    final rows = await SupabaseService.client
        .from('event_categories')
        .select('id, name')
        .order('id');

    return (rows as List).map((row) => row['name'].toString()).toList();
  }

  static Future<List<Event>> fetchEvents() async {
    final rows = await SupabaseService.client
        .from('events')
        .select('''
          id,
          title,
          description,
          venue,
          city,
          starts_at,
          image_path,
          event_categories(name),
          event_ticket_types(price)
        ''')
        .eq('status', 'published')
        .order('starts_at');

    return (rows as List).map<Event>((row) {
      final categoryRelation = row['event_categories'];
      final category = categoryRelation == null
          ? 'Other'
          : categoryRelation['name'].toString();

      final ticketRows = (row['event_ticket_types'] as List?) ?? [];
      final prices = ticketRows
          .map((ticket) => double.tryParse(ticket['price'].toString()))
          .whereType<double>()
          .toList();
      prices.sort();

      final priceText = prices.isEmpty
          ? 'Price unavailable'
          : 'Rs. ${_formatPrice(prices.first)}';

      final start = DateTime.parse(row['starts_at'].toString()).toLocal();
      final dateText = '${start.day} ${_monthName(start.month)} ${start.year}';

      final storagePath = row['image_path']?.toString();
      final imageUrl = storagePath == null || storagePath.isEmpty
          ? null
          : SupabaseService.client.storage
                .from(imageBucket)
                .getPublicUrl(storagePath);

      return Event(
        id: row['id'].toString(),
        title: row['title'].toString(),
        category: category,
        location: '${row['venue']}, ${row['city']}',
        date: dateText,
        price: priceText,
        description: row['description'].toString(),
        imagePath: _localAssetForTitle(row['title'].toString()),
        imageUrl: imageUrl,
        accentColor: _categoryColor(category),
      );
    }).toList();
  }

  static Future<Set<String>> fetchFavouriteEventIds() async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) return <String>{};

    final rows = await SupabaseService.client
        .from('favourites')
        .select('event_id')
        .eq('user_id', userId);

    return (rows as List).map((row) => row['event_id'].toString()).toSet();
  }

  static Future<void> addFavourite(String eventId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('You must be signed in.');

    await SupabaseService.client.from('favourites').insert({
      'user_id': userId,
      'event_id': eventId,
    });
  }

  static Future<void> removeFavourite(String eventId) async {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('You must be signed in.');

    await SupabaseService.client
        .from('favourites')
        .delete()
        .eq('user_id', userId)
        .eq('event_id', eventId);
  }

  static String _formatPrice(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  static String _monthName(int month) {
    const months = [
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
    ];
    return months[month - 1];
  }

  static String _localAssetForTitle(String title) {
    const assets = <String, String>{
      'Music Beyond Limits': 'assets/images/music_beyond_limits.jpg',
      'Future Tech Summit': 'assets/images/future_tech_summit.jpg',
      'Champions Football Cup': 'assets/images/champions_football_cup.jpg',
      'The Art Experience': 'assets/images/the_art_experience.jpg',
      'Gaming Arena Championship':
          'assets/images/gaming_arena_championship.jpg',
      'The Food Festival': 'assets/images/the_food_festival.jpg',
    };
    return assets[title] ?? '';
  }

  static Color _categoryColor(String category) {
    switch (category) {
      case 'Music':
        return const Color(0xFF9B72CF);
      case 'Technology':
        return const Color(0xFF5289D9);
      case 'Sports':
        return const Color(0xFF4EAD85);
      case 'Art':
        return const Color(0xFFD18A65);
      case 'Gaming':
        return const Color(0xFFB16ACB);
      case 'Food':
        return const Color(0xFFD69B51);
      default:
        return const Color(0xFF9B72CF);
    }
  }
}
