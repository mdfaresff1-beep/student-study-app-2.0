import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';

const gradient = LinearGradient(
  colors: [Color(0xFF7658EB), Color(0xFF5034C6)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

Widget txt(String value, double size, [Color color = muted, bool bold = false]) =>
    Text(value, style: TextStyle(
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
    ));

Widget box(Widget child, {Gradient? grad, VoidCallback? onTap}) {
  final content = Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: grad == null ? Colors.white : null,
      gradient: grad,
      borderRadius: BorderRadius.circular(16),
      border: grad == null ? Border.all(color: const Color(0xFFEDEAF5)) : null,
      boxShadow: const [BoxShadow(
        color: Color(0x0D4B3C85), blurRadius: 10, offset: Offset(0, 3),
      )],
    ),
    child: child,
  );
  return onTap == null ? content : GestureDetector(onTap: onTap, child: content);
}


class Store {
  static late SharedPreferences p;
  static final changed = ValueNotifier<int>(0);
  static Future<void> init() async => p = await SharedPreferences.getInstance();
  static void ping() => changed.value++;

  static String day(DateTime d) => '${d.year}-${d.month}-${d.day}';
  static int seconds(DateTime d, String s) => p.getInt('t|${day(d)}|$s') ?? 0;
  static int total(DateTime d) => p
      .getKeys()
      .where((k) => k.startsWith('t|${day(d)}|'))
      .fold(0, (sum, k) => sum + (p.getInt(k) ?? 0));
  static int get goal => p.getInt('goal') ?? 240;
  static List<String> get custom => p.getStringList('custom') ?? [];

  static int get streak {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day, 12);
    if (total(d) < 600) d = DateTime(d.year, d.month, d.day - 1, 12);
    var n = 0;
    while (total(d) >= 600) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1, 12);
    }
    return n;
  }

  static String? get running => p.getString('run');
  static String? get runningKey => p.getString('runKey') ?? running;
  static int get planned => p.getInt('planned') ?? 1500;
  static bool get paused => (p.getInt('start') ?? 0) == 0;

  static Map<String, int> _buckets() {
    final raw = p.getString('dayBuckets');
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as num).toInt()),
      );
    } catch (_) {
      return <String, int>{};
    }
  }

  static int get elapsedMilliseconds {
    final accumulated = p.getInt('accMs') ?? ((p.getInt('acc') ?? 0) * 1000);
    final start = p.getInt('start') ?? 0;
    final live = start == 0
        ? 0
        : max(0, DateTime.now().millisecondsSinceEpoch - start).toInt();
    return min(accumulated + live, planned * 1000).toInt();
  }

  static int get elapsed => elapsedMilliseconds ~/ 1000;

  static Future<void> begin(String label, String subjectKey, int minutes) async {
    if (running != null) return;
    await p.setString('run', label);
    await p.setString('runKey', subjectKey);
    await p.setInt('planned', minutes * 60);
    await p.setInt('accMs', 0);
    await p.remove('acc');
    await p.setString('dayBuckets', '{}');
    await p.setInt('start', DateTime.now().millisecondsSinceEpoch);
    ping();
  }

  static Future<void> _accrueActiveSegment() async {
    final start = p.getInt('start') ?? 0;
    if (start == 0) return;
    final buckets = _buckets();
    final accumulated = p.getInt('accMs') ?? ((p.getInt('acc') ?? 0) * 1000);
    final remaining = max(0, planned * 1000 - accumulated);
    var cursor = start;
    final end = min(DateTime.now().millisecondsSinceEpoch, start + remaining).toInt();
    while (cursor < end) {
      final instant = DateTime.fromMillisecondsSinceEpoch(cursor);
      final nextMidnight =
          DateTime(instant.year, instant.month, instant.day + 1).millisecondsSinceEpoch;
      final segmentEnd = min(end, nextMidnight).toInt();
      final key = day(instant);
      buckets[key] = (buckets[key] ?? 0) + segmentEnd - cursor;
      cursor = segmentEnd;
    }
    final totalMs = buckets.values.fold<int>(0, (sum, value) => sum + value);
    await p.setString('dayBuckets', jsonEncode(buckets));
    await p.setInt('accMs', min(totalMs, planned * 1000).toInt());
    await p.setInt('start', 0);
    await p.remove('acc');
  }

  static Future<void> toggle() async {
    if (running == null) return;
    if (paused) {
      await p.setInt('start', DateTime.now().millisecondsSinceEpoch);
    } else {
      await _accrueActiveSegment();
    }
    ping();
  }

  static Future<void> finish() async {
    final subjectKey = runningKey;
    if (running == null || subjectKey == null) return;
    if (!paused) await _accrueActiveSegment();
    for (final entry in _buckets().entries) {
      final secondsToAdd = entry.value ~/ 1000;
      if (secondsToAdd <= 0) continue;
      final key = 't|${entry.key}|$subjectKey';
      await p.setInt(key, (p.getInt(key) ?? 0) + secondsToAdd);
    }
    for (final key in ['run', 'runKey', 'planned', 'start', 'acc', 'accMs', 'dayBuckets']) {
      await p.remove(key);
    }
    ping();
  }
}

