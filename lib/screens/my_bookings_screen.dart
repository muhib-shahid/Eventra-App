import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../services/booking_service.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<Booking> bookings = [];

  bool loading = true;
  String? error;

  final Set<String> cancelling = {};

  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  Future<void> loadBookings() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final data = await BookingService.fetchMyBookings();

      if (!mounted) return;

      setState(() {
        bookings = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  String money(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
  }

  Future<void> cancel(Booking booking) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: const Text(
          'This will cancel your reservation and release '
          'the reserved tickets.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );

    if (yes != true) return;

    setState(() {
      cancelling.add(booking.id);
    });

    try {
      await BookingService.cancelBooking(booking.id);

      await loadBookings();

      if (!mounted) return;

      setState(() {
        cancelling.remove(booking.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking cancelled.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cancelling.remove(booking.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cancellation failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My bookings'),
        actions: [
          IconButton(
            onPressed: loadBookings,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 14),

                        FilledButton(
                          onPressed: loadBookings,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : bookings.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(30),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.confirmation_number_outlined,
                              size: 65,
                              color: Colors.white38,
                            ),

                            SizedBox(height: 18),

                            Text(
                              'No bookings yet',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            SizedBox(height: 8),

                            Text(
                              'Your reservations will appear here '
                              'after you book an event.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white60,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadBookings,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: bookings.length,
                        separatorBuilder: (_, __) {
                          return const SizedBox(height: 14);
                        },
                        itemBuilder: (context, index) {
                          return bookingCard(bookings[index]);
                        },
                      ),
                    ),
    );
  }

  Widget bookingCard(Booking booking) {
    final cancelled = booking.isCancelled;
    final paid = booking.paymentStatus == 'succeeded';
    final busy = cancelling.contains(booking.id);

    return Card(
      color: const Color(0xFF1B1B23),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.event.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Text(
                  cancelled ? 'Cancelled' : 'Confirmed',
                  style: TextStyle(
                    color: cancelled
                        ? Colors.redAccent
                        : Colors.greenAccent,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              booking.event.date,
              style: const TextStyle(
                color: Colors.white70,
              ),
            ),

            const SizedBox(height: 8),

            Text('Reference: ${booking.reference}'),

            const SizedBox(height: 8),

            Text('Ticket: ${booking.ticketName}'),

            const SizedBox(height: 8),

            Text('Quantity: ${booking.quantity}'),

            const SizedBox(height: 8),

            Text(
              'Total: Rs. ${money(booking.totalPrice)}',
              style: const TextStyle(
                color: Color(0xFFB69CFF),
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              cancelled
                  ? 'Payment: No payment collected'
                  : paid
                      ? 'Payment: Paid'
                      : 'Payment: Pay at venue — not collected online',
              style: TextStyle(
                color: paid
                    ? Colors.greenAccent
                    : Colors.orangeAccent,
                fontSize: 12,
              ),
            ),

            if (!cancelled) ...[
              const SizedBox(height: 10),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: busy ? null : () => cancel(booking),
                  icon: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.cancel_outlined,
                          color: Colors.redAccent,
                        ),
                  label: const Text(
                    'Cancel booking',
                    style: TextStyle(
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}