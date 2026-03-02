import 'package:flutter/material.dart';
import '../services/map_service.dart';
import 'camera_roll_screen.dart';
import '../services/exif_service.dart';
import '../services/database_service.dart';
import '../models/photo.dart';
import 'package:uuid/uuid.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Photo> photos = [];

  @override
  void initState() {
    super.initState();
    _loadSavedPhotos(); // FIX 2: Load photos when the app starts
  }

  Future<void> _loadSavedPhotos() async {
    final savedPhotos = await DatabaseService.instance.getAllPhotos();
    setState(() {
      photos = savedPhotos;
    });
  }

  Future<void> _pickImage() async {
    final String? selectedFilePath = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CameraRollScreen()),
    );

    if (selectedFilePath != null) {
      print("DEBUG: Raw file received: $selectedFilePath");

      final gpsData = await ExifService.getGPSData(selectedFilePath);

      if (gpsData == null) {
        _showNoGpsDialog(); // Now this exists!
        return;
      }

      // FIX 3: Actually use the MapService to get the real-world address
      final locationName = await MapService.getLocationName(
          gpsData['latitude']!,
          gpsData['longitude']!
      );

      final photo = Photo(
        id: Uuid().v4(),
        path: selectedFilePath,
        latitude: gpsData['latitude'],
        longitude: gpsData['longitude'],
        locationName: locationName ?? "Unknown Location",
      );

      await DatabaseService.instance.insertPhoto(photo);

      setState(() {
        photos.add(photo);
      });
    }
  }

  // FIX 1: Added the missing dialog function
  void _showNoGpsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("No Location Data"),
        content: Text(
            "This photo does not contain GPS data. "
                "Make sure location tags are enabled in your camera settings."
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Photo Map App'),
        actions: [
          IconButton(
            icon: Icon(Icons.map),
            onPressed: () => Navigator.pushNamed(context, '/map'),
          ),
        ],
      ),
      body: photos.isEmpty
          ? Center(child: Text("Tap the + button to add a photo"))
          : ListView.builder(
        itemCount: photos.length,
        itemBuilder: (context, index) {
          final photo = photos[index];
          return ListTile(
            // Display the actual location name if we have it
            title: Text(photo.locationName ?? 'Photo ${index + 1}'),
            subtitle: Text('Lat: ${photo.latitude?.toStringAsFixed(4)}, Lng: ${photo.longitude?.toStringAsFixed(4)}'),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _pickImage,
        child: Icon(Icons.add_photo_alternate),
      ),
    );
  }
}