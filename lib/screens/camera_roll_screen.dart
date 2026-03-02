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
  PermissionState? _permissionState; // Track the current permission

  @override
  void initState() {
    super.initState();
    _loadCameraFolder();
  }

  Future<void> _loadCameraFolder() async {
    setState(() => _isLoading = true);

    // 1. Request/Check permission
    PermissionState ps = await PhotoManager.requestPermissionExtend();

    // If the user previously picked "Select Photos", this opens the system popup again
    // so they can add more photos to the "allowed" list.
    if (ps == PermissionState.limited) {
      await PhotoManager.presentLimited();
      // Re-check permission after they close the system popup
      ps = await PhotoManager.requestPermissionExtend();
    }

    if (!ps.hasAccess) {
      setState(() => _isLoading = false);
      return;
    }

    // 2. Fetch the albums
    List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: false,
    );

    AssetPathEntity? cameraAlbum;
    for (var album in albums) {
      // Look specifically for the Camera folder
      if (album.name == "Camera") {
        cameraAlbum = album;
        break;
      }
    }

    if (cameraAlbum != null) {
      // FIX: Use assetCountAsync with 'await' instead of assetCount
      final int totalCount = await cameraAlbum.assetCountAsync;

      final List<AssetEntity> photos = await cameraAlbum.getAssetListPaged(
        page: 0,
        size: totalCount, // This now gets EVERYTHING in that folder
      );

      setState(() {
        _cameraPhotos = photos;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }
  // =============================================================
  // THE MAGIC FIX: Re-opens the phone's native permission popup!
  // =============================================================
  Future<void> _openPhoneNativePicker() async {
    if (_permissionState == PermissionState.limited) {
      // This command forces the OS to show that exact native popup again!
      await PhotoManager.presentLimited();

      // Once you pick more photos and close the OS popup, reload the screen!
      await _loadCameraFolder();
    } else {
      // If you already gave "All Photos" permission previously, the OS won't show the popup.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("App already has access to all photos. They are in the grid below.")),
      );
    }
  }

  Future<void> _onPhotoSelected(AssetEntity asset) async {
    File? rawFile = await asset.originFile;

    if (rawFile != null) {
      Navigator.pop(context, rawFile.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Camera Roll"),
        actions: [
          // WE ADD A BUTTON HERE TO MANUALLY TRIGGER THE OS POPUP
          IconButton(
            icon: const Icon(Icons.add_photo_alternate),
            tooltip: "Select more photos from device",
            onPressed: _openPhoneNativePicker,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cameraPhotos.isEmpty
          ? Center(
        child: ElevatedButton(
          onPressed: _openPhoneNativePicker,
          child: const Text("Select Photos from Phone"),
        ),
      )
          : GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
              isOriginal: false,
              thumbnailSize: const ThumbnailSize.square(200),
              fit: BoxFit.cover,
            ),
          );
        },
      ),
    );
  }
}