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
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCameraFolder();
  }

  Future<void> _loadCameraFolder() async {
    // 1. Request permission to access the raw photo database
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (!ps.hasAccess) {
      setState(() => _isLoading = false);
      return;
    }

    // 2. Get all photo albums on the device
    List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
    );

    // 3. Find the "Camera" folder (usually called "Camera" or "Recent")
    AssetPathEntity? cameraAlbum;
    for (var album in albums) {
      if (album.name == "Camera" || album.name == "Recent") {
        cameraAlbum = album;
        break;
      }
    }

    if (cameraAlbum != null) {
      // 4. Fetch the last 100 photos from the Camera folder
      final List<AssetEntity> photos = await cameraAlbum.getAssetListPaged(
        page: 0,
        size: 100,
      );
      setState(() {
        _cameraPhotos = photos;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _onPhotoSelected(AssetEntity asset) async {
    // 5. CRITICAL STEP: Request the 'originFile' to bypass gallery stripping!
    File? rawFile = await asset.originFile;

    if (rawFile != null) {
      // Return the raw file path back to your HomeScreen
      Navigator.pop(context, rawFile.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Camera Roll")),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemCount: _cameraPhotos.length,
        itemBuilder: (context, index) {
          final asset = _cameraPhotos[index];
          return GestureDetector(
            onTap: () => _onPhotoSelected(asset),
            child: AssetEntityImage(
              asset,
              isOriginal: false, // Load small thumbnail for UI speed
              thumbnailSize: ThumbnailSize.square(200),
              fit: BoxFit.cover,
            ),
          );
        },
      ),
    );
  }
}