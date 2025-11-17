import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'home_page.dart';

class Scanner extends StatefulWidget {
  const Scanner({Key? key}) : super(key: key);

  @override
  _ScannerState createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  File? _originalImage;
  File? _processedImage;
  File? _croppedImage;
  bool _isProcessing = false;
  bool _showCropper = false;
  bool _showCamera = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.high,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    try {
      final XFile picture = await _cameraController!.takePicture();
      setState(() {
        _originalImage = File(picture.path);
        _processedImage = null;
        _croppedImage = null;
        _showCropper = false;
        _showCamera = false;
      });
      _processImage();
    } catch (e) {
      print('Error taking picture: $e');
    }
  }

  Future<void> _processImage() async {
    if (_originalImage == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Read the image file
      final imageBytes = await _originalImage!.readAsBytes();
      img.Image? image = img.decodeImage(imageBytes);

      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Apply professional document processing
      img.Image processedImage = _applyDocumentFilter(image);

      // Advanced auto-crop based on document detection
      var documentBounds = _detectDocumentBounds(processedImage);

      // Crop to detected document area
      img.Image croppedImage = img.copyCrop(
        processedImage,
        x: documentBounds['x']!,
        y: documentBounds['y']!,
        width: documentBounds['width']!,
        height: documentBounds['height']!,
      );

      // Apply final contrast enhancement
      croppedImage = _enhanceContrast(croppedImage);

      // Save the processed image
      final directory = await getTemporaryDirectory();
      final outputPath = '${directory.path}/processed_${DateTime.now().millisecondsSinceEpoch}.png';
      File(outputPath).writeAsBytesSync(img.encodePng(croppedImage));

      setState(() {
        _processedImage = File(outputPath);
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error processing image: $e')),
      );
    }
  }

  // Professional document filter with high contrast B&W
  img.Image _applyDocumentFilter(img.Image image) {
    // Convert to grayscale first
    img.Image grayImage = img.grayscale(image);

    // Apply adaptive thresholding for better text contrast
    img.Image processedImage = _adaptiveThreshold(grayImage);

    return processedImage;
  }

  // Adaptive thresholding for better black and white contrast
  img.Image _adaptiveThreshold(img.Image image) {
    final result = img.Image(width: image.width, height: image.height);
    final windowSize = 15; // Size of the local neighborhood
    final c = 10; // Constant subtracted from mean

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        // Calculate local mean
        int sum = 0;
        int count = 0;

        for (int dy = -windowSize ~/ 2; dy <= windowSize ~/ 2; dy++) {
          for (int dx = -windowSize ~/ 2; dx <= windowSize ~/ 2; dx++) {
            int nx = x + dx;
            int ny = y + dy;

            if (nx >= 0 && nx < image.width && ny >= 0 && ny < image.height) {
              sum += image.getPixel(nx, ny).r.toInt();
              count++;
            }
          }
        }

        int localMean = sum ~/ count;
        int pixelValue = image.getPixel(x, y).r.toInt();

        // Apply threshold
        int newValue = pixelValue > (localMean - c) ? 255 : 0;
        result.setPixel(x, y, img.ColorRgb8(newValue, newValue, newValue));
      }
    }

    return result;
  }

  // Enhanced contrast for final output
  img.Image _enhanceContrast(img.Image image) {
    const double contrast = 1.5;
    const int brightness = 10;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        int r = ((pixel.r - 128) * contrast + 128 + brightness).clamp(0, 255).toInt();
        int g = ((pixel.g - 128) * contrast + 128 + brightness).clamp(0, 255).toInt();
        int b = ((pixel.b - 128) * contrast + 128 + brightness).clamp(0, 255).toInt();

        image.setPixel(x, y, img.ColorRgb8(r, g, b));
      }
    }

    return image;
  }

  // Advanced document bounds detection
  Map<String, int> _detectDocumentBounds(img.Image image) {
    // Edge detection using Sobel operator
    img.Image edgeImage = _sobelEdgeDetection(image);

    // Find contours and detect rectangular shapes
    var bounds = _findLargestRectangle(edgeImage);

    // If no good rectangle found, use intelligent fallback
    if (bounds['confidence']! < 0.5) {
      bounds = _fallbackCrop(image);
    }

    return bounds;
  }

  // Sobel edge detection for better edge detection
  img.Image _sobelEdgeDetection(img.Image image) {
    final result = img.Image(width: image.width, height: image.height);

    // Sobel kernels
    final sobelX = [
      [-1, 0, 1],
      [-2, 0, 2],
      [-1, 0, 1]
    ];

    final sobelY = [
      [-1, -2, -1],
      [0, 0, 0],
      [1, 2, 1]
    ];

    for (int y = 1; y < image.height - 1; y++) {
      for (int x = 1; x < image.width - 1; x++) {
        double gx = 0, gy = 0;

        for (int ky = -1; ky <= 1; ky++) {
          for (int kx = -1; kx <= 1; kx++) {
            int pixelValue = image.getPixel(x + kx, y + ky).r.toInt();
            gx += pixelValue * sobelX[ky + 1][kx + 1];
            gy += pixelValue * sobelY[ky + 1][kx + 1];
          }
        }

        int magnitude = math.sqrt(gx * gx + gy * gy).toInt().clamp(0, 255);
        result.setPixel(x, y, img.ColorRgb8(magnitude, magnitude, magnitude));
      }
    }

    return result;
  }

  // Find largest rectangle (simplified version)
  Map<String, int> _findLargestRectangle(img.Image image) {
    // This is a simplified rectangle detection
    // In production, you'd want to use more sophisticated algorithms like Hough Transform

    List<List<int>> edgePoints = [];

    // Find edge points
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        if (image.getPixel(x, y).r > 100) { // Edge threshold
          edgePoints.add([x, y]);
        }
      }
    }

    if (edgePoints.isEmpty) {
      return _fallbackCrop(image);
    }

    // Find bounding box of edge points
    int minX = edgePoints.map((p) => p[0]).reduce(math.min);
    int maxX = edgePoints.map((p) => p[0]).reduce(math.max);
    int minY = edgePoints.map((p) => p[1]).reduce(math.min);
    int maxY = edgePoints.map((p) => p[1]).reduce(math.max);

    // Add some padding and ensure reasonable bounds
    int padding = math.min(image.width, image.height) ~/ 20;
    minX = math.max(0, minX - padding);
    minY = math.max(0, minY - padding);
    maxX = math.min(image.width, maxX + padding);
    maxY = math.min(image.height, maxY + padding);

    int width = maxX - minX;
    int height = maxY - minY;

    // Check if detected rectangle is reasonable
    double aspectRatio = width / height;
    double areaRatio = (width * height) / (image.width * image.height);

    double confidence = 0.0;
    if (aspectRatio > 0.5 && aspectRatio < 2.0 && areaRatio > 0.3 && areaRatio < 0.9) {
      confidence = 0.8;
    } else {
      confidence = 0.3;
    }

    return {
      'x': minX,
      'y': minY,
      'width': width,
      'height': height,
      'confidence': (confidence * 100).toInt(),
    };
  }

  // Intelligent fallback cropping
  Map<String, int> _fallbackCrop(img.Image image) {
    // Use text density analysis for better cropping
    List<int> rowDensity = List.filled(image.height, 0);
    List<int> colDensity = List.filled(image.width, 0);

    // Calculate density of dark pixels (potential text)
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        if (image.getPixel(x, y).r < 128) { // Dark pixel
          rowDensity[y]++;
          colDensity[x]++;
        }
      }
    }

    // Find text boundaries
    int topBound = _findFirstSignificantIndex(rowDensity, true);
    int bottomBound = _findFirstSignificantIndex(rowDensity, false);
    int leftBound = _findFirstSignificantIndex(colDensity, true);
    int rightBound = _findFirstSignificantIndex(colDensity, false);

    // Add padding
    int padding = math.min(image.width, image.height) ~/ 30;
    topBound = math.max(0, topBound - padding);
    leftBound = math.max(0, leftBound - padding);
    bottomBound = math.min(image.height, bottomBound + padding);
    rightBound = math.min(image.width, rightBound + padding);

    return {
      'x': leftBound,
      'y': topBound,
      'width': rightBound - leftBound,
      'height': bottomBound - topBound,
      'confidence': 60,
    };
  }

  int _findFirstSignificantIndex(List<int> density, bool fromStart) {
    int threshold = density.reduce(math.max) ~/ 10; // 10% of max density

    if (fromStart) {
      for (int i = 0; i < density.length; i++) {
        if (density[i] > threshold) return i;
      }
      return 0;
    } else {
      for (int i = density.length - 1; i >= 0; i--) {
        if (density[i] > threshold) return i;
      }
      return density.length - 1;
    }
  }

  void _showManualCropper() {
    if (_processedImage != null) {
      setState(() {
        _showCropper = true;
      });
    }
  }

  void _onCropComplete(File croppedImage) {
    setState(() {
      _croppedImage = croppedImage;
      _showCropper = false;
    });
  }

  Future<void> _saveImage() async {
    File? imageToSave = _croppedImage ?? _processedImage;
    if (imageToSave == null) return;

    try {
      // Request storage permission if needed
      if (Platform.isAndroid || Platform.isIOS) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Storage permission denied')),
            );
          }
          return;
        }
      }

      // Get the appropriate directory
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      } else {
        directory = await getDownloadsDirectory();
      }

      if (directory == null) {
        throw Exception('Could not access downloads directory');
      }

      // Ensure directory exists
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      // Create the file name and save the image
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'Scanned_$timestamp.png';
      await imageToSave.copy('${directory.path}/$fileName');

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Document saved to ${directory.path}/$fileName'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save document: ${e.toString()}'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openCamera() {
    setState(() {
      _showCamera = true;
      _originalImage = null;
      _processedImage = null;
      _croppedImage = null;
    });
  }

  void _retakePhoto() {
    setState(() {
      _showCamera = true;
      _originalImage = null;
      _processedImage = null;
      _croppedImage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showCropper && _processedImage != null) {
      return ManualCropper(
        imageFile: _processedImage!,
        onCropComplete: _onCropComplete,
        onCancel: () => setState(() => _showCropper = false),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Professional Scanner'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomePage()),
          ),
        ),
      ),
      body: _buildBody(),
      floatingActionButton: _buildFloatingActionButtons(),
    );
  }

  Widget _buildBody() {
    if (_showCamera && _cameraController != null && _cameraController!.value.isInitialized) {
      return Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CameraPreview(_cameraController!),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            child: Text(
              '',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      );
    }

    if (_isProcessing) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo[700]!),
            ),
            const SizedBox(height: 16),
            Text(
              'Processing document...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (_croppedImage != null || _processedImage != null) {
      File displayImage = _croppedImage ?? _processedImage!;
      return Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InteractiveViewer(
                    child: Image.file(
                      displayImage,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _croppedImage != null ? '' : '',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.document_scanner_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 24),
          Text(
            'Professional Document Scanner',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tap the camera button to start scanning',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingActionButtons() {
    List<Widget> buttons = [];

    // Save button (only show when image is processed)
    if (_croppedImage != null || _processedImage != null) {
      buttons.add(
        FloatingActionButton.extended(
          heroTag: 'save',
          onPressed: _saveImage,
          icon: const Icon(Icons.save),
          label: const Text('Save'),
          backgroundColor: Colors.green[600],
        ),
      );
      buttons.add(const SizedBox(height: 12));
    }

    // Crop button (only show when processed image exists and not manually cropped yet)
    if (_processedImage != null && _croppedImage == null) {
      buttons.add(
        FloatingActionButton.extended(
          heroTag: 'crop',
          onPressed: _showManualCropper,
          icon: const Icon(Icons.crop),
          label: const Text('Crop'),
          backgroundColor: Colors.orange[600],
        ),
      );
      buttons.add(const SizedBox(height: 12));
    }

    // Retake button (only show when image exists)
    if (_originalImage != null) {
      buttons.add(
        FloatingActionButton.extended(
          heroTag: 'retake',
          onPressed: _retakePhoto,
          icon: const Icon(Icons.refresh),
          label: const Text('Retake'),
          backgroundColor: Colors.blue[600],
        ),
      );
      buttons.add(const SizedBox(height: 12));
    }

    // Camera button (main action)
    buttons.add(
      FloatingActionButton.extended(
        heroTag: 'camera',
        onPressed: _showCamera ? _takePicture : _openCamera,
        icon: Icon(_showCamera ? Icons.camera : Icons.camera_alt),
        label: Text(_showCamera ? 'Capture' : 'Scan'),
        backgroundColor: Colors.indigo[700],
        foregroundColor: Colors.white,
      ),
    );

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: buttons,
    );
  }
}