String clock(int s) =>
    '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
String spentText(int s) => s < 3600
    ? '${s ~/ 60} মিনিট'
    : '${s ~/ 3600} ঘণ্টা ${s % 3600 ~/ 60} মিনিট';

Future<String?> ask(BuildContext context, String title, {bool number = false, bool decimal = false}) {
  var value = '';
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
          autofocus: true,
          keyboardType: decimal ? const TextInputType.numberWithOptions(decimal: true) : (number ? TextInputType.number : TextInputType.text),
          onChanged: (v) => value = v),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('বাতিল')),
        FilledButton(
            onPressed: () => Navigator.pop(c, value.trim()),
            child: const Text('ঠিক আছে')),
      ],
    ),
  );
}

class SubjectItem {
  const SubjectItem({required this.name, required this.key, this.custom = false});
  final String name;
  final String key;
  final bool custom;
}

class Subjects extends StatelessWidget {
  const Subjects({super.key, this.group});
  final String? group;

  static const common = ['বাংলা', 'ইংরেজি', 'ICT'];
  static const groups = {
    'Science': ['পদার্থবিজ্ঞান', 'রসায়ন', 'জীববিজ্ঞান', 'উচ্চতর গণিত'],
    'Commerce': ['হিসাববিজ্ঞান', 'ব্যবসায় সংগঠন', 'ফিন্যান্স', 'অর্থনীতি'],
    'Arts': ['ইতিহাস', 'পৌরনীতি', 'অর্থনীতি', 'ভূগোল', 'যুক্তিবিদ্যা', 'ইসলাম শিক্ষা'],
  };

  List<String> get custom => Store.p.getStringList('custom_$group') ?? [];

  List<SubjectItem> get subjects {
    final selectedGroup = group!;
    return [
      for (final name in [...common, ...groups[selectedGroup]!])
        SubjectItem(name: name, key: name),
      for (final name in custom)
        SubjectItem(name: name, key: 'custom:$selectedGroup:$name', custom: true),
    ];
  }

