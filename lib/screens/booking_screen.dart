import 'package:flutter/material.dart';

import '../models/event.dart';
import '../services/booking_service.dart';

const Color bookingAccent = Color(0xFFB69CFF);
const Color bookingSurface = Color(0xFF1B1B23);

class BookingScreen extends StatefulWidget {
  final Event event;

  const BookingScreen({
    super.key,
    required this.event,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  List<Map<String, dynamic>> tickets = [];

  String? ticketId;
  int quantity = 1;

  bool loading = true;
  bool submitting = false;

  String? error;
  Map<String, dynamic>? result;

  @override
  void initState() {
    super.initState();
    loadTickets();
  }

  Future<void> loadTickets() async {
    try {
      final data = await BookingService.fetchTicketTypes(
        widget.event.id,
      );

      if (!mounted) return;

      setState(() {
        tickets = data;
        ticketId = data.isEmpty ? null : data.first['id'].toString();
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Map<String, dynamic>? get selectedTicket {
    for (final ticket in tickets) {
      if (ticket['id'].toString() == ticketId) {
        return ticket;
      }
    }

    return null;
  }

  int get unitPrice {
    if (selectedTicket == null) return 0;

    return (selectedTicket!['price'] as num).round();
  }

  int get total => unitPrice * quantity;

  int get availableTickets {
    return (selectedTicket?['available_quantity'] as num?)?.toInt() ?? 0;
  }

  String money(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
  }

  Future<void> reserve() async {
    if (ticketId == null || submitting) return;

    setState(() {
      submitting = true;
    });

    try {
      final data = await BookingService.createBooking(
        eventId: widget.event.id,
        ticketTypeId: ticketId!,
        quantity: quantity,
      );

      if (!mounted) return;

      setState(() {
        result = data;
        submitting = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        submitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (result != null) {
      return confirmationScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book tickets'),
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
                          onPressed: loadTickets,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : tickets.isEmpty
                  ? const Center(
                      child: Text('No tickets are currently available.'),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        eventImage(),

                        const SizedBox(height: 20),

                        Text(
                          widget.event.title,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          '${widget.event.date} • ${widget.event.location}',
                          style: const TextStyle(
                            color: Colors.white70,
                          ),
                        ),

                        const SizedBox(height: 26),

                        const Text(
                          'Select ticket type',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        DropdownButtonFormField<String>(
                          initialValue: ticketId,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: bookingSurface,
                            border: OutlineInputBorder(),
                          ),
                          items: tickets.map((ticket) {
                            final price = (ticket['price'] as num).round();

                            return DropdownMenuItem<String>(
                              value: ticket['id'].toString(),
                              child: Text(
                                '${ticket['name']} — Rs. ${money(price)}',
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              ticketId = value;
                              quantity = 1;
                            });
                          },
                        ),

                        const SizedBox(height: 8),

                        Text(
                          '$availableTickets tickets available',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),

                        const SizedBox(height: 25),

                        const Text(
                          'Quantity',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: bookingSurface,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: quantity > 1
                                    ? () {
                                        setState(() {
                                          quantity--;
                                        });
                                      }
                                    : null,
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                ),
                                color: bookingAccent,
                              ),

                              Text(
                                '$quantity',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              IconButton(
                                onPressed: quantity < 10 &&
                                        quantity < availableTickets
                                    ? () {
                                        setState(() {
                                          quantity++;
                                        });
                                      }
                                    : null,
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                ),
                                color: bookingAccent,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 25),

                        priceRow(
                          'Ticket price',
                          'Rs. ${money(unitPrice)}',
                        ),

                        const SizedBox(height: 10),

                        priceRow(
                          'Quantity',
                          '$quantity',
                        ),

                        const Divider(height: 28),

                        priceRow(
                          'Total amount',
                          'Rs. ${money(total)}',
                          bold: true,
                        ),

                        const SizedBox(height: 20),

                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: bookingSurface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Payment is not collected in the app. '
                            'Your reservation will be confirmed and '
                            'payment will be due at the venue.',
                            style: TextStyle(
                              color: Colors.white70,
                              height: 1.4,
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: submitting ? null : reserve,
                            style: FilledButton.styleFrom(
                              backgroundColor: bookingAccent,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                            ),
                            child: submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Reserve and pay at venue'),
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget eventImage() {
    if (widget.event.imageUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.network(
          widget.event.imageUrl!,
          height: 185,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => imageFallback(),
        ),
      );
    }

    if (widget.event.imagePath.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          widget.event.imagePath,
          height: 185,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => imageFallback(),
        ),
      );
    }

    return imageFallback();
  }

  Widget imageFallback() {
    return Container(
      height: 185,
      color: bookingSurface,
      child: const Center(
        child: Icon(
          Icons.event,
          size: 55,
          color: bookingAccent,
        ),
      ),
    );
  }

  Widget priceRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: bold ? Colors.white : Colors.white70,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: bold ? bookingAccent : Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: bold ? 17 : 14,
          ),
        ),
      ],
    );
  }

  Widget confirmationScreen() {
    final data = result!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.greenAccent,
              size: 82,
            ),

            const SizedBox(height: 20),

            const Text(
              'Reservation confirmed',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Your reservation has been saved. '
              'No online payment has been made.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
              ),
            ),

            const SizedBox(height: 26),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: bookingSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.event.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 16),

                  confirmationRow(
                    'Reference',
                    data['booking_reference'].toString(),
                  ),

                  confirmationRow(
                    'Tickets',
                    data['quantity'].toString(),
                  ),

                  confirmationRow(
                    'Total due',
                    'Rs. ${money((data['total_amount'] as num).round())}',
                  ),

                  confirmationRow(
                    'Payment',
                    'Pay at venue — pending',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: bookingAccent,
                  foregroundColor: Colors.black,
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget confirmationRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white60,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}