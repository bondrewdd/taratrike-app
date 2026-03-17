import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../utils/app_theme.dart';
import '../commuter/commuter_home.dart';
import 'rating_screen.dart';

class PaymentMethodScreen extends StatefulWidget {
  final String tripId;
  final double totalFare;

  const PaymentMethodScreen({
    Key? key,
    required this.tripId,
    required this.totalFare,
  }) : super(key: key);

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  String? _selectedMethod;
  bool _confirming = false;

  Future<void> _confirmPayment() async {
    if (_selectedMethod == null) return;

    if (_selectedMethod == 'gcash' || _selectedMethod == 'maya') {
      await _openScanner();
      return;
    }

    await _finalizePayment('cash');
  }

  Future<void> _openScanner() async {
    final label = _selectedMethod == 'gcash' ? 'GCash' : 'Maya';
    final color = _selectedMethod == 'gcash'
        ? const Color(0xFF007DFF)
        : const Color(0xFF00C472);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _QrScannerScreen(
          label: label,
          color: color,
          totalFare: widget.totalFare,
          onScanned: () async {
            await _finalizePayment(_selectedMethod!);
          },
        ),
      ),
    );
  }

  Future<void> _finalizePayment(String method) async {
    setState(() => _confirming = true);
    try {
      // Get trip data to find driverId
      final tripDoc = await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .get();
      final tripData = tripDoc.data();
      final driverId = tripData?['driverId'] as String?;

      // Mark trip as completed
      await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .update({
        'paymentMethod': method,
        'paymentStatus': 'paid',
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });

      // Fetch driver info for rating screen
      String driverName = 'Driver';
      if (driverId != null) {
        final driverDoc = await FirebaseFirestore.instance.collection('drivers').doc(driverId).get();
        driverName = (driverDoc.data())?['fullName'] ?? 'Driver';
      }

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => _PaymentSuccessScreen(
              method: method,
              fare: widget.totalFare,
              tripId: widget.tripId,
              driverId: driverId ?? '',
              driverName: driverName,
            ),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _confirming = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('Bayad', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Fare display
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: AppColors.secondaryRed, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  const Text('TOTAL NA PAMASAHE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70, letterSpacing: 0.8)),
                  const SizedBox(height: 8),
                  Text('PHP ${widget.totalFare.toStringAsFixed(2)}', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white)),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const Text('PARAAN NG BAYAD', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.8)),
            const SizedBox(height: 12),

            _PaymentOption(
              label: 'Cash',
              subtitle: 'Bayad ng direkta sa driver',
              icon: Icons.payments_outlined,
              color: AppColors.success,
              selected: _selectedMethod == 'cash',
              onTap: () => setState(() => _selectedMethod = 'cash'),
            ),
            const SizedBox(height: 10),
            _PaymentOption(
              label: 'GCash',
              subtitle: 'I-scan ang QR ng driver gamit ang camera',
              color: const Color(0xFF007DFF),
              selected: _selectedMethod == 'gcash',
              onTap: () => setState(() => _selectedMethod = 'gcash'),
              badge: 'G',
            ),
            const SizedBox(height: 10),
            _PaymentOption(
              label: 'Maya',
              subtitle: 'I-scan ang QR ng driver gamit ang camera',
              color: const Color(0xFF00C472),
              selected: _selectedMethod == 'maya',
              onTap: () => setState(() => _selectedMethod = 'maya'),
              badge: 'M',
            ),

            const SizedBox(height: 32),

            GestureDetector(
              onTap: (_selectedMethod == null || _confirming) ? null : _confirmPayment,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: _selectedMethod == null ? AppColors.mediumGray.withOpacity(0.3) : AppColors.secondaryRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: _confirming
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(AppColors.white)))
                    : Text(
                        _selectedMethod == 'cash'
                            ? 'Confirm Cash Payment'
                            : _selectedMethod != null
                                ? 'I-scan ang QR ng Driver'
                                : 'Pumili ng paraan ng bayad',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _selectedMethod == null ? AppColors.mediumGray : AppColors.white,
                          letterSpacing: 0.3,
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

// ── Payment option tile ────────────────────────────────────────────────────

class _PaymentOption extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData? icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  const _PaymentOption({
    required this.label,
    required this.subtitle,
    this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.05) : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? color : Colors.black.withOpacity(0.07), width: selected ? 1.8 : 1),
        ),
        child: Row(
          children: [
            if (badge != null)
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Text(badge!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
              )
            else
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Icon(icon, color: color, size: 20),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.mediumGray)),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 20, height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? color : AppColors.mediumGray.withOpacity(0.4), width: 2),
                color: selected ? color : Colors.transparent,
              ),
              child: selected ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ── QR Scanner Screen ──────────────────────────────────────────────────────

