import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path/path.dart' as p;
import 'package:image/image.dart' as img;
import 'package:flutter/foundation.dart'; // for compute

class PreviewScreen extends StatefulWidget {
  final String imagePath;
  final String targetDirectory;
  final bool isDocumentMode;

  const PreviewScreen({
    super.key,
    required this.imagePath,
    required this.targetDirectory,
    this.isDocumentMode = false,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late String _currentImagePath;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _currentImagePath = widget.imagePath;
    if (widget.isDocumentMode) {
      _applyDocumentFilter();
    }
  }

  Future<void> _applyDocumentFilter() async {
    setState(() => _isProcessing = true);
    try {
      final File originalFile = File(_currentImagePath);
      final bytes = await originalFile.readAsBytes();
      
      // Run image processing in a separate isolate to avoid blocking UI
      final processedBytes = await compute(_processImage, bytes);
      
      if (processedBytes != null) {
        final newPath = _currentImagePath.replaceAll('.jpg', '_filtered.jpg');
        final newFile = await File(newPath).writeAsBytes(processedBytes);
        setState(() {
          _currentImagePath = newFile.path;
        });
      }
    } catch (e) {
      debugPrint('Error applying filter: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Filter error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // Static function for compute
  static Uint8List? _processImage(Uint8List input) {
    try {
      final image = img.decodeImage(input);
      if (image == null) return null;

      // Simple document filter: Grayscale + Contrast
      var processedImage = img.grayscale(image);
      processedImage = img.adjustColor(processedImage, contrast: 1.5, brightness: 1.1); // Increase contrast

      return img.encodeJpg(processedImage);
    } catch (e) {
      debugPrint('Image processing error: $e');
      return null;
    }
  }

  Future<void> _cropImage() async {
    try {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: _currentImagePath,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: Colors.deepPurple,
            toolbarWidgetColor: Colors.white,
            statusBarColor: Colors.deepPurple,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
            // These settings ensure the UI doesn't hide behind system bars
            showCropGrid: true,
            hideBottomControls: false,
            aspectRatioPresets: [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9
            ],
          ),
          IOSUiSettings(
            title: 'Crop Image',
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() {
          _currentImagePath = croppedFile.path;
        });
      }
    } catch (e) {
      debugPrint('Crop error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Crop error: $e')),
        );
      }
    }
  }

  Future<void> _saveImage() async {
    try {
      final fileName = 'IMG_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savePath = p.join(widget.targetDirectory, fileName);
      
      await File(_currentImagePath).copy(savePath);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image saved successfully!')),
        );
        // Pop back to folder screen (pop twice: camera -> folder)
        Navigator.of(context).pop(); // Pop preview
        Navigator.of(context).pop(); // Pop camera
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.crop),
            onPressed: _isProcessing ? null : _cropImage,
            tooltip: 'Crop',
          ),
          IconButton(
            icon: const Icon(Icons.filter_b_and_w),
            onPressed: _isProcessing ? null : _applyDocumentFilter,
            tooltip: 'Apply Filter',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _isProcessing
                  ? const CircularProgressIndicator()
                  : Image.file(File(_currentImagePath), key: ValueKey(_currentImagePath)),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.black54,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('Discard', style: TextStyle(color: Colors.red)),
                ),
                ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _saveImage,
                  icon: const Icon(Icons.check),
                  label: const Text('Save'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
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
