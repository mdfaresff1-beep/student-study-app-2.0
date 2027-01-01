import 'dart:async';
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
  static int get planned => p.getInt('planned') ?? 1500;
  static bool get paused => (p.getInt('start') ?? 0) == 0;
  static int get elapsed {
    final start = p.getInt('start') ?? 0;
    final live = start == 0
        ? 0
        : (DateTime.now().millisecondsSinceEpoch - start) ~/ 1000;
    return min((p.getInt('acc') ?? 0) + live, planned);
  }

  static Future<void> begin(String s, int minutes) async {
    await p.setString('run', s);
    await p.setInt('planned', minutes * 60);
    await p.setInt('acc', 0);
    await p.setInt('start', DateTime.now().millisecondsSinceEpoch);
    ping();
  }

  static Future<void> toggle() async {
    if (paused) {
      await p.setInt('start', DateTime.now().millisecondsSinceEpoch);
    } else {
      await p.setInt('acc', elapsed);
      await p.setInt('start', 0);
    }
    ping();
  }

  static Future<void> finish() async {
    final s = running;
    if (s == null) return;
    final spent = elapsed;
    final now = DateTime.now();
    await p.remove('run');
    await p.remove('start');
    await p.remove('acc');
    await p.setInt('t|${day(now)}|$s', seconds(now, s) + spent);
    ping();
  }
}

String clock(int s) =>
    '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
String spentText(int s) => s < 3600
    ? '${s ~/ 60} মিনিট'
    : '${s ~/ 3600} ঘণ্টা ${s % 3600 ~/ 60} মিনিট';

Future<String?> ask(BuildContext context, String title, {bool number = false}) {
  var value = '';
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
          autofocus: true,
          keyboardType: number ? TextInputType.number : TextInputType.text,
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

class Subjects extends StatelessWidget {
  const Subjects({super.key});

  static const base = [
    'বাংলা', 'ইংরেজি', 'ICT', 'পদার্থবিজ্ঞান', 'রসায়ন', 'জীববিজ্ঞান',
    'উচ্চতর গণিত', 'হিসাববিজ্ঞান', 'ব্যবসায় সংগঠন', 'ফিন্যান্স',
    'ইতিহাস', 'পৌরনীতি', 'অর্থনীতি', 'ভূগোল'
  ];

  void openTimer(BuildContext context) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const TimerPage()));

  void choose(BuildContext context, String subject) {
    if (Store.running != null) {
      openTimer(context);
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 16),
          txt('$subject: timer বেছে নিন', 18, ink, true),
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
                await Store.begin(subject, minutes);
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
      appBar: AppBar(title: const Text('Offline Study'), actions: [
        TextButton(
          onPressed: () async {
            final v = await ask(context, 'দিনের target (মিনিট)', number: true);
            final n = int.tryParse(v ?? '') ?? 0;
            if (n < 1 || n > 1440) return;
            await Store.p.setInt('goal', n);
            Store.ping();
          },
          child: const Text('Target'),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final v = await ask(context, 'নতুন subject-এর নাম');
          if (v == null || v.isEmpty || v.contains('|')) return;
          if (base.contains(v) || Store.custom.contains(v)) return;
          await Store.p.setStringList('custom', [...Store.custom, v]);
          Store.ping();
        },
        icon: const Icon(Icons.add),
        label: const Text('নিজের Subject'),
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: Store.changed,
        builder: (context, _, __) {
          final all = [...base, ...Store.custom];
          return ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
              children: [
                if (Store.running != null)
                  box(txt('⏱️ ${Store.running} চলছে, দেখতে চাপুন', 16, Colors.white, true),
                      grad: gradient, onTap: () => openTimer(context)),
                for (var i = 0; i < all.length; i++)
                  GestureDetector(
                    onLongPress: () async {
                      if (!Store.custom.contains(all[i])) return;
                      final updated = [...Store.custom]..remove(all[i]);
                      await Store.p.setStringList('custom', updated);
                      Store.ping();
                    },
                    child: box(
                        Row(children: [
                          CircleAvatar(
                              backgroundColor:
                                  Colors.primaries[i % Colors.primaries.length]),
                          const SizedBox(width: 14),
                          Expanded(child: txt(all[i], 17, ink, true)),
                          txt(spentText(Store.seconds(DateTime.now(), all[i])), 13),
                        ]),
                        onTap: () => choose(context, all[i])),
                  ),
                txt('নিজের subject মুছতে চেপে ধরে রাখুন', 12),
              ]);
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
                  value: Store.elapsed / Store.planned,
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
