import 'dart:math';

const modes = ['Analogous', 'Pastel', 'Vivid', 'Earth', 'Mono', 'Split'];
const initial = [0x212547, 0x5559ae, 0xfa7382, 0xffbd80, 0x8fe3ca];
String hex(int c) => '#${c.toRadixString(16).padLeft(6, '0').toUpperCase()}';
String rgb(int c) => 'rgb(${c >> 16}, ${(c >> 8) & 255}, ${c & 255})';
int? parse(String text) {
  final v = text.trim().replaceFirst(RegExp('^#'), '');
  return v.length == 6 && !v.contains(RegExp('[^a-fA-F0-9]'))
      ? int.tryParse(v, radix: 16)
      : null;
}

int hsl(double hue, double s, double l) {
  final a = s * min(l, 1 - l);
  int channel(int n) {
    final k = (n + hue / 30) % 12;
    return ((l - a * max(-1, min(1, min(k - 3, 9 - k)))) * 255).round();
  }

  return (channel(0) << 16) | (channel(8) << 8) | channel(4);
}

List<int> roll(Random r, int mode, List<int> old, Set<int> locks) {
  final h = r.nextDouble() * 360;
  final offset = r.nextDouble() * 26;
  return List.generate(5, (i) {
    if (locks.contains(i)) return old[i];
    final t = i / 4;
    return switch (mode) {
      0 => hsl(h + 18 * i, .58 + .18 * t, .23 + .61 * t),
      1 => hsl(
        h + i * 48,
        .58 + r.nextDouble() * .25,
        .77 + r.nextDouble() * .11,
      ),
      2 => hsl(h + i * 72, .86, .45 + r.nextDouble() * .18),
      3 => hsl(offset + [139, 83, 12, 25, 35][i], .24 + .25 * t, .22 + .63 * t),
      4 => hsl(h, .49, .16 + .72 * t),
      _ => hsl(
        h + [0, 12, 150, 174, 210][i],
        .69,
        [.25, .54, .77, .53, .33][i],
      ),
    };
  });
}
