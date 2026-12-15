import 'event.dart';

class Booking {
  final String id;
  final String reference;
  final Event event;
  final String ticketName;
  final int quantity;
  final int totalPrice;
  final DateTime bookedAt;
  final String status;
  final String paymentStatus;
  final String paymentMethod;

  const Booking({
    required this.id,
    required this.reference,
    required this.event,
    required this.ticketName,
    required this.quantity,
    required this.totalPrice,
    required this.bookedAt,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
  });

  bool get isCancelled => status == 'cancelled';
}
