class Photo {
  final String id;
  final String path;
  final double? latitude;
  final double? longitude;
  final String? locationName;

  Photo({
    required this.id,
    required this.path,
    this.latitude,
    this.longitude,
    this.locationName,
  });
}
