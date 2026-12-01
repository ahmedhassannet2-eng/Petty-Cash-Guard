import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../utils/qr_image_decoder.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  CameraController? _controller;
  bool _isInitializing = true;
  String? _errorMessage;
  bool _flashOn = false;
  bool _isProcessingFrame = false;
  bool _found = false;
  DateTime _lastScanTime = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'لم يتم العثور على كاميرا في هذا الجهاز.';
        });
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final ctrl = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }

      _controller = ctrl;
      setState(() => _isInitializing = false);

      await ctrl.startImageStream((CameraImage image) {
        if (_found || _isProcessingFrame) return;
        final now = DateTime.now();
        if (now.difference(_lastScanTime).inMilliseconds < 320) return;
        _lastScanTime = now;
        _isProcessingFrame = true;

        try {
          if (image.planes.isNotEmpty) {
            final yPlane = image.planes[0];
            final qrText = QrImageDecoder.decodeFromYPlane(
              yBytes: yPlane.bytes,
              width: image.width,
              height: image.height,
              bytesPerRow: yPlane.bytesPerRow,
            );
            if (qrText != null && qrText.isNotEmpty && !_found) {
              _found = true;
              _finishWithQr(qrText);
            }
          }
        } finally {
          _isProcessingFrame = false;
        }
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      String friendly = 'تعذّر تشغيل الكاميرا (${e.code}).';
      if (e.code == 'CameraAccessDenied' ||
          e.code == 'CameraAccessDeniedWithoutPrompt') {
        friendly =
            'تم رفض إذن الكاميرا. يرجى السماح للتطبيق بالوصول للكاميرا من إعدادات الهاتف.';
      }
      setState(() {
        _isInitializing = false;
        _errorMessage = friendly;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'حدث خطأ أثناء فتح الكاميرا: $e';
      });
    }
  }

  Future<void> _finishWithQr(String rawQr) async {
    try {
      await _controller?.stopImageStream();
    } catch (_) {}
    if (mounted) {
      Navigator.pop(context, {'hasQr': true, 'rawQr': rawQr});
    }
  }

  Future<void> _captureWithoutQr() async {
    if (_found) return;
    _found = true;
    String? savedPath;
    try {
      if (_controller != null && _controller!.value.isInitialized) {
        if (_controller!.value.isStreamingImages) {
          await _controller!.stopImageStream();
        }
        final pic = await _controller!.takePicture();
        savedPath = pic.path;
      }
    } catch (_) {}
    if (mounted) {
      Navigator.pop(context, {'hasQr': false, 'imagePath': savedPath});
    }
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      final next = !_flashOn;
      await _controller!.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      setState(() => _flashOn = next);
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B365D),
        foregroundColor: Colors.white,
        title: const Text('مسح QR الفاتورة'),
        actions: [
          IconButton(
            onPressed: _toggleFlash,
            icon: Icon(_flashOn ? Icons.flash_on : Icons.flash_off),
            tooltip: 'الفلاش',
          ),
        ],
      ),
      body: _isInitializing
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 12),
                  Text('جاري تشغيل الكاميرا...',
                      style: TextStyle(color: Colors.white)),
                ],
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.videocam_off,
                            color: Colors.redAccent, size: 56),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 15),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _initCamera,
                          icon: const Icon(Icons.refresh),
                          label: const Text('إعادة المحاولة'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () =>
                              Navigator.pop(context, {'hasQr': false}),
                          child: const Text('إدخال الفاتورة يدوياً بدون QR',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(_controller!),
                    Center(
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          border:
                              Border.all(color: Colors.greenAccent, width: 3),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 24,
                      left: 16,
                      right: 16,
                      child: Text(
                        'وجّه الكاميرا نحو مربع الـ QR في الفاتورة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          backgroundColor: Colors.black54,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 28,
                      left: 20,
                      right: 20,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _captureWithoutQr,
                        icon: const Icon(Icons.warning_amber_rounded),
                        label: const Text(
                            'التقاط فاتورة بدون QR (علامة حمراء)'),
                      ),
                    ),
                  ],
                ),
    );
  }
}
