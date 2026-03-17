import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';

class DriverTripHistoryScreen extends StatelessWidget {
  const DriverTripHistoryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('Please log in'));

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: Colors.black.withOpacity(0.06),
        iconTheme: const IconThemeData(color: AppColors.darkGray),
        title: const Text('Mga Biyahe', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('trips')
            .where('driverId', isEqualTo: user.uid)
            .limit(50)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error:\n${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.error)));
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

          final docs = snapshot.data!.docs.toList();
          docs.sort((a, b) {
            final aTime = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            final bTime = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final trip = docs[index].data() as Map<String, dynamic>;
              final tripId = docs[index].id;
              return _DriverTripCard(tripId: tripId, trip: trip);
            },
          );
        },
      ),
    );
  }
}

class _DriverTripCard extends StatelessWidget {
  final String tripId;
  final Map<String, dynamic> trip;
  const _DriverTripCard({required this.tripId, required this.trip});

  @override
  Widget build(BuildContext context) {
    final status = trip['status'] ?? 'unknown';
    final pickup = trip['pickupLocation'];
    final dropoff = trip['dropoffLocation'];
    final totalFare = (trip['totalFare'] as num?)?.toDouble() ?? 0.0;
    final timestamp = trip['createdAt'] as Timestamp?;
    final userId = trip['userId'] as String?;
    final paymentMethod = trip['paymentMethod'] as String?;

    Color statusColor;
    IconData statusIcon;
    String statusText;
    switch (status) {
      case 'completed': statusColor = AppColors.success; statusIcon = Icons.check_circle_outline; statusText = 'Tapos na'; break;
      case 'cancelled': statusColor = AppColors.error; statusIcon = Icons.cancel_outlined; statusText = 'Kinansela'; break;
      case 'in_progress': statusColor = AppColors.info; statusIcon = Icons.local_taxi_outlined; statusText = 'Nagpapadala'; break;
      default: statusColor = AppColors.warning; statusIcon = Icons.pending_outlined; statusText = 'Pending';
    }

    return GestureDetector(
      onTap: () => _showTripDetails(context, tripId, trip, userId),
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

            // Commuter info + fare
            Row(
              children: [
                if (userId != null)
                  Expanded(
                    child: FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
                      builder: (context, snap) {
                        final commuter = snap.data?.data() as Map<String, dynamic>?;
                        return Row(children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                            child: Text((commuter?['fullName'] ?? 'C')[0].toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryBlue)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(commuter?['fullName'] ?? 'Pasahero', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkGray), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text(commuter?['phoneNumber'] ?? '—', style: const TextStyle(fontSize: 11, color: AppColors.mediumGray)),
                              ],
                            ),
                          ),
                        ]);
                      },
                    ),
                  )
                else
                  const Expanded(child: Text('No commuter info', style: TextStyle(fontSize: 12, color: AppColors.mediumGray))),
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

  void _showTripDetails(BuildContext context, String tripId, Map<String, dynamic> trip, String? userId) {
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

                // Commuter info card
                if (userId != null)
                  FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
                    builder: (context, snap) {
                      final commuter = snap.data?.data() as Map<String, dynamic>?;
                      return Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
                        ),
                        child: Row(children: [
                          CircleAvatar(radius: 20, backgroundColor: AppColors.primaryBlue.withOpacity(0.1), child: Text((commuter?['fullName'] ?? 'C')[0].toUpperCase(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primaryBlue))),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(commuter?['fullName'] ?? 'Pasahero', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
                              Row(children: [
                                const Icon(Icons.phone_outlined, size: 12, color: AppColors.mediumGray),
                                const SizedBox(width: 4),
                                Text(commuter?['phoneNumber'] ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.mediumGray)),
                                const SizedBox(width: 10),
                                const Icon(Icons.person_outline, size: 12, color: AppColors.mediumGray),
                                const SizedBox(width: 2),
                                Text((commuter?['userType'] ?? 'regular').toString().toUpperCase(), style: const TextStyle(fontSize: 12, color: AppColors.mediumGray)),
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