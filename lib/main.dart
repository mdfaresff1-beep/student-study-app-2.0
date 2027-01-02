import 'package:flutter/material.dart';
import 'study.dart';
import 'progress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  runApp(const StudentStudyApp());
}

const purple = Color(0xFF6C4CE3);
const deepPurple = Color(0xFF5032C7);
const ink = Color(0xFF24213A);
const muted = Color(0xFF89869B);
const canvas = Color(0xFFF7F6FC);

class StudentStudyApp extends StatelessWidget {
  const StudentStudyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Student Study App',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: canvas,
        colorScheme: ColorScheme.fromSeed(seedColor: purple),
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _appBar()),
            SliverToBoxAdapter(child: _thoughts()),
            SliverToBoxAdapter(child: _profileCard()),
            SliverToBoxAdapter(child: _progressCard()),
            SliverToBoxAdapter(child: _shortcuts()),
            SliverToBoxAdapter(child: _quoteCard()),
            SliverToBoxAdapter(child: _groupsCard()),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
          ],
        ),
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }

  Widget _appBar() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
    child: Row(children: [
      _circleButton(Icons.menu),
      const SizedBox(width: 11),
      Container(
        height: 42, width: 42,
        decoration: BoxDecoration(color: purple.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.school_rounded, color: purple, size: 25),
      ),
      const SizedBox(width: 10),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Student Study App', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ink)),
        Text('Learn • Grow • Achieve', style: TextStyle(fontSize: 10.5, color: muted)),
      ])),
      _circleButton(Icons.search_rounded),
      const SizedBox(width: 8),
      _circleButton(Icons.notifications_none_rounded, dot: true),
    ]),
  );

  Widget _circleButton(IconData icon, {bool dot = false}) => Stack(
    children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFEDEAF5))), child: Icon(icon, color: ink, size: 20)),
      if (dot) Positioned(right: 3, top: 3, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFFF6B83), shape: BoxShape.circle))),
    ],
  );

  Widget _thoughts() {
    final people = [
      ('You', 'Keep going ✨', const Color(0xFF6C4CE3), true),
      ('Mim', 'Study time 📚', const Color(0xFFE78AA8), true),
      ('Rafi', 'Alhamdulillah 🌿', const Color(0xFF56A99A), false),
      ('Nila', 'Dream big 💜', const Color(0xFF6D9CEB), true),
      ('Sami', 'Focused 🎯', const Color(0xFFE6A34E), false),
    ];
    return SizedBox(
      height: 112,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        scrollDirection: Axis.horizontal,
        itemCount: people.length,
        separatorBuilder: (_, __) => const SizedBox(width: 13),
        itemBuilder: (context, i) {
          final p = people[i];
          return SizedBox(width: 59, child: Column(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: purple.withOpacity(.18))),
              child: Text(p.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, color: ink, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 5),
            Stack(children: [
              Container(width: 47, height: 47, decoration: BoxDecoration(shape: BoxShape.circle, color: p.$3.withOpacity(.15), border: Border.all(color: p.$3, width: 2)), child: Center(child: Text(p.$1.substring(0,1), style: TextStyle(color: p.$3, fontWeight: FontWeight.w800, fontSize: 18)))),
              if (p.$4) Positioned(right: 0, bottom: 1, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: const Color(0xFF35C98B), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
            ]),
            const SizedBox(height: 3),
            Text(p.$1, style: const TextStyle(fontSize: 10, color: ink, fontWeight: FontWeight.w600)),
          ]));
        },
      ),
    );
  }

  Widget _profileCard() => Container(
    margin: const EdgeInsets.fromLTRB(18, 5, 18, 13),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF7658EB), Color(0xFF5034C6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [BoxShadow(color: purple.withOpacity(.22), blurRadius: 18, offset: const Offset(0, 8))],
    ),
    child: Column(children: [
      Row(children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white.withOpacity(.2), shape: BoxShape.circle, border: Border.all(color: Colors.white70, width: 2)), child: const Icon(Icons.person_rounded, color: Colors.white, size: 29)),
        const SizedBox(width: 12),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your Name', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
          Text('@student_01  •  Online', style: TextStyle(color: Colors.white70, fontSize: 10.5)),
          SizedBox(height: 4),
          Text('“Small steps every day! 🌱”', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
        ])),
        const Icon(Icons.more_horiz, color: Colors.white),
      ]),
      const SizedBox(height: 15),
      Row(children: [
        _profileStat(Icons.local_fire_department_rounded, '7 Day Streak'),
        const SizedBox(width: 9),
        _profileStat(Icons.emoji_events_rounded, 'Top 10% Learner'),
      ]),
    ]),
  );

  Widget _profileStat(IconData icon, String label) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.15), borderRadius: BorderRadius.circular(12)),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: const Color(0xFFFFD66B), size: 16),
      const SizedBox(width: 5),
      Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700))),
    ]),
  ));

  Widget _progressCard() => ValueListenableBuilder<int>(
    valueListenable: Store.changed,
    builder: (context, _, __) {
      final today = Store.total(DateTime.now());
      final progress = (today / (Store.goal * 60)).clamp(0.0, 1.0);
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProgressPage()),
        ),
        child: _sectionCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.auto_graph_rounded, color: purple, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('Study Progress', style: TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w800))),
            Text('${(progress * 100).floor()}%', style: const TextStyle(color: purple, fontSize: 17, fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: const Color(0xFFEDEAF7), valueColor: const AlwaysStoppedAnimation(purple)),
          ),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: Text('আজ: ${spentText(today)} • Target: ${(Store.goal / 60).toStringAsFixed(Store.goal % 60 == 0 ? 0 : 1)} ঘণ্টা', style: const TextStyle(color: muted, fontSize: 10.5))),
            const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF9E45), size: 16),
            Text(' ${Store.streak} day streak', style: const TextStyle(color: muted, fontSize: 10)),
          ]),
        ]),
        ),
      );
    },
  );

  void _openStudy() => Navigator.push(context, MaterialPageRoute(builder: (_) => const Subjects()));

  Widget _shortcuts() {
    final items = [
      (Icons.menu_book_rounded, 'Study\nMaterials', const Color(0xFF6C4CE3)),
      (Icons.forum_rounded, 'Group\nChat', const Color(0xFF3B9BCE)),
      (Icons.people_alt_rounded, 'Friends', const Color(0xFFE477A0)),
      (Icons.leaderboard_rounded, 'Leaderboard', const Color(0xFFE5A23C)),
      (Icons.smart_toy_rounded, 'AI Agent', const Color(0xFF48A88B)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 3, 18, 13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Quick Access', style: TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 14))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: items.asMap().entries.map((entry) {
          final e = entry.value;
          final isStudy = entry.key == 0;
          return Expanded(child: GestureDetector(
            onTap: isStudy ? _openStudy : () => _toast('${e.$2.replaceAll('\n', ' ')} পরের ধাপে যোগ হবে'),
            child: Column(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: e.$3.withOpacity(.12), borderRadius: BorderRadius.circular(15)), child: Icon(e.$1, color: e.$3, size: 23)),
              const SizedBox(height: 6),
              Text(e.$2, textAlign: TextAlign.center, style: const TextStyle(color: ink, fontSize: 9, height: 1.2, fontWeight: FontWeight.w600)),
            ]),
          ));
        }).toList()),
      ]),
    );
  }

  Widget _quoteCard() => Container(
    margin: const EdgeInsets.fromLTRB(18, 0, 18, 13),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(color: const Color(0xFFECE8FF), borderRadius: BorderRadius.circular(17)),
    child: const Row(children: [
      Icon(Icons.format_quote_rounded, color: purple, size: 27),
      SizedBox(width: 8),
      Expanded(child: Text('“The secret of getting ahead is getting started.”', style: TextStyle(color: Color(0xFF51418C), fontSize: 11.5, fontWeight: FontWeight.w700))),
      Icon(Icons.auto_awesome_rounded, color: Color(0xFF9A83ED), size: 19),
    ]),
  );

  Widget _groupsCard() => _sectionCard(
    child: Column(children: [
      Row(children: [const Icon(Icons.groups_rounded, color: purple, size: 20), const SizedBox(width: 8), const Expanded(child: Text('Your Groups', style: TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w800))), const Text('See all', style: TextStyle(color: purple, fontSize: 10, fontWeight: FontWeight.w700)), const Icon(Icons.chevron_right, color: purple, size: 17)]),
      const SizedBox(height: 13),
      Row(children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFE7E0FF), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.calculate_rounded, color: purple)),
        const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('HSC Science Squad', style: TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 11.5)), Text('24 members • 3 new messages', style: TextStyle(color: muted, fontSize: 9.5))])),
        Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF35C98B), shape: BoxShape.circle)),
      ]),
    ]),
  );

  Widget _sectionCard({required Widget child}) => Container(
    margin: const EdgeInsets.fromLTRB(18, 0, 18, 13),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFF0EDF8)), boxShadow: [BoxShadow(color: const Color(0xFF4B3C85).withOpacity(.035), blurRadius: 12, offset: const Offset(0, 4))]),
    child: child,
  );

  Widget _bottomNav() => Container(
    decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 14, offset: const Offset(0, -3))]),
    child: SafeArea(top: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _navItem(Icons.home_rounded, 'Home', 0),
        _navItem(Icons.groups_rounded, 'Groups', 1),
        GestureDetector(onTap: () => _toast('Create new'), child: Container(width: 47, height: 47, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF8065F0), deepPurple]), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: purple.withOpacity(.25), blurRadius: 9, offset: const Offset(0, 4))]), child: const Icon(Icons.add_rounded, color: Colors.white, size: 27))),
        _navItem(Icons.people_alt_rounded, 'Friends', 2),
        _navItem(Icons.person_rounded, 'Profile', 3),
      ]),
    )),
  );

  Widget _navItem(IconData icon, String label, int index) {
    final active = selectedTab == index;
    return GestureDetector(onTap: () => setState(() => selectedTab = index), child: SizedBox(width: 54, child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: active ? purple : const Color(0xFFAAA6B8), size: 21),
      const SizedBox(height: 3),
      Text(label, style: TextStyle(color: active ? purple : const Color(0xFFAAA6B8), fontSize: 9, fontWeight: active ? FontWeight.w800 : FontWeight.w500)),
    ])));
  }

  void _toast(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}
