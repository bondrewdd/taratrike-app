import 'package:flutter/material.dart';
import 'package:taratrike_app/screens/commuter/rating_screen.dart';
import 'driver_dashboard.dart';

/// Thin wrapper so driver_active_trip_screen doesn't need to import
/// driver_dashboard (which would create a circular import).
class DriverRatingRedirect extends StatelessWidget {
  final String tripId;
  final String userId;
  final String commuterName;

  const DriverRatingRedirect({
    Key? key,
    required this.tripId,
    required this.userId,
    required this.commuterName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RatingScreen(
      tripId: tripId,
      targetId: userId,
      targetName: commuterName,
      targetType: 'user',
      nextScreen: const DriverDashboard(),
    );
  }
}
