import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/utils/pricing.dart';
import 'package:intl/intl.dart';

class BookingRequestScreen extends ConsumerStatefulWidget {
  final RideModel ride;

  const BookingRequestScreen({super.key, required this.ride});

  @override
  ConsumerState<BookingRequestScreen> createState() =>
      _BookingRequestScreenState();
}

class _BookingRequestScreenState extends ConsumerState<BookingRequestScreen> {
  int _selectedSeats = 1;
  final TextEditingController _messageController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitBookingRequest() async {
    // Validate seats
    if (_selectedSeats <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least 1 seat'),
          backgroundColor: Colors.red,
        ),
      );
      HapticFeedback.heavyImpact();
      return;
    }

    if (_selectedSeats > widget.ride.availableSeats) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Only ${widget.ride.availableSeats} seat(s) available'),
          backgroundColor: Colors.red,
        ),
      );
      HapticFeedback.heavyImpact();
      return;
    }

    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to book a ride'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final authService = ref.read(authServiceProvider);
      final userData = await authService.getCurrentUserDataOnce();

      if (userData == null) throw Exception('User not found');

      // Prevent self-booking
      if (userData.id == widget.ride.driverId) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You cannot book your own ride'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Calculate price
      final distanceKm = haversineKm(
        lat1: widget.ride.departureLat,
        lon1: widget.ride.departureLng,
        lat2: widget.ride.destinationLat,
        lon2: widget.ride.destinationLng,
      );
      final maxPrice = computeMaxPricePerSeat(
        distanceKm: distanceKm,
        seats: widget.ride.availableSeats,
      );
      final clampedPrice = (maxPrice > 0)
          ? (widget.ride.pricePerSeat <= maxPrice
                ? widget.ride.pricePerSeat
                : maxPrice)
          : widget.ride.pricePerSeat;

      // Set timeout to 24 hours from now (configurable)
      final timeoutAt = DateTime.now().add(const Duration(hours: 24));

      final booking = BookingModel(
        id: '',
        rideId: widget.ride.id,
        passengerId: userData.id,
        driverId: widget.ride.driverId,
        passengerName: userData.name,
        passengerPhoto: userData.photoUrl,
        passengerRating: userData.rating,
        departureCity: widget.ride.departureCity,
        destinationCity: widget.ride.destinationCity,
        date: widget.ride.date,
        time: widget.ride.time,
        seatsBooked: _selectedSeats,
        totalPrice: clampedPrice * _selectedSeats,
        passengerMessage: _messageController.text.trim(),
        timeoutAt: timeoutAt,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final bookingService = ref.read(bookingServiceProvider);
      await bookingService.createBookingRequest(booking);

      if (mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Booking request sent! The driver will respond within 24 hours.',
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.of(context).pop(true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send request: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distanceKm = haversineKm(
      lat1: widget.ride.departureLat,
      lon1: widget.ride.departureLng,
      lat2: widget.ride.destinationLat,
      lon2: widget.ride.destinationLng,
    );
    final maxPrice = computeMaxPricePerSeat(
      distanceKm: distanceKm,
      seats: widget.ride.availableSeats,
    );
    final clampedPrice = (maxPrice > 0)
        ? (widget.ride.pricePerSeat <= maxPrice
              ? widget.ride.pricePerSeat
              : maxPrice)
        : widget.ride.pricePerSeat;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Booking'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ride Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.route,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${widget.ride.departureCity} → ${widget.ride.destinationCity}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        DateFormat('MMM dd, yyyy').format(widget.ride.date),
                        style: TextStyle(color: Colors.grey[700], fontSize: 14),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.ride.time,
                        style: TextStyle(color: Colors.grey[700], fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Seat Selection
            const Text(
              'Number of Seats *',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              children: List.generate(widget.ride.availableSeats.clamp(1, 4), (
                index,
              ) {
                final seats = index + 1;
                final isSelected = _selectedSeats == seats;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index < widget.ride.availableSeats.clamp(1, 4) - 1
                          ? 8
                          : 0,
                    ),
                    child: ChoiceChip(
                      label: Center(
                        child: Text(
                          '$seats',
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? Colors.white : null,
                          ),
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedSeats = seats;
                            HapticFeedback.selectionClick();
                          });
                        }
                      },
                      selectedColor: theme.colorScheme.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : null,
                      ),
                    ),
                  ),
                );
              }),
            ),
            if (widget.ride.availableSeats > 4) ...[
              const SizedBox(height: 8),
              Text(
                '${widget.ride.availableSeats} seats available',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
            const SizedBox(height: 24),

            // Message to Driver
            const Text(
              'Message to Driver (Optional)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _messageController,
              maxLines: 4,
              maxLength: 200,
              decoration: InputDecoration(
                hintText:
                    'Add a note to the driver (e.g., pickup location, special requests)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            const SizedBox(height: 24),

            // Price Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Price per seat:',
                        style: TextStyle(fontSize: 14),
                      ),
                      Text(
                        '₹${clampedPrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Seats: $_selectedSeats',
                        style: const TextStyle(fontSize: 14),
                      ),
                      Text(
                        '× ₹${clampedPrice.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '₹${(clampedPrice * _selectedSeats).toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Info about timeout
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'The driver has 24 hours to respond to your request. You\'ll be notified once they accept or reject.',
                      style: TextStyle(color: Colors.blue[900], fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitBookingRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'Send Booking Request',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
