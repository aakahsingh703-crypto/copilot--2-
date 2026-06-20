import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:ui' as ui;
import 'package:copilot/services/directions_service.dart';
import 'package:copilot/services/city_extraction_service.dart';
import 'package:copilot/models/city_offering_model.dart';
import 'package:copilot/utils/geo.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/screens/rides/city_selection_screen.dart';

class RouteSelectionScreen extends ConsumerStatefulWidget {
  final double fromLat;
  final double fromLng;
  final double toLat;
  final double toLng;
  final String fromAddress;
  final String toAddress;
  final List<({double lat, double lng})>? waypoints;

  const RouteSelectionScreen({
    super.key,
    required this.fromLat,
    required this.fromLng,
    required this.toLat,
    required this.toLng,
    required this.fromAddress,
    required this.toAddress,
    this.waypoints,
  });

  @override
  ConsumerState<RouteSelectionScreen> createState() =>
      _RouteSelectionScreenState();
}

class _RouteSelectionScreenState extends ConsumerState<RouteSelectionScreen> {
  final MapController _mapController = MapController();
  List<RouteOption> _routeOptions = [];
  RouteOption? _selectedRoute;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final directionsService = DirectionsService();
      final routes = await directionsService.fetchMultipleRoutes(
        fromLat: widget.fromLat,
        fromLng: widget.fromLng,
        toLat: widget.toLat,
        toLng: widget.toLng,
        waypoints: widget.waypoints,
        maxAlternatives: 4, // Get up to 4 route options
      );

