import 'dart:math';
import 'dart:typed_data';

import 'package:fftea/fftea.dart';
import 'package:dart_numerics/dart_numerics.dart' as numerics;

class Generator {
  // We could be fancy and try to use as short a filter as possible for the frequency we get, but in
  // practice most devices will have drivers running at 48kHz and some 96kHz so we'd only save one
  // power of two. 2^18 seems to produce reasonable quality of noise. We could use a bit longer
  // buffer, the tradeoff is the fft that is O(N log N). With longer buffers, we'd also need to
  // regenerate the buffer if beta is changed.
  static const length = 1 << 18;
  static const halfLength = length ~/ 2;
  static const twoPi = pi * 2;

  int _offset = 0;
  bool _refillBuffers = true;

  final fft = FFT(length);

  final _spectrum = Float64List(halfLength);
  final List<Float64List> _buffers;
  final List<Float64x2List> _complexBuffers;

  static final random = Random();

  Generator(final int audioFrequency, final int channels, final double beta)
    : _buffers = List.generate(channels, (i) => Float64List(length)),
      _complexBuffers = List.generate(channels, (i) => _generateAngleNoise()) {
    updateSpectrum(audioFrequency, beta);
  }

  void updateSpectrum(final int audioFrequency, final double beta) {
    // _spectrum does not include the stationary element
    _spectrum.setAll(
      0,
      Iterable.generate(_spectrum.length, (i) {
        final f = fft.frequency(i + 1, audioFrequency.toDouble());
        // Exclude inaudible frequencies here, or they will dominate the generated signal and make
        // it impossible to get the volume right.
        return f < 20 ? 0.0 : 1.0 / pow(f, beta);
      }),
    );

    _refillBuffers = true;
  }

  static Float64x2List _generateAngleNoise() {
    final res = Float64x2List(halfLength);

    for (var i = 0; i < halfLength; i++) {
      final angle = random.nextDouble() * twoPi;
      res[i] = Float64x2(sin(angle), cos(angle));
    }

    return res;
  }

  void _fill(final List<Float64List> buffers) {
    final fftInOut = Float64x2List(length);

    for (final (index, input) in _complexBuffers.indexed) {
      final output = buffers[index];

      fftInOut[0] = Float64x2.zero();
      for (var i = 1; i <= halfLength; i++) {
        final val = input[i - 1].scale(_spectrum[i - 1]);
        fftInOut[i] = val;
        fftInOut[length - i] = val.withY(-val.y);
      }

      fft.inPlaceFft(fftInOut);
      var peak = numerics.epsilon;
      for (final a in fftInOut) {
        peak = max(peak, a.x.abs());
      }

      // Aim for peaks around 0.3, which would correspond to roughly -10dB (many apps recommend
      //-14LUFS, but loudness seems to not make as much sense for noise so this is a start)
      final scale = 0.3 / peak;
      output[0] = fftInOut[0].x * scale;
      for (int i = 1; i < length; i++) {
        output[i] = fftInOut[length - i].x * scale;
      }
    }
  }

  Uint8List generate(final int maxSamples) {
    final channels = _buffers.length;

    final samples = List<double>.generate(channels * maxSamples, (i) {
      if (i % channels == 0) {
        _offset++;

        if (_offset >= length) {
          _offset = 0;
        }

        if (_refillBuffers) {
          _fill(_buffers);
          _refillBuffers = false;
        }
      }

      return _buffers[i % channels][_offset];
    });

    return Float32List.fromList(samples).buffer.asUint8List();
  }
}