class ManualCropper extends StatefulWidget {
  final File imageFile;
  final Function(File) onCropComplete;
  final VoidCallback onCancel;

  const ManualCropper({
    Key? key,
    required this.imageFile,
    required this.onCropComplete,
    required this.onCancel,
  }) : super(key: key);

  @override
  _ManualCropperState createState() => _ManualCropperState();
}

class _ManualCropperState extends State<ManualCropper> {
  late Rect _cropRect;
  late Size _imageSize;
  img.Image? _image;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    try {
      final imageBytes = await widget.imageFile.readAsBytes();
      _image = img.decodeImage(imageBytes);

      if (_image != null) {
        _imageSize = Size(_image!.width.toDouble(), _image!.height.toDouble());
        // Initialize crop rect to cover 80% of the image centered
        final padding = 0.1;
        _cropRect = Rect.fromLTWH(
          _imageSize.width * padding,
          _imageSize.height * padding,
          _imageSize.width * (1 - 2 * padding),
          _imageSize.height * (1 - 2 * padding),
        );
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading image: $e');
      widget.onCancel();
    }
  }

  Future<void> _cropAndSave() async {
    if (_image == null) return;

    try {
      // Crop the image based on the crop rectangle
      final croppedImage = img.copyCrop(
        _image!,
        x: _cropRect.left.toInt(),
        y: _cropRect.top.toInt(),
        width: _cropRect.width.toInt(),
        height: _cropRect.height.toInt(),
      );

      // Save the cropped image
      final directory = await getTemporaryDirectory();
      final outputPath = '${directory.path}/manually_cropped_${DateTime.now().millisecondsSinceEpoch}.png';
      File(outputPath).writeAsBytesSync(img.encodePng(croppedImage));

      widget.onCropComplete(File(outputPath));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error cropping image: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Manual Crop'),
          backgroundColor: Colors.indigo[700],
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Adjust Crop Area'),
        backgroundColor: Colors.indigo[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _cropAndSave,
          ),
        ],
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onCancel,
        ),
      ),
      body: Center(
        child: CropWidget(
          imageFile: widget.imageFile,
          imageSize: _imageSize,
          initialCropRect: _cropRect,
          onCropRectChanged: (rect) {
            _cropRect = rect;
          },
        ),
      ),
    );
  }
}

