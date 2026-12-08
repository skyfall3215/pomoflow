import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomoflow/platform/alarm_sound_service.dart';

void main() {
  group('calm_chime.wav asset', () {
    test('exists with valid 16-bit mono 44.1kHz RIFF/WAVE header and non-zero samples', () {
      final file = File('assets/sounds/calm_chime.wav');
      expect(file.existsSync(), isTrue, reason: 'assets/sounds/calm_chime.wav must exist');

      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(44), reason: 'WAV file must have header and PCM data');

      // Validate RIFF / WAVE / fmt  / data chunks
      final riff = String.fromCharCodes(bytes.sublist(0, 4));
      final wave = String.fromCharCodes(bytes.sublist(8, 12));
      final fmt = String.fromCharCodes(bytes.sublist(12, 16));
      expect(riff, equals('RIFF'));
      expect(wave, equals('WAVE'));
      expect(fmt, equals('fmt '));

      final data = ByteData.sublistView(bytes);
      final audioFormat = data.getUint16(20, Endian.little);
      final numChannels = data.getUint16(22, Endian.little);
      final sampleRate = data.getUint32(24, Endian.little);
      final bitsPerSample = data.getUint16(34, Endian.little);

      expect(audioFormat, equals(1), reason: 'Must be uncompressed PCM');
      expect(numChannels, equals(1), reason: 'Expected mono WAV');
      expect(sampleRate, equals(44100), reason: 'Expected 44100 Hz sample rate');
      expect(bitsPerSample, equals(16), reason: 'Expected 16-bit PCM');

      // Locate 'data' chunk and verify non-zero gentle samples
      var offset = 12;
      int? dataOffset;
      int dataSize = 0;
      while (offset + 8 <= bytes.length) {
        final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
        final chunkSize = data.getUint32(offset + 4, Endian.little);
        if (chunkId == 'data') {
          dataOffset = offset + 8;
          dataSize = chunkSize;
          break;
        }
        offset += 8 + chunkSize;
      }

      expect(dataOffset, isNotNull, reason: 'WAV must contain a data chunk');
      expect(dataSize, greaterThan(44100 * 2), reason: 'Chime should be > 1 second long');

      var nonZeroSamples = 0;
      var peakAbs = 0;
      final sampleCount = dataSize ~/ 2;
      for (var i = 0; i < sampleCount; i++) {
        final sample = data.getInt16(dataOffset! + i * 2, Endian.little);
        final absVal = sample.abs();
        if (absVal > 0) nonZeroSamples++;
        if (absVal > peakAbs) peakAbs = absVal;
      }

      expect(nonZeroSamples, greaterThan(10000), reason: 'WAV must contain real audible samples');
      // Peak should be audible yet gentle (around 0.45 * 32767 ~= 14745)
      expect(peakAbs, greaterThan(5000));
      expect(peakAbs, lessThan(25000));
    });
  });

  group('AlarmSoundService', () {
    test('NoopAlarmSoundService completes playChime and dispose cleanly', () async {
      const AlarmSoundService service = NoopAlarmSoundService();
      await expectLater(service.playChime(), completes);
      await expectLater(service.dispose(), completes);
    });

    test('AudioPlayersAlarmSoundService handles factory errors and dispose gracefully', () async {
      final service = AudioPlayersAlarmSoundService(
        playerFactory: () => throw StateError('No audio device'),
      );
      await expectLater(service.playChime(), completes);
      await expectLater(service.dispose(), completes);
    });
  });
}