class _QrScannerScreen extends StatefulWidget {
  final String label;
  final Color color;
  final double totalFare;
  final VoidCallback onScanned;

  const _QrScannerScreen({
    required this.label,
    required this.color,
    required this.totalFare,
    required this.onScanned,
  });

  @override
  State<_QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<_QrScannerScreen> {
  bool _scanned = false;
  final MobileScannerController _controller = MobileScannerController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    setState(() => _scanned = true);
    _controller.stop();

    // QR scanned successfully — proceed
    Navigator.pop(context);
    widget.onScanned();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'I-scan ang ${ widget.label} QR',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          // Fare reminder
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            color: widget.color,
            child: Column(
              children: [
                const Text('Halaga ng Bayad', style: TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text('PHP ${widget.totalFare.toStringAsFixed(2)}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
              ],
            ),
          ),

          // Scanner
          Expanded(
            child: Stack(
              children: [
                MobileScanner(controller: _controller, onDetect: _onDetect),

                // Scan overlay frame
                Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      border: Border.all(color: widget.color, width: 3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                // Instruction text
                Positioned(
                  bottom: 40,
                  left: 0, right: 0,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Ilagay ang QR code ng driver sa loob ng kahon',
                          style: TextStyle(fontSize: 13, color: widget.color, fontWeight: FontWeight.w500),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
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

// ── Payment success / receipt screen ──────────────────────────────────────

class _PaymentSuccessScreen extends StatelessWidget {
  final String method;
  final double fare;
  final String tripId;
  final String driverId;
  final String driverName;

  const _PaymentSuccessScreen({
    required this.method,
    required this.fare,
    required this.tripId,
    required this.driverId,
    required this.driverName,
  });

  @override
  Widget build(BuildContext context) {
    final isCash = method == 'cash';
    final color = method == 'gcash'
        ? const Color(0xFF007DFF)
        : method == 'maya'
            ? const Color(0xFF00C472)
            : AppColors.success;
    final now = DateTime.now();
    final dateStr = '${now.day}/${now.month}/${now.year}  ${now.hour}:${now.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // Success icon
              Center(
                child: Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Icon(Icons.check_circle_rounded, size: 48, color: color),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Bayad na!', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.darkGray)),
              const SizedBox(height: 6),
              Text(
                isCash ? 'Cash payment confirmed.' : '${method[0].toUpperCase()}${method.substring(1)} payment confirmed.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.mediumGray),
              ),

              const SizedBox(height: 28),

              // ── Receipt card ──────────────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black.withOpacity(0.06)),
                ),
                child: Column(
                  children: [
                    // Receipt header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.06),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.receipt_long_outlined, color: color, size: 20),
                          const SizedBox(width: 10),
                          const Text('RESIBO', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.darkGray, letterSpacing: 0.8)),
                          const Spacer(),
                          Text(dateStr, style: const TextStyle(fontSize: 11, color: AppColors.mediumGray)),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Colors.black.withOpacity(0.06)),

                    // Trip ID
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: _receiptRow('Trip ID', tripId.substring(0, 8).toUpperCase(), small: true),
                    ),

                    // Payment method
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: _receiptRow('Paraan ng Bayad', isCash ? 'Cash' : method.toUpperCase()),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: _receiptRow('Status', 'PAID ✓', valueColor: AppColors.success),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                      child: Divider(color: Colors.black.withOpacity(0.06)),
                    ),

                    // Total
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('KABUUANG BAYAD', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.darkGray, letterSpacing: 0.3)),
                          Text('PHP ${fare.toStringAsFixed(2)}', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Back to home ──────────────────────────────────────────
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => RatingScreen(
                        tripId: tripId,
                        targetId: driverId,
                        targetName: driverName,
                        targetType: 'driver',
                        nextScreen: const CommuterHome(),
                      ),
                    ),
                    (route) => false,
                  );
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(color: AppColors.secondaryRed, borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: const Text('I-rate ang Driver', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.white, letterSpacing: 0.3)),
                ),
              ),

              const SizedBox(height: 12),

              const Center(
                child: Text('Salamat sa paggamit ng TaraTrike! 🛺', style: TextStyle(fontSize: 12, color: AppColors.mediumGray)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value, {Color? valueColor, bool small = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
        Text(
          value,
          style: TextStyle(
            fontSize: small ? 12 : 13,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.darkGray,
            fontFamily: small ? 'monospace' : null,
          ),
        ),
      ],
    );
  }
}