class CropWidget extends StatefulWidget {
  final File imageFile;
  final Size imageSize;
  final Rect initialCropRect;
  final Function(Rect) onCropRectChanged;

  const CropWidget({
    Key? key,
    required this.imageFile,
    required this.imageSize,
    required this.initialCropRect,
    required this.onCropRectChanged,
  }) : super(key: key);

  @override
  _CropWidgetState createState() => _CropWidgetState();
}

class _CropWidgetState extends State<CropWidget> {
  late Rect _cropRect;
  late double _scale;
  late Size _displaySize;

  @override
  void initState() {
    super.initState();
    _cropRect = widget.initialCropRect;
  }

  void _updateCropRect(Rect newRect) {
    // Ensure the crop rect stays within image bounds
    final clampedRect = Rect.fromLTWH(
      newRect.left.clamp(0.0, widget.imageSize.width - 10),
      newRect.top.clamp(0.0, widget.imageSize.height - 10),
      newRect.width.clamp(10.0, widget.imageSize.width - newRect.left),
      newRect.height.clamp(10.0, widget.imageSize.height - newRect.top),
    );

    setState(() {
      _cropRect = clampedRect;
    });
    widget.onCropRectChanged(_cropRect);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate scale to fit image in available space
        final scaleX = constraints.maxWidth / widget.imageSize.width;
        final scaleY = constraints.maxHeight / widget.imageSize.height;
        _scale = scaleX < scaleY ? scaleX : scaleY;

        _displaySize = Size(
          widget.imageSize.width * _scale,
          widget.imageSize.height * _scale,
        );

        return Stack(
          children: [
            // Image
            Center(
              child: Image.file(
                widget.imageFile,
                width: _displaySize.width,
                height: _displaySize.height,
                fit: BoxFit.contain,
              ),
            ),
            // Crop overlay
            Center(
              child: SizedBox(
                width: _displaySize.width,
                height: _displaySize.height,
                child: CustomPaint(
                  painter: CropOverlayPainter(
                    cropRect: Rect.fromLTWH(
                      _cropRect.left * _scale,
                      _cropRect.top * _scale,
                      _cropRect.width * _scale,
                      _cropRect.height * _scale,
                    ),
                    imageSize: _displaySize,
                  ),
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      final localPosition = details.localPosition;
                      final imageLeft = 0.0;
                      final imageTop = 0.0;

                      // Convert screen coordinates to image coordinates
                      final imageX = (localPosition.dx - imageLeft) / _scale;
                      final imageY = (localPosition.dy - imageTop) / _scale;

                      // Determine which part of the crop rect is being dragged
                      final cropRectScaled = Rect.fromLTWH(
                        _cropRect.left * _scale,
                        _cropRect.top * _scale,
                        _cropRect.width * _scale,
                        _cropRect.height * _scale,
                      );

                      final handleSize = 20.0;
                      final isNearLeftEdge = (localPosition.dx - cropRectScaled.left).abs() < handleSize;
                      final isNearRightEdge = (localPosition.dx - cropRectScaled.right).abs() < handleSize;
                      final isNearTopEdge = (localPosition.dy - cropRectScaled.top).abs() < handleSize;
                      final isNearBottomEdge = (localPosition.dy - cropRectScaled.bottom).abs() < handleSize;

                      Rect newRect = _cropRect;

                      if (isNearLeftEdge && isNearTopEdge) {
                        // Top-left corner
                        newRect = Rect.fromLTRB(imageX, imageY, _cropRect.right, _cropRect.bottom);
                      } else if (isNearRightEdge && isNearTopEdge) {
                        // Top-right corner
                        newRect = Rect.fromLTRB(_cropRect.left, imageY, imageX, _cropRect.bottom);
                      } else if (isNearLeftEdge && isNearBottomEdge) {
                        // Bottom-left corner
                        newRect = Rect.fromLTRB(imageX, _cropRect.top, _cropRect.right, imageY);
                      } else if (isNearRightEdge && isNearBottomEdge) {
                        // Bottom-right corner
                        newRect = Rect.fromLTRB(_cropRect.left, _cropRect.top, imageX, imageY);
                      } else if (isNearLeftEdge) {
                        // Left edge
                        newRect = Rect.fromLTRB(imageX, _cropRect.top, _cropRect.right, _cropRect.bottom);
                      } else if (isNearRightEdge) {
                        // Right edge
                        newRect = Rect.fromLTRB(_cropRect.left, _cropRect.top, imageX, _cropRect.bottom);
                      } else if (isNearTopEdge) {
                        // Top edge
                        newRect = Rect.fromLTRB(_cropRect.left, imageY, _cropRect.right, _cropRect.bottom);
                      } else if (isNearBottomEdge) {
                        // Bottom edge
                        newRect = Rect.fromLTRB(_cropRect.left, _cropRect.top, _cropRect.right, imageY);
                      } else if (cropRectScaled.contains(localPosition)) {
                        // Move entire rect
                        final deltaX = details.delta.dx / _scale;
                        final deltaY = details.delta.dy / _scale;
                        newRect = _cropRect.translate(deltaX, deltaY);
                      }

                      _updateCropRect(newRect);
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class CropOverlayPainter extends CustomPainter {
  final Rect cropRect;
  final Size imageSize;

  CropOverlayPainter({
    required this.cropRect,
    required this.imageSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    final cropPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final handlePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Draw dark overlay outside crop area
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(cropRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);

    // Draw crop rectangle border
    canvas.drawRect(cropRect, cropPaint);

    // Draw corner handles
    final handleSize = 8.0;
    final handles = [
      Offset(cropRect.left, cropRect.top),
      Offset(cropRect.right, cropRect.top),
      Offset(cropRect.left, cropRect.bottom),
      Offset(cropRect.right, cropRect.bottom),
    ];

    for (final handle in handles) {
      canvas.drawCircle(handle, handleSize, handlePaint);
    }

    // Draw edge handles
    final edgeHandles = [
      Offset(cropRect.center.dx, cropRect.top),
      Offset(cropRect.center.dx, cropRect.bottom),
      Offset(cropRect.left, cropRect.center.dy),
      Offset(cropRect.right, cropRect.center.dy),
    ];

    for (final handle in edgeHandles) {
      canvas.drawCircle(handle, handleSize * 0.7, handlePaint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}