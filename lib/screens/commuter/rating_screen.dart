import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';

class RatingScreen extends StatefulWidget {
  final String tripId;
  final String targetId;      // driverId or userId being rated
  final String targetName;    // their display name
  final String targetType;    // 'driver' or 'user'
  final Widget nextScreen;    // where to go after rating/skip

  const RatingScreen({
    Key? key,
    required this.tripId,
    required this.targetId,
    required this.targetName,
    required this.targetType,
    required this.nextScreen,
  }) : super(key: key);

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _stars = 0;
  final _commentController = TextEditingController();
  bool _submitting = false;

  final List<String> _quickComments = [
    'Magalang', 'Maingat', 'Maayos', 'Matulin', 'Maayos ang sasakyan',
  ];
  final Set<String> _selectedQuick = {};

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String get _ratingLabel {
    switch (_stars) {
      case 1: return 'Nakakalungkot 😔';
      case 2: return 'Hindi masaya 😕';
      case 3: return 'Okay lang 😐';
      case 4: return 'Maganda! 😊';
      case 5: return 'Napakagaling! 🤩';
      default: return 'Pumili ng rating';
    }
  }

  Future<void> _submitRating() async {
    if (_stars == 0) return;
    setState(() => _submitting = true);

    try {
      final collection = widget.targetType == 'driver' ? 'drivers' : 'users';

      // Build comment
      final quickText = _selectedQuick.join(', ');
      final fullComment = [
        if (quickText.isNotEmpty) quickText,
        if (_commentController.text.trim().isNotEmpty) _commentController.text.trim(),
      ].join(' · ');

      // Save rating to trip doc
      await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .update({
        widget.targetType == 'driver' ? 'driverRating' : 'commuterRating': _stars,
        widget.targetType == 'driver' ? 'driverRatingComment' : 'commuterRatingComment': fullComment,
      });

      // Recalculate average rating for the target
      final targetDoc = await FirebaseFirestore.instance
          .collection(collection)
          .doc(widget.targetId)
          .get();

      final data = targetDoc.data();
      final currentRating = (data?['rating'] as num?)?.toDouble() ?? 5.0;
      final totalTrips = (data?['totalTrips'] as num?)?.toInt() ?? 1;

      // Weighted average: (currentRating * (totalTrips-1) + newRating) / totalTrips
      final trips = totalTrips < 1 ? 1 : totalTrips;
      final newAvg = ((currentRating * (trips - 1)) + _stars) / trips;
      final rounded = double.parse(newAvg.toStringAsFixed(1));

      await FirebaseFirestore.instance
          .collection(collection)
          .doc(widget.targetId)
          .update({'rating': rounded});

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => widget.nextScreen),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  void _skip() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => widget.nextScreen),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.targetType == 'driver';
    final accentColor = isDriver ? AppColors.secondaryRed : AppColors.primaryBlue;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: _skip,
            child: const Text('Laktawan', style: TextStyle(fontSize: 13, color: AppColors.mediumGray)),
          ),
        ],
        title: const Text('I-rate ang Biyahe', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Target info
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withOpacity(0.06)),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: accentColor.withOpacity(0.1),
                    child: Text(
                      widget.targetName[0].toUpperCase(),
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: accentColor),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.targetName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.darkGray),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDriver ? 'Iyong Driver' : 'Iyong Pasahero',
                    style: const TextStyle(fontSize: 13, color: AppColors.mediumGray),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Stars
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withOpacity(0.06)),
              ),
              child: Column(
                children: [
                  const Text('RATING', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.8)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(5, (i) {
                      final filled = i < _stars;
                      return GestureDetector(
                        onTap: () => setState(() => _stars = i + 1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            filled ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 40,
                            color: filled ? AppColors.accentYellow : Colors.black.withOpacity(0.15),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      _ratingLabel,
                      key: ValueKey(_stars),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _stars > 0 ? accentColor : AppColors.mediumGray,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Quick comments
            if (_stars > 0) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black.withOpacity(0.06)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('MABILIS NA KOMENTO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.8)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _quickComments.map((q) {
                        final selected = _selectedQuick.contains(q);
                        return GestureDetector(
                          onTap: () => setState(() {
                            selected ? _selectedQuick.remove(q) : _selectedQuick.add(q);
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: selected ? accentColor.withOpacity(0.08) : const Color(0xFFF3F3F3),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected ? accentColor.withOpacity(0.4) : Colors.transparent,
                              ),
                            ),
                            child: Text(
                              q,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? accentColor : AppColors.darkGray,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _commentController,
                      maxLines: 3,
                      maxLength: 200,
                      style: const TextStyle(fontSize: 13, color: AppColors.darkGray),
                      decoration: InputDecoration(
                        hintText: 'Magdagdag ng komento (optional)...',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.mediumGray),
                        filled: true,
                        fillColor: const Color(0xFFF3F3F3),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: accentColor.withOpacity(0.4))),
                        contentPadding: const EdgeInsets.all(12),
                        counterStyle: const TextStyle(fontSize: 10, color: AppColors.mediumGray),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Submit button
            GestureDetector(
              onTap: (_stars == 0 || _submitting) ? null : _submitRating,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: _stars == 0 ? AppColors.mediumGray.withOpacity(0.3) : accentColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: _submitting
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(AppColors.white)))
                    : Text(
                        _stars == 0 ? 'Pumili muna ng rating' : 'I-submit ang Rating',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _stars == 0 ? AppColors.mediumGray : AppColors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 10),

            // Skip
            GestureDetector(
              onTap: _skip,
              child: const Center(
                child: Text('Laktawan', style: TextStyle(fontSize: 13, color: AppColors.mediumGray, fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}