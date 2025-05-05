import 'package:flutter/material.dart';

class EqualizerBand {
  int frequency;
  double value;

  EqualizerBand(this.frequency, this.value);
}

class Equalizer extends StatelessWidget {
  final List<EqualizerBand> bands;
  final void Function(int, double) onBandUpdated;

  const Equalizer({
    super.key,
    required this.bands,
    required this.onBandUpdated,
  });

  @override
  Widget build(BuildContext context) {
    String bandLabel(int frequency) {
      if (frequency < 1000) {
        return "$frequency Hz";
      } else {
        return "${frequency / 1000} kHz";
      }
    }

    Widget bandSlider(int idx, EqualizerBand band) {
      return Column(
        children: [
          RotatedBox(
            quarterTurns: 3,
            child: Slider(
              value: band.value, // linear scale for now, should be log?
              onChanged: (value) => onBandUpdated(idx, value),
            ),
          ),
          Text(
            bandLabel(band.frequency),
            maxLines: 1,
            style: DefaultTextStyle.of(
              context,
            ).style.apply(fontSizeFactor: 0.8),
          ),
        ],
      );
    }

    return Row(
      children: bands
          .asMap()
          .entries
          .map((e) => bandSlider(e.key, e.value))
          .toList(growable: false),
    );
  }
}