      if (mounted) {
        setState(() {
          _routeOptions = routes;
          _isLoading = false;
          // Select first route by default (fastest)
          if (routes.isNotEmpty) {
            _selectedRoute = routes.first;
            _fitMapToRoute(_selectedRoute!.polyline);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load routes: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _fitMapToRoute(String polyline) {
    if (polyline.isEmpty) return;

    try {
      final routePoints = decodePolyline(polyline);
      if (routePoints.isNotEmpty) {
        final bounds = LatLngBounds.fromPoints(
          routePoints.map((p) => LatLng(p.lat, p.lng)).toList(),
        );
        _mapController.fitCamera(
          CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50)),
        );
      }
    } catch (e) {
      // Ignore errors
    }
  }

  Future<void> _proceedToCitySelection() async {
    if (_selectedRoute == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a route')));
      return;
    }

    // Extract cities from selected route
    setState(() {
      _isLoading = true;
    });

    try {
      final cityService = CityExtractionService();
      final cities = await cityService.extractCitiesFromRoute(
        polyline: _selectedRoute!.polyline,
        startLat: widget.fromLat,
        startLng: widget.fromLng,
        endLat: widget.toLat,
        endLng: widget.toLng,
        startAddress: widget.fromAddress,
        endAddress: widget.toAddress,
        samplePoints: 15, // Sample more points for better city detection
      );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => CitySelectionScreen(
              routeOption: _selectedRoute!,
              cities: cities,
              fromAddress: widget.fromAddress,
              toAddress: widget.toAddress,
              fromLat: widget.fromLat,
              fromLng: widget.fromLng,
              toLat: widget.toLat,
              toLng: widget.toLng,
              waypoints: widget.waypoints,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to extract cities: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Select Route',
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primaryGreen),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Finding routes...',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          : _errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppColors.error),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _errorMessage!,
                    style: AppTypography.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: _loadRoutes,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: AppColors.cardWhite,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Map View
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      boxShadow: AppShadows.cardShadow,
                    ),
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: LatLng(
                          (widget.fromLat + widget.toLat) / 2,
                          (widget.fromLng + widget.toLng) / 2,
                        ),
                        initialZoom: 8.0,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                        minZoom: 5.0,
                        maxZoom: 18.0,
                      ),
                      children: [
                        // Road map tiles
                        TileLayer(
                          urlTemplate:
                              'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                          subdomains: const ['0', '1', '2', '3'],
                          userAgentPackageName: 'com.copilot.app',
                          maxZoom: 19,
                        ),
                        // Route polylines
                        if (_selectedRoute != null &&
                            _selectedRoute!.polyline.isNotEmpty)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: decodePolyline(
                                  _selectedRoute!.polyline,
                                ).map((p) => LatLng(p.lat, p.lng)).toList(),
                                strokeWidth: 5.0,
                                color: const Color(0xFF4285F4),
                              ),
                            ],
                          ),
                        // Start marker
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: LatLng(widget.fromLat, widget.fromLng),
                              width: 32,
                              height: 32,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4285F4),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                ),
                                child: Container(
                                  margin: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            // End marker
                            Marker(
                              point: LatLng(widget.toLat, widget.toLng),
                              width: 32,
                              height: 48,
                              alignment: Alignment.topCenter,
                              child: CustomPaint(
                                size: const Size(32, 48),
                                painter: _TeardropPinPainter(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Route Options List
                Container(
                  height: MediaQuery.of(context).size.height * 0.4,
                  decoration: BoxDecoration(
                    color: AppColors.cardWhite,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(AppRadius.lg),
                      topRight: Radius.circular(AppRadius.lg),
                    ),
                    boxShadow: AppShadows.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Text(
                          'Choose your route',
                          style: AppTypography.headlineSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          itemCount: _routeOptions.length,
                          itemBuilder: (context, index) {
                            final route = _routeOptions[index];
                            final isSelected = _selectedRoute == route;

                            return InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedRoute = route;
                                  _fitMapToRoute(route.polyline);
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryGreen.withOpacity(0.1)
                                      : AppColors.backgroundPastel,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primaryGreen
                                        : AppColors.borderLight,
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    // Radio button
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primaryGreen
                                              : AppColors.borderLight,
                                          width: 2,
                                        ),
                                        color: isSelected
                                            ? AppColors.primaryGreen
                                            : Colors.transparent,
                                      ),
                                      child: isSelected
                                          ? const Icon(
                                              Icons.check,
                                              size: 16,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    // Route info
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            route.summary,
                                            style: AppTypography.labelLarge
                                                .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.textPrimary,
                                                ),
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.access_time,
                                                size: 16,
                                                color: AppColors.textSecondary,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.xs,
                                              ),
                                              Text(
                                                route.formattedDuration,
                                                style: AppTypography.bodySmall
                                                    .copyWith(
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.md,
                                              ),
                                              Icon(
                                                Icons.straighten,
                                                size: 16,
                                                color: AppColors.textSecondary,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.xs,
                                              ),
                                              Text(
                                                route.formattedDistance,
                                                style: AppTypography.bodySmall
                                                    .copyWith(
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                              ),
                                              if (route
                                                  .warnings
                                                  .isNotEmpty) ...[
                                                const SizedBox(
                                                  width: AppSpacing.md,
                                                ),
                                                ...route.warnings.map(
                                                  (warning) => Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.warning
                                                          .withOpacity(0.1),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            4,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      warning,
                                                      style: AppTypography
                                                          .labelSmall
                                                          .copyWith(
                                                            color: AppColors
                                                                .warning,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      // Continue Button
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoading
                                ? null
                                : _proceedToCitySelection,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen,
                              foregroundColor: AppColors.cardWhite,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                            ),
                            child: _isLoading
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
                                : Text(
                                    'Continue',
                                    style: AppTypography.labelLarge.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.cardWhite,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Custom painter for teardrop-shaped destination pin
class _TeardropPinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00695C)
      ..style = PaintingStyle.fill;

    final path = ui.Path();
    final centerX = size.width / 2;
    final radius = size.width / 2 - 2;

    path.addArc(
      Rect.fromCircle(center: Offset(centerX, radius), radius: radius),
      -3.14159,
      3.14159 * 2,
    );

    path.lineTo(centerX, size.height);
    path.close();

    canvas.drawPath(path, paint);

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
