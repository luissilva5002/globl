import 'dart:io';
import 'package:exif/exif.dart';

class ExifService {
  static Future<Map<String, double>?> getGPSData(String filePath) async {
    try {
      final fileBytes = await File(filePath).readAsBytes();
      final data = await readExifFromBytes(fileBytes);

      // Check if the GPS latitude tag exists
      if (data.isEmpty || !data.containsKey('GPS GPSLatitude')) {
        return null;
      }

      final latValue = data['GPS GPSLatitude']!.values.toList();
      final latRef = data['GPS GPSLatitudeRef']?.printable ?? 'N';

      final lonValue = data['GPS GPSLongitude']!.values.toList();
      final lonRef = data['GPS GPSLongitudeRef']?.printable ?? 'E';

      double latitude = _convertToDecimal(latValue, latRef);
      double longitude = _convertToDecimal(lonValue, lonRef);

      // If the math resulted in NaN, reject the data
      if (latitude.isNaN || longitude.isNaN) {
        return null;
      }

      return {"latitude": latitude, "longitude": longitude};
    } catch (e) {
      print("EXIF Error: $e");
      return null;
    }
  }

  static double _convertToDecimal(List<dynamic> values, String ref) {
    if (values.length < 3) return double.nan;

    double degrees = _safeEvaluate(values[0]);
    double minutes = _safeEvaluate(values[1]);
    double seconds = _safeEvaluate(values[2]);

    if (degrees.isNaN || minutes.isNaN || seconds.isNaN) return double.nan;

    double decimal = degrees + (minutes / 60.0) + (seconds / 3600.0);

    if (ref == 'S' || ref == 'W') {
      decimal = -decimal;
    }

    return decimal;
  }

  // Safely extracts the double value from EXIF Ratio objects
  static double _safeEvaluate(dynamic value) {
    if (value is int) return value.toDouble();
    if (value is double) return value;

    try {
      // The exif package uses Ratio which has a numerator and denominator
      if (value.denominator == 0) return double.nan;
      return value.numerator / value.denominator;
    } catch (e) {
      return double.nan;
    }
  }
}