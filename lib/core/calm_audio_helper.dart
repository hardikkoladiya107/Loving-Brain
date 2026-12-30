import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Shared helper for generating and caching local calming ambient WAV audio.
class CalmAudioHelper {
  CalmAudioHelper._();

  static File? _cachedFile;

  /// Ensures a cached ambient 432Hz WAV file exists in temporary storage.
  static Future<File> ensureCalmAudioFile() async {
    if (_cachedFile != null && _cachedFile!.existsSync()) {
      return _cachedFile!;
    }
    final Directory tempDir = await getTemporaryDirectory();
    final File file = File('${tempDir.path}/calm_guide_ambient.wav');
    if (!file.existsSync()) {
      final List<int> wavBytes = generateCalmWav();
      await file.writeAsBytes(wavBytes);
    }
    _cachedFile = file;
    return file;
  }

  /// Generates PCM 16-bit mono WAV bytes for a soft calming ambient tone.
  static List<int> generateCalmWav({
    int durationSeconds = 180,
    int sampleRate = 8000,
  }) {
    final int totalSamples = durationSeconds * sampleRate;
    const int numChannels = 1;
    const int bytesPerSample = 2;
    final int byteRate = sampleRate * numChannels * bytesPerSample;
    final int dataSize = totalSamples * bytesPerSample;
    final ByteData header = ByteData(44);

    header.setUint8(0, 0x52); // R
    header.setUint8(1, 0x49); // I
    header.setUint8(2, 0x46); // F
    header.setUint8(3, 0x46); // F
    header.setUint32(4, 36 + dataSize, Endian.little);
    header.setUint8(8, 0x57); // W
    header.setUint8(9, 0x41); // A
    header.setUint8(10, 0x56); // V
    header.setUint8(11, 0x45); // E

    header.setUint8(12, 0x66); // f
    header.setUint8(13, 0x6D); // m
    header.setUint8(14, 0x74); // t
    header.setUint8(15, 0x20); // space
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, numChannels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, numChannels * bytesPerSample, Endian.little);
    header.setUint16(34, bytesPerSample * 8, Endian.little);

    header.setUint8(36, 0x64); // d
    header.setUint8(37, 0x61); // a
    header.setUint8(38, 0x74); // t
    header.setUint8(39, 0x61); // a
    header.setUint32(40, dataSize, Endian.little);

    final Uint8List result = Uint8List(44 + dataSize);
    result.setRange(0, 44, header.buffer.asUint8List());

    final ByteData samplesData = ByteData.view(result.buffer, 44, dataSize);
    for (int i = 0; i < totalSamples; i++) {
      final double t = i / sampleRate;
      final double envelope = 0.5 * (1.0 + math.sin(2 * math.pi * 0.25 * t));
      final double sample = math.sin(2 * math.pi * 432.0 * t) * 0.25 * envelope;
      final int intSample = (sample * 32767).toInt().clamp(-32768, 32767);
      samplesData.setInt16(i * 2, intSample, Endian.little);
    }
    return result;
  }
}
