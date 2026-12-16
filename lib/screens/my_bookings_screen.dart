
import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../services/booking_service.dart';

const Color backgroundColor = Color(0xFF101014);
const Color surfaceColor = Color(0xFF1B1B23);
const Color accentColor = Color(0xFFB69CFF);
const Color secondaryTextColor = Color(0xFFAAA7B5);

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
  final TextEditingController searchController = TextEditingController();

  String selectedStatus = 'all';
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadBookings({bool showLoading = true}) async {
    if (!mounted) return;

    setState(() {
      if (showLoading) loading = true;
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

  String statusLabel(String status) {
    if (status.isEmpty) return 'Unknown';

    return status
        .split('_')
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return Colors.greenAccent;
      case 'cancelled':
        return Colors.redAccent;
      case 'pending':
        return Colors.orangeAccent;
      case 'refunded':
        return Colors.blueAccent;
      default:
        return secondaryTextColor;
    }
  }

  List<String> get availableStatuses {
    final statuses = bookings
        .map((booking) => booking.status.toLowerCase())
        .where((status) => status.isNotEmpty)
        .toSet()
        .toList();

    const order = [
      'confirmed',
      'cancelled',
      'pending',
      'refunded',
    ];

    statuses.sort((a, b) {
      final aIndex = order.indexOf(a);
      final bIndex = order.indexOf(b);

      if (aIndex == -1 && bIndex == -1) {
        return a.compareTo(b);
      }
      if (aIndex == -1) return 1;
      if (bIndex == -1) return -1;

      return aIndex.compareTo(bIndex);
    });

    return ['all', ...statuses];
  }

  List<Booking> get filteredBookings {
    final query = searchQuery.trim().toLowerCase();

    return bookings.where((booking) {
      final matchesStatus = selectedStatus == 'all' ||
          booking.status.toLowerCase() == selectedStatus;

      final searchableText = [
        booking.event.title,
        booking.event.location,
        booking.reference,
        booking.ticketName,
        booking.id,
        booking.status,
        booking.paymentStatus,
        booking.paymentMethod,
        booking.event.date,
      ].join(' ').toLowerCase();

      final matchesSearch =
          query.isEmpty || searchableText.contains(query);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  Future<void> cancel(Booking booking) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surfaceColor,
        title: const Text('Cancel booking?'),
        content: const Text(
          'This will cancel your reservation and release '
          'the reserved tickets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );

    if (yes != true || !mounted) return;

    setState(() {
      cancelling.add(booking.id);
    });

    try {
      await BookingService.cancelBooking(booking.id);

      await loadBookings(showLoading: false);

      if (!mounted) return;

      setState(() {
        cancelling.remove(booking.id);
      });

      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking cancelled successfully.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cancelling.remove(booking.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cancellation failed: $e')),
      );
    }
  }

  Widget buildSearchField() {
    return TextField(
      controller: searchController,
      onChanged: (value) {
        setState(() => searchQuery = value);
      },
      decoration: InputDecoration(
        hintText: 'Search event, reference, ticket...',
        hintStyle: const TextStyle(color: secondaryTextColor),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                onPressed: () {
                  searchController.clear();
                  setState(() => searchQuery = '');
                },
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget buildStatusFilters() {
    final statuses = availableStatuses;

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: statuses.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final status = statuses[index];
          final selected = selectedStatus == status;

          final label =
              status == 'all' ? 'All' : statusLabel(status);

          final count = status == 'all'
              ? bookings.length
              : bookings
                  .where((booking) =>
                      booking.status.toLowerCase() == status)
                  .length;

          return ChoiceChip(
            selected: selected,
            onSelected: (_) {
              setState(() => selectedStatus = status);
            },
            label: Text('$label ($count)'),
            selectedColor: accentColor,
            backgroundColor: surfaceColor,
            side: BorderSide.none,
            labelStyle: TextStyle(
              color: selected ? Colors.black : Colors.white70,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          );
        },
      ),
    );
  }

  Widget buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    bool showClear = false,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 60,
              color: secondaryTextColor,
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: secondaryTextColor,
                height: 1.5,
              ),
            ),
            if (showClear) ...[
              const SizedBox(height: 18),
              TextButton(
                onPressed: () {
                  searchController.clear();
                  setState(() {
                    searchQuery = '';
                    selectedStatus = 'all';
                  });
                },
                child: const Text('Clear filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget bookingCard(Booking booking) {
    final cancelled = booking.isCancelled;
    final paid = booking.paymentStatus == 'succeeded';
    final busy = cancelling.contains(booking.id);

    return Card(
      color: surfaceColor,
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
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor(booking.status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel(booking.status),
                    style: TextStyle(
                      color: statusColor(booking.status),
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    booking.event.date,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Reference: ${booking.reference}'),
            const SizedBox(height: 8),
            Text('Ticket: ${booking.ticketName}'),
            const SizedBox(height: 8),
            Text('Quantity: ${booking.quantity}'),
            const SizedBox(height: 8),
            Text(
              'Total: Rs. ${money(booking.totalPrice)}',
              style: const TextStyle(
                color: accentColor,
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
                color: paid ? Colors.greenAccent : Colors.orangeAccent,
                fontSize: 12,
              ),
            ),
            if (!cancelled && booking.status.toLowerCase() == 'confirmed') ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: busy ? null : () => cancel(booking),
                  icon: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.cancel_outlined,
                          color: Colors.redAccent,
                        ),
                  label: const Text(
                    'Cancel booking',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = filteredBookings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My bookings'),
        actions: [
          IconButton(
            onPressed: () => loadBookings(),
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh bookings',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off,
                          size: 50,
                          color: secondaryTextColor,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: () => loadBookings(),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : bookings.isEmpty
                  ? buildEmptyState(
                      icon: Icons.confirmation_number_outlined,
                      title: 'No bookings yet',
                      message:
                          'Your reservations will appear here '
                          'after you book an event.',
                    )
                  : RefreshIndicator(
                      onRefresh: loadBookings,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          buildSearchField(),
                          const SizedBox(height: 20),
                          const Text(
                            'Filter by status',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          buildStatusFilters(),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Your reservations',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                '${results.length} found',
                                style: const TextStyle(
                                  color: secondaryTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (results.isEmpty)
                            buildEmptyState(
                              icon: Icons.search_off,
                              title: 'No matching bookings',
                              message:
                                  'Try another search or select a different status.',
                              showClear: true,
                            )
                          else
                            ...results.map(
                              (booking) => Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: bookingCard(booking),
                              ),
                            ),
                        ],
                      ),
                    ),
    );
  }
}
