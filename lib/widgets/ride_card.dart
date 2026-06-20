import 'package:flutter/material.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/screens/rides/ride_detail_screen.dart';
import 'package:intl/intl.dart';
import 'package:copilot/utils/pricing.dart';

class RideCard extends StatelessWidget {
  final RideModel ride;
  final double? overridePricePerSeat;
  final String? badgeText;

  const RideCard({
    super.key,
    required this.ride,
    this.overridePricePerSeat,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distanceKm = haversineKm(
      lat1: ride.departureLat,
      lon1: ride.departureLng,
      lat2: ride.destinationLat,
      lon2: ride.destinationLng,
    );
    final maxPrice = computeMaxPricePerSeat(
      distanceKm: distanceKm,
      seats: ride.availableSeats,
    );
    double baseDisplayPrice = (maxPrice > 0)
        ? (ride.pricePerSeat <= maxPrice ? ride.pricePerSeat : maxPrice)
        : ride.pricePerSeat;
    final displayPrice = overridePricePerSeat ?? baseDisplayPrice;

    return InkWell(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => RideDetailScreen(ride: ride))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Driver info and price row
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                  child: ride.driverPhoto.isEmpty
                      ? Icon(
                          Icons.person,
                          color: theme.colorScheme.primary,
                          size: 24,
                        )
                      : null,
                  backgroundImage: ride.driverPhoto.isNotEmpty
                      ? NetworkImage(ride.driverPhoto)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ride.driverName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      if (ride.vehicleModel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          ride.vehicleModel,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  '₹${displayPrice.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Route
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${ride.departureCity} → ${ride.destinationCity}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (badgeText != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            // Seats and additional info
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.people, size: 14, color: Colors.grey[700]),
                      const SizedBox(width: 4),
                      Text(
                        '${ride.availableSeats} Seats',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (ride.hasAC)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.ac_unit, size: 14, color: Colors.grey[700]),
                        const SizedBox(width: 4),
                        Text(
                          'AC',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 8),
                if (ride.petFriendly)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.pets, size: 14, color: Colors.grey[700]),
                        const SizedBox(width: 4),
                        Text(
                          'Pet Friendly',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
