import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'palette.dart';
import 'storage_web.dart' if (dart.library.io) 'storage_android.dart' as disk;

const email = 'support@example.com', developer = '[Developer name]';
Color paint(int v) => Color(0xff000000 | v);
Color ink(int v) =>
    paint(v).computeLuminance() > .179 ? Colors.black : Colors.white;
Widget logo(double size) => ClipRRect(
  borderRadius: BorderRadius.circular(size * .25),
  child: Image.asset('assets/logo.png', width: size, height: size),
);
void main() => runApp(const Studio());

class Studio extends StatefulWidget {
  const Studio({super.key, this.memory = false});
  final bool memory;
  @override
  State<Studio> createState() => _Studio();
}

class _Studio extends State<Studio> {
  final messenger = GlobalKey<ScaffoldMessengerState>();
  final random = Random();
  List<int> colors = [...initial];
  final history = <List<int>>[];
  Set<int> locks = {};
  Map<String, List<int>> saved = {};
  bool dark = false, ready = false, temporary = false, error = false;
  int mode = 0, tab = 0;
  Future<void> queue = Future.value();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final raw = widget.memory ? null : await disk.read();
      if (raw != null) {
        final obj = jsonDecode(raw) as Map;
        List<int> valid(dynamic v) {
          final list = List<int>.from(v);
          if (list.length != 5 || list.any((n) => n < 0 || n > 0xffffff))
            throw const FormatException();
          return list;
        }

        final next = valid(obj['colors']);
        final library = <String, List<int>>{
          for (final e in (obj['saved'] as Map).entries)
            e.key as String: valid(e.value),
        };
        final chosen = obj['mode'] as int;
        if (chosen < 0 || chosen >= modes.length) throw const FormatException();
        locks = Set<int>.from(
          obj['locks'],
        ).where((i) => i >= 0 && i < 5).toSet();
        dark = obj['dark'] as bool;
        colors = next;
        saved = library;
        mode = chosen;
      }
    } catch (_) {
      temporary = true;
    }
    if (mounted) setState(() => ready = true);
  }

  void change(VoidCallback update) {
    setState(update);
    if (widget.memory || temporary) return;
    final raw = jsonEncode({
      'colors': colors,
      'dark': dark,
      'locks': locks.toList(),
      'mode': mode,
      'saved': saved,
    });
    queue = queue.then((_) async {
      try {
        await disk.write(raw);
        if (error && mounted) setState(() => error = false);
      } catch (_) {
        if (mounted) setState(() => error = true);
      }
    });
  }

  void toast(String msg) {
    messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> copy(String v) async {
    try {
      await Clipboard.setData(ClipboardData(text: v));
      toast('Copied to clipboard');
    } catch (_) {
      toast('Clipboard unavailable');
    }
  }

  void replace(List<int> next, {bool open = false}) {
    change(() {
      history.add(colors);
      if (history.length > 40) history.removeAt(0);
      colors = [...next];
      if (open) {
        locks.clear();
        tab = 0;
      }
    });
  }

  Future<void> save(BuildContext c, [String? old]) async {
    if (temporary) {
      toast('Storage unavailable. Copy your colors instead.');
      return;
    }
    int index = saved.length + 1;
    while (saved.containsKey("Palette $index")) {
      index++;
    }
    String name = old ?? "Palette $index";
    final result = await showDialog<String>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(old == null ? 'Save palette' : 'Rename palette'),
        content: TextFormField(
          initialValue: name,
          maxLength: 40,
          autofocus: true,
          onChanged: (v) => name = v,
          onFieldSubmitted: (v) => Navigator.pop(d, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, name.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result == old) return;
    if (result.isEmpty || saved.containsKey(result)) {
      toast('Choose a new, unique name');
      return;
    }
    change(() {
      final values = old == null ? colors : saved.remove(old)!;
      saved[result] = [...values];
    });
    toast('Added to collection');
  }

  Future<void> edit(BuildContext c, int i) async {
    final next = await showDialog<int>(
      context: c,
      builder: (_) => Mixer(colors[i]),
    );
    if (next != null && next != colors[i]) replace([...colors]..[i] = next);
  }

  Widget swatch(BuildContext c, int i) {
    final v = colors[i], fg = ink(v);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 210),
      color: paint(v),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => copy(hex(v)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 6, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hex(v),
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: fg,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(rgb(v), style: TextStyle(fontSize: 12, color: fg)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit color',
                  onPressed: () => edit(c, i),
                  icon: Icon(Icons.tune_rounded, color: fg),
                ),
                IconButton(
                  tooltip: locks.contains(i) ? 'Unlock' : 'Lock',
                  onPressed: () => change(() {
                    if (!locks.add(i)) locks.remove(i);
                  }),
                  icon: Icon(
                    locks.contains(i) ? Icons.lock : Icons.lock_open_rounded,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget generator(BuildContext c) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
    children: [
      Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: mode,
                isExpanded: true,
                items: [
                  for (int i = 0; i < modes.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        modes[i],
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                        ),
                      ),
                    ),
                ],
                onChanged: (i) {
                  if (i != null) {
                    change(() => mode = i);
                    generate();
                  }
                },
              ),
            ),
          ),
          IconButton(
            tooltip: 'Undo',
            onPressed: history.isEmpty
                ? null
                : () => change(() => colors = history.removeLast()),
            icon: const Icon(Icons.undo),
          ),
          PopupMenuButton<String>(
            tooltip: 'Copy palette',
            icon: const Icon(Icons.copy_all_outlined),
            itemBuilder: (_) => [
              for (final s in ['HEX', 'RGB', 'CSS'])
                PopupMenuItem(value: s, child: Text('Copy $s')),
            ],
            onSelected: (s) => copy(
              s == 'CSS'
                  ? ':root {\n${[for (int i = 0; i < 5; i++) "  --color-${i + 1}: ${hex(colors[i])};"].join("\n")}\n}'
                  : colors.map(s == 'RGB' ? rgb : hex).join(', '),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Column(children: [for (int i = 0; i < 5; i++) swatch(c, i)]),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Tap to copy HEX. Lock a color to keep it.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13),
        ),
      ),
      Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
              icon: const Icon(Icons.shuffle_rounded),
              label: const Text('Generate'),
              onPressed: generate,
            ),
          ),
          const SizedBox(width: 12),
          IconButton.filledTonal(
            tooltip: 'Save palette',
            style: IconButton.styleFrom(minimumSize: const Size(54, 54)),
            onPressed: () => save(c),
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        ],
      ),
    ],
  );
  void generate() {
    if (locks.length == 5) {
      toast('Unlock at least one color');
      return;
    }
    replace(roll(random, mode, colors, locks));
  }

  Widget collection(BuildContext c) {
    if (saved.isEmpty)
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              logo(84),
              const SizedBox(height: 18),
              const Text(
                'No palettes saved yet',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Use the bookmark beside Generate to save your favorite combinations.',
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () => setState(() => tab = 0),
                child: const Text('Create a palette'),
              ),
            ],
          ),
        ),
      );
    final keys = saved.keys.toList().reversed.toList();
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: keys.length,
      itemBuilder: (c, i) {
        final name = keys[i], list = saved[name]!;
        return Card(
          clipBehavior: Clip.antiAlias,
          margin: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            onTap: () => replace(list, open: true),
            child: Column(
              children: [
                SizedBox(
                  height: 98,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final v in list)
                        Expanded(child: ColoredBox(color: paint(v))),
                    ],
                  ),
                ),
                ListTile(
                  title: Text(name),
                  trailing: PopupMenuButton<String>(
                    itemBuilder: (_) => [
                      for (final s in ['Copy HEX', 'Rename', 'Delete'])
                        PopupMenuItem(value: s, child: Text(s)),
                    ],
                    onSelected: (s) async {
                      if (s == 'Rename') {
                        await save(c, name);
                        return;
                      }
                      if (s == 'Copy HEX') {
                        await copy(list.map(hex).join(', '));
                        return;
                      }
                      if (await showDialog<bool>(
                            context: c,
                            builder: (d) => AlertDialog(
                              title: const Text('Delete palette?'),
                              content: Text(name),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(d, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(d, true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          ) ==
                          true)
                        change(() => saved.remove(name));
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> mail(String subject) async {
    try {
      if (await launchUrl(
        Uri.parse(
          'mailto:$email?subject=${Uri.encodeComponent("Swatchroom • $subject")}',
        ),
      ))
        return;
    } catch (_) {}
    await copy(email);
    toast('No email app found. Contact $email');
  }

  Widget more(BuildContext c) => ListView(
    padding: const EdgeInsets.all(22),
    children: [
      Center(child: logo(86)),
      const SizedBox(height: 16),
      const Text(
        'Swatchroom',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
      ),
      const Text(
        'Color Palette Generator  •  1.0.0\n$developer',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 24),
      SwitchListTile(
        title: const Text('Dark mode'),
        value: dark,
        onChanged: (v) => change(() => dark = v),
      ),
      for (final pair in {
        'About us': 'about',
        'Privacy policy': 'privacy',
        'Terms & conditions': 'terms',
        'Contact us': 'contact',
      }.entries)
        ListTile(
          title: Text(pair.key),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            c,
            MaterialPageRoute<void>(
              builder: (d) => Scaffold(
                appBar: AppBar(title: Text(pair.key)),
                body: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Center(child: logo(70)),
                      const SizedBox(height: 20),
                      if (pair.value == 'contact') ...[
                        const Text(
                          'Swatchroom • 1.0.0',
                          textAlign: TextAlign.center,
                        ),
                        const SelectableText(
                          email,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: () => mail('Support request'),
                          child: const Text('Email support'),
                        ),
                        OutlinedButton(
                          onPressed: () => mail('Feedback'),
                          child: const Text('Send feedback'),
                        ),
                        TextButton(
                          onPressed: () => copy(email),
                          child: const Text('Copy address'),
                        ),
                      ] else
                        FutureBuilder<String>(
                          future: rootBundle.loadString(
                            'assets/${pair.value}.txt',
                          ),
                          builder: (_, s) => SelectableText(
                            s.data ??
                                (s.hasError
                                    ? 'Document unavailable'
                                    : 'Loading…'),
                            style: const TextStyle(fontSize: 16, height: 1.55),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    scaffoldMessengerKey: messenger,
    title: 'Swatchroom',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff5546b6),
        brightness: dark ? Brightness.dark : Brightness.light,
      ),
      scaffoldBackgroundColor: dark
          ? const Color(0xff111225)
          : const Color(0xfff8f7f3),
    ),
    home: Builder(
      builder: (c) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          scrolledUnderElevation: 0,
          titleSpacing: 18,
          title: Row(
            children: [
              logo(36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ['Swatchroom', 'Collection', 'Settings'][tab],
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.6,
                  ),
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (temporary || error)
                ListTile(
                  title: Text(
                    temporary
                        ? 'Preview only. Local storage unavailable.'
                        : 'Changes unsaved. Check storage.',
                  ),
                  trailing: error
                      ? TextButton(
                          onPressed: () => change(() {}),
                          child: const Text('Retry'),
                        )
                      : null,
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: !ready
                        ? Center(child: logo(94))
                        : switch (tab) {
                            0 => generator(c),
                            1 => collection(c),
                            _ => more(c),
                          },
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() => tab = v),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.palette_outlined),
              label: 'Studio',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmarks_outlined),
              label: 'Saved',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              label: 'Settings',
            ),
          ],
        ),
      ),
    ),
  );
}

class Mixer extends StatefulWidget {
  const Mixer(this.value, {super.key});
  final int value;
  @override
  State<Mixer> createState() => _Mixer();
}

class _Mixer extends State<Mixer> {
  late int v = widget.value;
  late final field = TextEditingController(text: hex(v));
  bool invalid = false;
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AlertDialog(
    title: const Text('Edit color'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 62,
            decoration: BoxDecoration(
              color: paint(v),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          TextField(
            controller: field,
            decoration: InputDecoration(
              labelText: 'HEX',
              errorText: invalid ? 'Enter six hex digits' : null,
            ),
            onChanged: (s) => setState(() {
              final n = parse(s);
              invalid = n == null;
              if (n != null) v = n;
            }),
          ),
          for (final shift in [16, 8, 0])
            Row(
              children: [
                Text({16: 'R', 8: 'G', 0: 'B'}[shift]!),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 255,
                    divisions: 255,
                    value: ((v >> shift) & 255).toDouble(),
                    onChanged: (x) => setState(() {
                      v = (v & ~(255 << shift)) | (x.round() << shift);
                      field.text = hex(v);
                      invalid = false;
                    }),
                  ),
                ),
                Text('${(v >> shift) & 255}'),
              ],
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(c),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: invalid ? null : () => Navigator.pop(c, v),
        child: const Text('Apply'),
      ),
    ],
  );
}
