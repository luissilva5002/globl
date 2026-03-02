import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'dart:io';

class CameraRollScreen extends StatefulWidget {
  @override
  _CameraRollScreenState createState() => _CameraRollScreenState();
}

class _CameraRollScreenState extends State<CameraRollScreen> {
  List<AssetEntity> _cameraPhotos = [];
  AssetPathEntity? _cameraAlbum;
  bool _isLoading = true;
  bool _isExtractingFiles = false; // Used when "Add All" is clicked
  int _currentPage = 0; // Keeps track of how many pages of 100 we loaded

  @override
  void initState() {
    super.initState();
    _initCameraFolder();
  }

  Future<void> _initCameraFolder() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (!ps.hasAccess) {
      setState(() => _isLoading = false);
      return;
    }

    List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: true,
    );

    for (var album in albums) {
      if (album.name == "Camera") {
        _cameraAlbum = album;
        break;
      }
    }

    if (_cameraAlbum != null) {
      await _loadMorePhotos();
    } else {
      setState(() => _isLoading = false);
    }
  }

  // Fetches the next 100 photos when the "+" button is pressed
  Future<void> _loadMorePhotos() async {
    if (_cameraAlbum == null) return;

    setState(() => _isLoading = true);

    final List<AssetEntity> newPhotos = await _cameraAlbum!.getAssetListPaged(
      page: _currentPage,
      size: 100,
    );

    setState(() {
      _cameraPhotos.addAll(newPhotos);
      _currentPage++;
      _isLoading = false;
    });
  }

  // The new Bulk Import Function
  Future<void> _addAllPhotosToMap() async {
    setState(() => _isExtractingFiles = true);

    List<String> rawFilePaths = [];

    // Extract the raw file path for every single photo on the screen
    for (var asset in _cameraPhotos) {
      File? rawFile = await asset.originFile;
      if (rawFile != null) {
        rawFilePaths.add(rawFile.path);
      }
    }

    // Return the entire list of paths back to the HomeScreen
    Navigator.pop(context, rawFilePaths);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Camera Roll (${_cameraPhotos.length})"),
        actions: [
          // The "+" button to load the next 100 photos
          IconButton(
            icon: Icon(Icons.add_circle_outline),
            tooltip: "Load more photos",
            onPressed: _isLoading ? null : _loadMorePhotos,
          ),
        ],
      ),
      // A large floating button to sync everything at once
      floatingActionButton: _cameraPhotos.isNotEmpty
          ? FloatingActionButton.extended(
        onPressed: _isExtractingFiles ? null : _addAllPhotosToMap,
        icon: _isExtractingFiles
            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white))
            : Icon(Icons.sync),
        label: Text(_isExtractingFiles ? "Extracting..." : "Add All to Map"),
      )
          : null,
      body: _isLoading && _cameraPhotos.isEmpty
          ? Center(child: CircularProgressIndicator())
          : _cameraPhotos.isEmpty
          ? Center(child: Text("No original camera photos found."))
          : GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemCount: _cameraPhotos.length,
        itemBuilder: (context, index) {
          final asset = _cameraPhotos[index];
          return AssetEntityImage(
            asset,
            isOriginal: false,
            thumbnailSize: ThumbnailSize.square(200),
            fit: BoxFit.cover,
          );
        },
      ),
    );
  }
}