import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

class ValhallaService {
  // Public Valhalla instance
  static const String _baseUrl = 'https://valhalla1.openstreetmap.de';

  /// Fetch live fare rates from Firestore systemSettings/config.
  /// Forces a server fetch (bypasses local cache) so admin changes
  /// are reflected immediately on the next booking.
  /// Falls back to defaults if the document doesn't exist yet.
  static Future<Map<String, double>> fetchFareRates() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('systemSettings')
          .doc('config')
          .get(const GetOptions(source: Source.server));
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        return {
          'baseFare': (data['baseFare'] as num?)?.toDouble() ?? 15.0,
          'perKmRate': (data['perKmRate'] as num?)?.toDouble() ?? 4.0,
        };
      }
    } catch (_) {
      // If server fetch fails (e.g. offline), try cache as fallback
      try {
        final doc = await FirebaseFirestore.instance
            .collection('systemSettings')
            .doc('config')
            .get(const GetOptions(source: Source.cache));
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          return {
            'baseFare': (data['baseFare'] as num?)?.toDouble() ?? 15.0,
            'perKmRate': (data['perKmRate'] as num?)?.toDouble() ?? 4.0,
          };
        }
      } catch (_) {}
    }
    // Fallback defaults
    return {'baseFare': 15.0, 'perKmRate': 4.0};
  }

  /// Calculate route between two coordinates
  static Future<Map<String, dynamic>> calculateRoute({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/route');

      final requestBody = {
        "locations": [
          {"lat": pickupLat, "lon": pickupLng},
          {"lat": dropoffLat, "lon": dropoffLng},
        ],
        "costing": "auto",
        "directions_options": {"units": "kilometers"},
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final trip = data['trip'];
        final summary = trip['summary'];

        double distanceKm = (summary['length'] as num).toDouble();
        int durationSeconds = (summary['time'] as num).toInt();
        int durationMinutes = (durationSeconds / 60).round();

        String? polyline;
        if (trip['legs'] != null && trip['legs'].isNotEmpty) {
          polyline = trip['legs'][0]['shape'];
        }

        return {
          'success': true,
          'distance': distanceKm,
          'duration': durationMinutes,
          'polyline': polyline,
          'rawData': data,
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to calculate route: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Error calculating route: $e'};
    }
  }

  /// Calculate fare based on distance and user type.
  /// Pass baseFare and perKmRate from fetchFareRates() — do not rely on defaults.
  static Map<String, dynamic> calculateFare({
    required double distanceKm,
    required String userType,
    required double baseFare,
    required double perKmRate,
  }) {
    double distanceFare = distanceKm * perKmRate;
    double subtotal = baseFare + distanceFare;

    Map<String, double> discountRates = {
      'student': 0.20,
      'pwd': 0.20,
      'senior': 0.20,
      'regular': 0.00,
    };

    double discountRate = discountRates[userType] ?? 0.0;
    double discountAmount = subtotal * discountRate;
    double totalFare = subtotal - discountAmount;

    return {
      'baseFare': baseFare,
      'distanceFare': distanceFare,
      'subtotal': subtotal,
      'discountRate': discountRate,
      'discountAmount': discountAmount,
      'totalFare': totalFare,
    };
  }

  /// Combined function: fetches live fare rates from Firestore, then
  /// calculates route and fare in one call.
  static Future<Map<String, dynamic>> calculateRouteAndFare({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    required String userType,
  }) async {
    // Fetch route and live rates in parallel
    final routeResultFuture = calculateRoute(
      pickupLat: pickupLat,
      pickupLng: pickupLng,
      dropoffLat: dropoffLat,
      dropoffLng: dropoffLng,
    );
    final ratesFuture = fetchFareRates();

    final routeResult = await routeResultFuture;
    final rates = await ratesFuture;

    if (!routeResult['success']) {
      return routeResult;
    }

    final fareResult = calculateFare(
      distanceKm: routeResult['distance'],
      userType: userType,
      baseFare: rates['baseFare']!,
      perKmRate: rates['perKmRate']!,
    );

    return {
      'success': true,
      'distance': routeResult['distance'],
      'duration': routeResult['duration'],
      'polyline': routeResult['polyline'],
      'fare': fareResult,
    };
  }

  /// Decode Valhalla polyline to list of coordinates
  static List<Map<String, double>> decodePolyline(String encoded) {
    List<Map<String, double>> points = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add({'lat': lat / 1e6, 'lng': lng / 1e6});
    }

    return points;
  }
}