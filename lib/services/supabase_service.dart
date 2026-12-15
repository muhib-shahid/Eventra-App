import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static const String url = 'https://ymczkohxlbwygwmlebdo.supabase.co';
  static const String publishableKey =
      'sb_publishable_lqJPcArTMxGfRz7An-wsZQ_3XQqNQns';

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
  }
}
