import 'package:camera/camera.dart';
import 'package:gal/gal.dart';

class VideoService {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isRecording = false;

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  bool get isRecording => _isRecording;

  Future<void> initialize() async {
    if (_isInitialized) return;
    
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    _controller = CameraController(
      cameras.first,
      ResolutionPreset.high,
      enableAudio: true,
    );
    
    await _controller!.initialize();
    _isInitialized = true;
  }

  Future<void> startRecording() async {
    if (_controller == null || !_isInitialized) return;
    if (_isRecording) return;

    await _controller!.startVideoRecording();
    _isRecording = true;
  }

  Future<String?> stopAndSave() async {
    if (_controller == null || !_isRecording) return null;

    final XFile file = await _controller!.stopVideoRecording();
    _isRecording = false;

    // Automatic save to storage
    await Gal.putVideo(file.path);
    return file.path;
  }

  void dispose() {
    _controller?.dispose();
    _isInitialized = false;
    _isRecording = false;
  }
}
