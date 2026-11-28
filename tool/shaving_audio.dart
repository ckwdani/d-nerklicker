import 'dart:math';
import 'dart:typed_data';

/// Original noise synthesis, with no recording dependency or tonal oscillator.
Float64List synthesizeShaving(int rate) {
  // Measured references: mono 44.1 kHz, 0.28/0.39/0.48 s, RMS .21-.22,
  // peak .79. Classic/quick put ~47-48% of energy in 300-1200 Hz;
  // crispy puts ~54% in 1.2-4 kHz and ~20% in 4-10 kHz. Their irregular
  // attacks motivate overlapping short scrapes, not a periodic razor buzz.
  final random = Random(481903);
  double noise() => random.nextDouble() * 2 - 1;
  final count = rate * 8;
  final white = Float64List.fromList(
    List<double>.generate(count, (_) => noise()),
  );
  final body = Float64List(count);
  final grit = Float64List(count);
  final air = Float64List(count);
  var bass = 0.0;
  var middle = 0.0;
  var upper = 0.0;
  var bodySmooth = 0.0;
  var gritSmooth = 0.0;
  final bassAlpha = 1 - exp(-2 * pi * 290 / rate);
  final midAlpha = 1 - exp(-2 * pi * 1400 / rate);
  final highAlpha = 1 - exp(-2 * pi * 5200 / rate);
  // One full warm-up period makes the filter states circular at the seam.
  for (var i = 0; i < count * 2; i++) {
    final index = i % count;
    final n = white[index];
    bass += bassAlpha * (n - bass);
    middle += midAlpha * (n - middle);
    upper += highAlpha * (n - upper);
    bodySmooth += midAlpha * (middle - bass - bodySmooth);
    gritSmooth += highAlpha * (upper - middle - gritSmooth);
    if (i >= count) {
      body[index] = bodySmooth;
      grit[index] = gritSmooth;
      air[index] = n - upper;
    }
  }

  final samples = Float64List(count);
  // A quiet contact bed keeps arbitrary seeks active between tearing phrases.
  for (var i = 0; i < count; i++) {
    samples[i] = .14 * body[i] + .06 * grit[i] + .025 * air[i];
  }
  var start = 0;
  while (start < count) {
    final duration = .24 + random.nextDouble() * .24;
    final length = (duration * rate).round();
    final crisp = random.nextDouble();
    final gain = .8 + random.nextDouble() * .5;
    final attack = .004 + random.nextDouble() * .012;
    var pressure = .5;
    var friction = .5;
    for (var j = 0; j < length; j++) {
      // Random pressure knots, smoothed to avoid mechanical AM sidebands.
      if (j % 137 == 0) pressure = .25 + random.nextDouble();
      final index = (start + j) % count;
      final t = j / rate;
      final remaining = 1 - j / length;
      final envelope = (1 - exp(-t / attack)) * pow(remaining, .65);
      friction += .012 * (pressure - friction);
      samples[index] +=
          gain *
          envelope *
          (.55 + friction) *
          (body[index] * (2.3 - .6 * crisp) +
              grit[index] * (.35 + .55 * crisp) +
              air[index] * (.02 + .08 * crisp));
    }
    // Dense sub-millisecond edges opening into short, dry noisy tears.
    final tears = 14 + random.nextInt(24);
    for (var tear = 0; tear < tears; tear++) {
      final offset = random.nextInt(length);
      final decay = .0015 + random.nextDouble() * .009;
      final tearLength = (decay * rate * 5).round();
      final amplitude =
          (.12 + random.nextDouble() * .45) * (1 - offset / length);
      var low = 0.0;
      for (var j = 0; j < tearLength; j++) {
        final n = noise();
        low += .3 * (n - low);
        final t = j / rate;
        final envelope = (1 - exp(-t * 16000)) * exp(-t / decay);
        samples[(start + offset + j) % count] +=
            amplitude * envelope * (low * 1.6 + (n - low) * .3);
      }
    }
    start += (length * (.48 + random.nextDouble() * .27)).round();
  }

  var energy = 0.0;
  for (var i = 0; i < count; i++) {
    // Gentle peak compression preserves transients without PCM clipping.
    final value = samples[i];
    samples[i] = value / (1 + .4 * value.abs());
    energy += samples[i] * samples[i];
  }
  var gain = .215 / sqrt(energy / count);
  final peak = samples.fold<double>(0, (p, v) => max(p, v.abs()));
  gain = min(gain, .82 / peak);
  for (var i = 0; i < count; i++) {
    samples[i] *= gain;
  }
  return samples;
}
