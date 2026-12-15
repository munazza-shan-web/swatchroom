import 'dart:math';
import '../lib/palette.dart';

void main() {
  final rng = Random(41);
  if (parse('badxyz') != null ||
      parse('#00fF80') != 65408 ||
      hsl(0, 1, .5) != 0xff0000 ||
      hsl(120, 1, .5) != 0xff00)
    throw StateError('conversion');
  for (int m = 0; m < modes.length; m++) {
    for (int i = 0; i < 1000; i++) {
      final a = roll(rng, m, initial, {1, 3});
      if (a.length != 5 ||
          a[1] != initial[1] ||
          a[3] != initial[3] ||
          a.any((v) => v < 0 || v > 0xffffff || parse(hex(v)) != v))
        throw StateError('palette');
    }
    print('PASS ${modes[m]} • 1000 generations');
  }
}
