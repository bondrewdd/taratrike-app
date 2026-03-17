import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';
import 'waiting_for_driver_screen.dart';

class FareEstimationScreen extends StatelessWidget {
  final Map<String, dynamic> pickup;
  final Map<String, dynamic> dropoff;
  final Map<String, dynamic> routeData;
  final Map<String, dynamic> userData;

  const FareEstimationScreen({
    Key? key,
    required this.pickup,
    required this.dropoff,
    required this.routeData,
    required this.userData,
  }) : super(key: key);

  String get _verificationStatus =>
      userData['idVerificationStatus'] as String? ?? 'not_required';

  bool get _isDiscountActive =>
      _verificationStatus == 'verified' ||
      _verificationStatus == 'not_required';

  @override
  Widget build(BuildContext context) {
    final fare = routeData['fare'];

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: Colors.black.withOpacity(0.06),
        iconTheme: const IconThemeData(color: AppColors.darkGray),
        title: const Text(
          'Trip Summary',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.darkGray,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Route summary ────────────────────────────────────────────
            _card(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      const Icon(Icons.trip_origin,
                          color: AppColors.success, size: 14),
                      Container(
                          width: 1.5,
                          height: 28,
                          color: Colors.black.withOpacity(0.12)),
                      const Icon(Icons.location_on,
                          color: AppColors.secondaryRed, size: 14),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pickup['name'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkGray,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          dropoff['name'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkGray,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Route details ────────────────────────────────────────────
            _card(
              child: Row(
                children: [
                  Expanded(
                    child: _metricTile(
                      context,
                      icon: Icons.straighten_outlined,
                      label: 'Distance',
                      value: '${routeData['distance'].toStringAsFixed(2)} km',
                    ),
                  ),
                  Container(
                      width: 1,
                      height: 36,
                      color: Colors.black.withOpacity(0.08)),
                  Expanded(
                    child: _metricTile(
                      context,
                      icon: Icons.access_time_outlined,
                      label: 'Est. Duration',
                      value: '~${routeData['duration']} mins',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Verification notice ──────────────────────────────────────
            if (!_isDiscountActive && userData['userType'] != 'regular') ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: AppColors.warning.withOpacity(0.35)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppColors.warning, size: 16),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _verificationStatus == 'pending'
                            ? 'Your ${userData['userType'].toString().toUpperCase()} discount is pending admin verification. Standard fare applies for now.'
                            : 'Your discount was not approved. Standard fare applies.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Fare breakdown ───────────────────────────────────────────
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FARE BREAKDOWN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mediumGray,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _fareRow(context, 'Base Fare',
                      'PHP ${fare['baseFare'].toStringAsFixed(2)}'),
                  const SizedBox(height: 8),
                  _fareRow(context, 'Distance Charge',
                      'PHP ${fare['distanceFare'].toStringAsFixed(2)}'),
                  const SizedBox(height: 8),
                  _fareRow(context, 'Subtotal',
                      'PHP ${fare['subtotal'].toStringAsFixed(2)}'),
                  if (fare['discountRate'] > 0 && _isDiscountActive) ...[
                    const SizedBox(height: 8),
                    Divider(height: 1, color: Colors.black.withOpacity(0.06)),
                    const SizedBox(height: 8),
                    _fareRow(
                      context,
                      '${userData['userType'].toString().toUpperCase()} Discount (${(fare['discountRate'] * 100).toInt()}%)',
                      '-PHP ${fare['discountAmount'].toStringAsFixed(2)}',
                      isDiscount: true,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Divider(height: 1, color: Colors.black.withOpacity(0.1)),
                  const SizedBox(height: 14),
                  // Total
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'TOTAL NA PAMASAHE',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkGray,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        'PHP ${fare['totalFare'].toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.secondaryRed,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── Confirm button ───────────────────────────────────────────
            GestureDetector(
              onTap: () => _confirmBooking(context),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.secondaryRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'CONFIRM BOOKING',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ── Cancel button ────────────────────────────────────────────
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.black.withOpacity(0.15)),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mediumGray,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shared card wrapper ──────────────────────────────────────────────────

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: child,
    );
  }

  // ── Metric tile (distance / duration) ───────────────────────────────────

  Widget _metricTile(BuildContext context,
      {required IconData icon,
      required String label,
      required String value}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 14, color: AppColors.mediumGray),
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.mediumGray)),
          ]),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGray)),
        ],
      ),
    );
  }

  // ── Fare row ─────────────────────────────────────────────────────────────

  Widget _fareRow(BuildContext context, String label, String amount,
      {bool isDiscount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isDiscount ? AppColors.success : AppColors.mediumGray,
            fontWeight:
                isDiscount ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDiscount ? AppColors.success : AppColors.darkGray,
          ),
        ),
      ],
    );
  }

  // ── Confirm booking ──────────────────────────────────────────────────────

  Future<void> _confirmBooking(BuildContext context) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor:
              AlwaysStoppedAnimation<Color>(AppColors.secondaryRed),
        ),
      ),
    );

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('No user logged in');

      final fare = routeData['fare'];

      final tripRef =
          await FirebaseFirestore.instance.collection('trips').add({
        'userId': user.uid,
        'driverId': null,
        'pickupLocation': {
          'name': pickup['name'],
          'latitude': pickup['latitude'],
          'longitude': pickup['longitude'],
        },
        'dropoffLocation': {
          'name': dropoff['name'],
          'latitude': dropoff['latitude'],
          'longitude': dropoff['longitude'],
        },
        'distance': routeData['distance'],
        'estimatedDuration': routeData['duration'],
        'baseFare': fare['baseFare'],
        'distanceFare': fare['distanceFare'],
        'discount': fare['discountAmount'],
        'totalFare': fare['totalFare'],
        'discountApplied': _isDiscountActive && fare['discountRate'] > 0,
        'paymentMethod': null,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) Navigator.pop(context);

      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => WaitingForDriverScreen(
              tripId: tripRef.id,
              pickup: pickup,
              dropoff: dropoff,
              fare: fare['totalFare'],
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating trip: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}