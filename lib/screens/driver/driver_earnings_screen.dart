import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';

class DriverEarningsScreen extends StatelessWidget {
  const DriverEarningsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('Please log in'));

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfMonth = DateTime(now.year, now.month, 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('trips')
            .where('driverId', isEqualTo: user.uid)
            .where('status', isEqualTo: 'completed')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading earnings:\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: AppColors.error),
              ),
            );
          }

          // Sort client-side: newest first
          final trips = (snapshot.data?.docs ?? []).toList();
          trips.sort((a, b) {
            final aTime =
                (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            final bTime =
                (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });

          double todayEarnings = 0;
          double weekEarnings = 0;
          double monthEarnings = 0;
          double totalEarnings = 0;
          int todayTrips = 0;
          int weekTrips = 0;
          int monthTrips = 0;

          for (var doc in trips) {
            final trip = doc.data() as Map<String, dynamic>;
            final fare = (trip['totalFare'] as num?)?.toDouble() ?? 0.0;
            final timestamp = trip['createdAt'] as Timestamp?;

            if (timestamp != null) {
              final date = timestamp.toDate();
              totalEarnings += fare;

              if (date.isAfter(startOfDay)) {
                todayEarnings += fare;
                todayTrips++;
              }
              if (date.isAfter(startOfWeek)) {
                weekEarnings += fare;
                weekTrips++;
              }
              if (date.isAfter(startOfMonth)) {
                monthEarnings += fare;
                monthTrips++;
              }
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildEarningsCard(
                        context,
                        'Ngayong araw',
                        todayEarnings,
                        todayTrips,
                        AppColors.secondaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildEarningsCard(
                        context,
                        'Ngayong linggo',
                        weekEarnings,
                        weekTrips,
                        AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildEarningsCard(
                        context,
                        'Ngayong buwan',
                        monthEarnings,
                        monthTrips,
                        AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildEarningsCard(
                        context,
                        'All Time',
                        totalEarnings,
                        trips.length,
                        AppColors.darkGray,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Mga nakaraang biyahe',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 12),
                if (trips.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No completed trips yet',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppColors.mediumGray,
                                  ),
                        ),
                      ),
                    ),
                  )
                else
                  ...trips.take(20).map((doc) {
                    final trip = doc.data() as Map<String, dynamic>;
                    final fare = (trip['totalFare'] as num?)?.toDouble() ?? 0.0;
                    final timestamp = trip['createdAt'] as Timestamp?;
                    final pickup = trip['pickupLocation'];
                    final dropoff = trip['dropoffLocation'];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.success,
                          child: Icon(Icons.check, color: AppColors.white),
                        ),
                        title: Text(
                          '${pickup?['name'] ?? 'Unknown'} → ${dropoff?['name'] ?? 'Unknown'}',
                          style: Theme.of(context).textTheme.bodyLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          timestamp != null
                              ? _formatDate(timestamp.toDate())
                              : '',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: Text(
                          'PHP ${fare.toStringAsFixed(2)}',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                color: AppColors.secondaryRed,
                              ),
                        ),
                      ),
                    );
                  }).toList(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEarningsCard(
    BuildContext context,
    String label,
    double amount,
    int trips,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              'PHP ${amount.toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              '$trips trip${trips != 1 ? 's' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) {
      return 'Today, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }
}