  void openTimer(BuildContext context) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const TimerPage()));

  void choose(BuildContext context, SubjectItem subject) {
    if (Store.running != null) {
      openTimer(context);
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 16),
          txt('${subject.name}: timer বেছে নিন', 18, ink, true),
          for (final m in [25, 50, 90, 0])
            ListTile(
              leading: const Icon(Icons.timer, color: purple),
              title: Text(m == 0 ? 'নিজের মতো সময়' : '$m মিনিট পড়া'),
              onTap: () async {
                Navigator.pop(c);
                var minutes = m;
                if (m == 0) {
                  final v = await ask(context, 'কত মিনিট?', number: true);
                  minutes = int.tryParse(v ?? '') ?? 0;
                }
                if (minutes < 1 || minutes > 180 || !context.mounted) return;
                await Store.begin(subject.name, subject.key, minutes);
                if (context.mounted) openTimer(context);
              },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(group ?? 'Offline Study'), actions: [
        TextButton(
          onPressed: () async {
            final v = await ask(context, 'দিনের Target (ঘণ্টা)', decimal: true);
            final hours = double.tryParse((v ?? '').trim());
            if (hours == null || hours < 1 || hours > 24) {
              if (!context.mounted || v == null) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('১ থেকে ২৪ ঘণ্টার মধ্যে Target দিন।')),
              );
              return;
            }
            await Store.p.setInt('goal', (hours * 60).round());
            Store.ping();
          },
          child: const Text('Target'),
        ),
      ]),
      floatingActionButton: group == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final v = await ask(context, 'নতুন subject-এর নাম');
                if (v == null || v.trim().isEmpty) return;
                final name = v.trim();
                final existing = [...common, ...groups[group]!, ...custom];
                if (existing.any((item) => item.toLowerCase() == name.toLowerCase())) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('এই Subject আগে থেকেই আছে।')),
                  );
                  return;
                }
                await Store.p.setStringList('custom_$group', [...custom, name]);
                Store.ping();
              },
              icon: const Icon(Icons.add),
              label: const Text('নিজের Subject'),
            ),
      body: ValueListenableBuilder<int>(
        valueListenable: Store.changed,
        builder: (context, _, __) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: [
              if (Store.running != null)
                box(txt('⏱️ ${Store.running} চলছে, দেখতে চাপুন', 16, Colors.white, true),
                    grad: gradient, onTap: () => openTimer(context)),
              if (group == null)
                for (final g in groups.keys)
                  box(
                    Row(children: [
                      Icon(
                        g == 'Science'
                            ? Icons.science
                            : g == 'Commerce'
                                ? Icons.business_center
                                : Icons.palette,
                        color: purple,
                        size: 44,
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: txt(g, 22, ink, true)),
                      const Icon(Icons.chevron_right, color: ink),
                    ]),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => Subjects(group: g)),
                    ),
                  ),
              if (group != null)
                for (var i = 0; i < subjects.length; i++)
                  Builder(builder: (context) {
                    final subject = subjects[i];
                    return GestureDetector(
                      onLongPress: () async {
                        if (!subject.custom) return;
                        final updated = [...custom]..remove(subject.name);
                        await Store.p.setStringList('custom_$group', updated);
                        Store.ping();
                      },
                      child: box(
                        Row(children: [
                          CircleAvatar(
                            backgroundColor: Colors.primaries[i % Colors.primaries.length],
                          ),
                          const SizedBox(width: 14),
                          Expanded(child: txt(subject.name, 17, ink, true)),
                          txt(spentText(Store.seconds(DateTime.now(), subject.key)), 13),
                        ]),
                        onTap: () => choose(context, subject),
                      ),
                    );
                  }),
              if (group != null) txt('নিজের subject মুছতে চেপে ধরে রাখুন', 12),
            ],
          );
        },
      ),
    );
  }
}

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});
  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  late final Timer tick;

  @override
  void initState() {
    super.initState();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    tick.cancel();
    super.dispose();
  }

  Future<void> done() async {
    final rest = Store.planned >= 5400 ? 20 : (Store.planned >= 3000 ? 10 : 5);
    await Store.finish();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('সেভ হয়েছে। এবার $rest মিনিট বিরতি নিন।')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final left = Store.planned - Store.elapsed;
    return Scaffold(
      appBar: AppBar(title: Text(Store.running ?? '')),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 250,
            height: 250,
            child: Stack(fit: StackFit.expand, children: [
              CircularProgressIndicator(
                  value: (Store.planned <= 0 ? 0.0 : Store.elapsed / Store.planned).clamp(0.0, 1.0).toDouble(),
                  strokeWidth: 16,
                  backgroundColor: Colors.white),
              Center(child: txt(clock(left), 56, ink, true)),
            ]),
          ),
          const SizedBox(height: 30),
          if (left == 0) txt('সময় শেষ! Done চাপুন 🎉', 18),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (left > 0)
              FilledButton(
                  onPressed: () async {
                    await Store.toggle();
                    if (mounted) setState(() {});
                  },
                  child: Text(Store.paused ? 'আবার শুরু' : 'Pause')),
            const SizedBox(width: 16),
            OutlinedButton(onPressed: done, child: const Text('Done')),
          ]),
        ]),
      ),
    );
  }
}
