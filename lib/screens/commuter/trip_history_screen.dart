import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';

class TripHistoryScreen extends StatelessWidget {
  const TripHistoryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('Please log in'));

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('trips')
          .where('userId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.route_outlined, size: 64, color: AppColors.mediumGray),
                SizedBox(height: 16),
                Text('Wala pang biyahe', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.mediumGray)),
                SizedBox(height: 6),
                Text('Ang iyong kasaysayan ng biyahe ay lilitaw dito.', style: TextStyle(fontSize: 13, color: AppColors.mediumGray)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final trip = snapshot.data!.docs[index].data() as Map<String, dynamic>;
            final tripId = snapshot.data!.docs[index].id;
            return _TripCard(tripId: tripId, trip: trip);
          },
        );
      },
    );
  }
}

class _TripCard extends StatelessWidget {
  final String tripId;
  final Map<String, dynamic> trip;
  const _TripCard({required this.tripId, required this.trip});

  @override
  Widget build(BuildContext context) {
    final status = trip['status'] ?? 'unknown';
    final pickup = trip['pickupLocation'];
    final dropoff = trip['dropoffLocation'];
    final totalFare = (trip['totalFare'] as num?)?.toDouble() ?? 0.0;
    final timestamp = trip['createdAt'] as Timestamp?;
    final driverId = trip['driverId'] as String?;
    final paymentMethod = trip['paymentMethod'] as String?;

    Color statusColor;
    IconData statusIcon;
    String statusText;
    switch (status) {
      case 'completed': statusColor = AppColors.success; statusIcon = Icons.check_circle_outline; statusText = 'Completed'; break;
      case 'cancelled': statusColor = AppColors.error; statusIcon = Icons.cancel_outlined; statusText = 'Cancelled'; break;
      case 'in_progress': statusColor = AppColors.info; statusIcon = Icons.local_taxi_outlined; statusText = 'In Progress'; break;
      default: statusColor = AppColors.warning; statusIcon = Icons.pending_outlined; statusText = 'Pending';
    }

    return GestureDetector(
      onTap: () => _showTripDetails(context, tripId, trip, driverId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status + date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Icon(statusIcon, color: statusColor, size: 16),
                  const SizedBox(width: 6),
                  Text(statusText, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: statusColor)),
                ]),
                if (timestamp != null)
                  Text(_formatDate(timestamp.toDate()), style: const TextStyle(fontSize: 11, color: AppColors.mediumGray)),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: Colors.black.withOpacity(0.06)),
            const SizedBox(height: 12),

            // Route
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(children: [
                  const Icon(Icons.trip_origin, color: AppColors.success, size: 14),
                  Container(width: 1.5, height: 22, color: Colors.black.withOpacity(0.12)),
                  const Icon(Icons.location_on, color: AppColors.secondaryRed, size: 14),
                ]),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pickup?['name'] ?? 'Unknown', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.darkGray), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 14),
                      Text(dropoff?['name'] ?? 'Unknown', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.darkGray), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: Colors.black.withOpacity(0.06)),
            const SizedBox(height: 12),

            // Driver info + fare
            Row(
              children: [
                if (driverId != null)
                  Expanded(
                    child: FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('drivers').doc(driverId).get(),
                      builder: (context, snap) {
                        final driver = snap.data?.data() as Map<String, dynamic>?;
                        return Row(children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.secondaryRed.withOpacity(0.1),
                            child: Text((driver?['fullName'] ?? 'D')[0].toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.secondaryRed)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(driver?['fullName'] ?? 'Driver', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkGray), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text(driver?['plateNumber'] ?? '—', style: const TextStyle(fontSize: 11, color: AppColors.mediumGray)),
                              ],
                            ),
                          ),
                        ]);
                      },
                    ),
                  )
                else
                  const Expanded(child: Text('No driver assigned', style: TextStyle(fontSize: 12, color: AppColors.mediumGray))),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('PHP ${totalFare.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.secondaryRed)),
                    if (paymentMethod != null)
                      Text(paymentMethod.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.4)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return 'Today, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${date.month}/${date.day}/${date.year}';
  }

  void _showTripDetails(BuildContext context, String tripId, Map<String, dynamic> trip, String? driverId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        child: DraggableScrollableSheet(
          initialChildSize: 0.75, maxChildSize: 0.95, minChildSize: 0.5, expand: false,
          builder: (context, scrollController) => SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: Colors.black.withOpacity(0.12), borderRadius: BorderRadius.circular(2)))),
                const Text('DETALYE NG BIYAHE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mediumGray, letterSpacing: 0.8)),
                const SizedBox(height: 16),
                if (driverId != null)
                  FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('drivers').doc(driverId).get(),
                    builder: (context, snap) {
                      final driver = snap.data?.data() as Map<String, dynamic>?;
                      return Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(color: AppColors.secondaryRed.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.secondaryRed.withOpacity(0.2))),
                        child: Row(children: [
                          CircleAvatar(radius: 20, backgroundColor: AppColors.secondaryRed.withOpacity(0.1), child: Text((driver?['fullName'] ?? 'D')[0].toUpperCase(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.secondaryRed))),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(driver?['fullName'] ?? 'Driver', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
                              Row(children: [
                                const Icon(Icons.directions_car_outlined, size: 12, color: AppColors.mediumGray),
                                const SizedBox(width: 4),
                                Text(driver?['plateNumber'] ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.mediumGray)),
                                const SizedBox(width: 10),
                                const Icon(Icons.star_rounded, size: 12, color: AppColors.accentYellow),
                                const SizedBox(width: 2),
                                Text('${driver?['rating'] ?? 5.0}', style: const TextStyle(fontSize: 12, color: AppColors.mediumGray)),
                              ]),
                            ]),
                          ),
                        ]),
                      );
                    },
                  ),
                _detailRow('Trip ID', tripId.substring(0, 8).toUpperCase()),
                _detailRow('Status', trip['status']?.toString().toUpperCase() ?? 'UNKNOWN'),
                _detailRow('Pickup', trip['pickupLocation']?['name'] ?? 'N/A'),
                _detailRow('Dropoff', trip['dropoffLocation']?['name'] ?? 'N/A'),
                _detailRow('Distance', '${(trip['distance'] as num?)?.toStringAsFixed(2) ?? 'N/A'} km'),
                _detailRow('Duration', '${trip['estimatedDuration'] ?? 'N/A'} mins'),
                Divider(height: 24, color: Colors.black.withOpacity(0.06)),
                _detailRow('Base Fare', 'PHP ${(trip['baseFare'] as num?)?.toStringAsFixed(2) ?? 'N/A'}'),
                _detailRow('Distance Fare', 'PHP ${(trip['distanceFare'] as num?)?.toStringAsFixed(2) ?? 'N/A'}'),
                if ((trip['discount'] as num?)?.toDouble() != 0)
                  _detailRow('Discount', '-PHP ${(trip['discount'] as num?)?.toStringAsFixed(2) ?? 'N/A'}', valueColor: AppColors.success),
                Divider(height: 24, color: Colors.black.withOpacity(0.06)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('TOTAL NA PAMASAHE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
                    Text('PHP ${(trip['totalFare'] as num?)?.toStringAsFixed(2) ?? 'N/A'}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.secondaryRed)),
                  ],
                ),
                if (trip['paymentMethod'] != null) ...[
                  const SizedBox(height: 8),
                  _detailRow('Payment', trip['paymentMethod'].toString().toUpperCase()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: valueColor ?? AppColors.darkGray)),
        ],
      ),
    );
  }
}