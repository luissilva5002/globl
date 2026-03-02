import 'package:flutter/material.dart';
import '../services/map_service.dart';
import 'camera_roll_screen.dart';
import '../services/exif_service.dart';
import '../services/database_service.dart';
import '../models/photo.dart';
import 'package:uuid/uuid.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Photo> photos = [];

  @override
  void initState() {
    super.initState();
    _loadSavedPhotos();
  }

  Future<void> _loadSavedPhotos() async {
    final savedPhotos = await DatabaseService.instance.getAllPhotos();
    setState(() {
      photos = savedPhotos;
    });
  }

  Future<void> _pickImage() async {
    // 1. CHANGED: Now expects a List of Strings back from CameraRollScreen
    final List<String>? selectedFilePaths = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CameraRollScreen()),
    );

    if (selectedFilePaths != null && selectedFilePaths.isNotEmpty) {
      // 2. Show a loading screen so the user knows it's working
      showDialog(
        context: context,
        barrierDismissible: false, // Prevent dismissing by tapping outside
        builder: (context) => AlertDialog(
          title: const Text("Syncing Photos"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text("Processing ${selectedFilePaths.length} photos..."),
              const SizedBox(height: 8),
              const Text(
                "Note: A 1-second delay is added per photo to comply with free OpenStreetMap server rules.",
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );

      // 3. Loop through every photo and process it
      int addedCount = 0;
      for (String path in selectedFilePaths) {
        bool success = await _processAndSavePhoto(path);

        if (success) {
          addedCount++;
          // CRITICAL: Wait 1 second before doing the next photo so OSM doesn't ban us
          await Future.delayed(const Duration(seconds: 1));
        }
      }

      // 4. Close the loading dialog when finished!
      Navigator.pop(context);

      // Optional: Show a quick summary of how many were successfully added
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Successfully added $addedCount photos with GPS data.")),
      );
    }
  }

  // Helper function to process individual photos
  // Returns true if successfully added, false if skipped (no GPS)
  Future<bool> _processAndSavePhoto(String filePath) async {
    print("DEBUG: Processing file: $filePath");

    final gpsData = await ExifService.getGPSData(filePath);

    // Silently skip photos with no GPS data instead of showing a popup
    if (gpsData == null) {
      print("DEBUG: Skipped photo due to missing GPS");
      return false;
    }

    final locationName = await MapService.getLocationName(
        gpsData['latitude']!,
        gpsData['longitude']!
    );

    final photo = Photo(
      id: Uuid().v4(),
      path: filePath,
      latitude: gpsData['latitude'],
      longitude: gpsData['longitude'],
      locationName: locationName ?? "Unknown Location",
    );

    await DatabaseService.instance.insertPhoto(photo);

    setState(() {
      photos.add(photo);
    });

    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Map App'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map),
            onPressed: () => Navigator.pushNamed(context, '/map'),
          ),
        ],
      ),
      body: photos.isEmpty
          ? const Center(child: Text("Tap the + button to add photos"))
          : ListView.builder(
        itemCount: photos.length,
        itemBuilder: (context, index) {
          final photo = photos[index];
          return ListTile(
            title: Text(photo.locationName ?? 'Photo ${index + 1}'),
            subtitle: Text('Lat: ${photo.latitude?.toStringAsFixed(4)}, Lng: ${photo.longitude?.toStringAsFixed(4)}'),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _pickImage,
        child: const Icon(Icons.add_photo_alternate),
      ),
    );
  }
}