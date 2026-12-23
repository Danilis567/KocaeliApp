import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Camera frames are decoded locally; scanned contents are never opened as URLs.
class KobisCameraView extends StatelessWidget {
  final ValueChanged<String> onRead;
  final bool useDeviceCamera;
  const KobisCameraView({
    super.key,
    required this.onRead,
    this.useDeviceCamera = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!useDeviceCamera) {
      return const ColoredBox(
        color: Color(0xFF253128),
        child: Center(
          child: Text(
            'Test kamera önizlemesi',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ),
      );
    }
    // With no explicit controller the plugin owns its lifecycle and releases
    // the camera when this widget is removed or the app goes into background.
    return MobileScanner(
      fit: BoxFit.cover,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final value = barcode.rawValue;
          if (value != null && value.trim().isNotEmpty) {
            onRead(value);
            break;
          }
        }
      },
      placeholderBuilder: (_) => const ColoredBox(
        color: Color(0xFF253128),
        child: Center(
          child: Text(
            'Kamera izni bekleniyor…',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
      ),
      errorBuilder: (_, exception) => ColoredBox(
        color: const Color(0xFF253128),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.videocam_off_outlined,
                color: Colors.white70,
                size: 28,
              ),
              const SizedBox(height: 12),
              Text(
                exception.errorCode == MobileScannerErrorCode.permissionDenied
                    ? 'Kamera izni verilmedi. Tarayıcı veya cihaz ayarlarından kameraya izin ver.'
                    : 'Kamera açılamadı. Kamerayı kontrol et veya kodu elle gir.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
