import 'dart:math';
import 'package:flutter/material.dart';
import 'study.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  static const purple = Color(0xFF5B21D9);
  static const week = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি', 'রবি'];
  static const months = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];

  DateTime ago(int n) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - n, 12);
  }

  Map<String, int> day(int n) {
    final prefix = 't|${Store.day(ago(n))}|';
    return {
      for (final key in Store.p.getKeys())
        if (key.startsWith(prefix)) key.substring(prefix.length): Store.p.getInt(key) ?? 0,
    };
  }

  int total(int n) => day(n).values.fold(0, (a, b) => a + b);

  String time(int seconds) {
    final totalMinutes = seconds ~/ 60;
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '$totalMinutes মিনিট';
    if (m == 0) return '$h ঘণ্টা';
    return '$h ঘণ্টা $m মিনিট';
  }

  String compactTime(int seconds) {
    final totalMinutes = seconds ~/ 60;
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '${totalMinutes}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  int monthTotal(int back, {int? throughDay}) {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month - back, 1);
    var sum = 0;
    for (final key in Store.p.getKeys()) {
      final parts = key.split('|');
      if (parts.length != 3 || parts[0] != 't') continue;
      final date = parts[1].split('-');
      if (date.length != 3) continue;
      final y = int.tryParse(date[0]);
      final m = int.tryParse(date[1]);
      final d = int.tryParse(date[2]);
      if (y == month.year && m == month.month && d != null &&
          (throughDay == null || d <= throughDay)) {
        sum += Store.p.getInt(key) ?? 0;
      }
    }
    return sum;
  }

  Future<void> setTarget() async {
    var value = '';
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('দিনের Target (ঘণ্টা)'),
        content: TextField(
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => value = v,
          decoration: const InputDecoration(hintText: 'যেমন ৪ বা ২.৫'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(c, value), child: const Text('Save')),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final hours = double.tryParse(result.trim());
    if (hours == null || hours < 1 || hours > 24) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('১ থেকে ২৪ ঘণ্টার মধ্যে Target দিন।')),
      );
      return;
    }
    await Store.p.setInt('goal', (hours * 60).round());
    Store.ping();
    setState(() {});
  }

  Widget card(List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );

  Widget title(String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
  );

  Widget monthGraph() {
    final now = DateTime.now();
    final values = [for (var back = 5; back >= 0; back--) monthTotal(back)];
    final maxValue = max(values.reduce(max), 1);
    return SizedBox(
      height: 220,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(compactTime(values[i]), style: const TextStyle(fontSize: 10)),
                  Container(
                    height: 170 * values[i] / maxValue + 2,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: i == values.length - 1 ? purple : const Color(0xFFB9A4F2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  Text(months[DateTime(now.year, now.month - (5 - i), 1).month - 1],
                      style: const TextStyle(fontSize: 10)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalSeconds = Store.goal * 60;
    final today = total(0);
    final yesterday = total(1);
    final days = [for (var i = 6; i >= 0; i--) total(i)];
    final maxDay = max(days.reduce(max), 1);
    final thisWeek = days.fold<int>(0, (a, b) => a + b);
    var lastWeek = 0;
    for (var i = 7; i < 14; i++) {
      lastWeek += total(i);
    }

    final subjects = <String, int>{};
    for (var i = 0; i < 7; i++) {
      day(i).forEach((name, seconds) {
        final displayName = name.startsWith('custom:') ? name.split(':').last : name;
        subjects[displayName] = (subjects[displayName] ?? 0) + seconds;
      });
    }
    final sortedSubjects = subjects.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final thisMonth = monthTotal(0);
    final lastMonth = monthTotal(1);
    final lastSameDate = monthTotal(1, throughDay: DateTime.now().day);
    final percent = lastSameDate == 0 ? null :
        ((thisMonth - lastSameDate) * 100 / lastSameDate).round();

    String comparison;
    if (today == 0 && yesterday == 0) {
      comparison = 'আজ পড়া শুরু করুন 📚';
    } else if (today > yesterday) {
      comparison = 'গতকালের চেয়ে ${time(today - yesterday)} এগিয়ে 📈';
    } else if (today == yesterday) {
      comparison = 'গতকালের সমান হয়েছে 👍';
    } else {
      comparison = 'গতকালকে ছুঁতে আর ${time(yesterday - today)} বাকি';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Study Progress')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          card([
            title('আজ: ${time(today)}'),
            LinearProgressIndicator(
              value: (today / goalSeconds).clamp(0.0, 1.0).toDouble(),
              minHeight: 10,
              color: purple,
            ),
            const SizedBox(height: 8),
            Text('Target: ${(Store.goal / 60).toStringAsFixed(Store.goal % 60 == 0 ? 0 : 1)} ঘণ্টা'),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: setTarget,
                icon: const Icon(Icons.edit),
                label: const Text('Target বদলান'),
              ),
            ),
            Text(comparison),
          ]),
          card([
            title('গত ৭ দিনের Bar Graph'),
            SizedBox(
              height: 180,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(compactTime(days[i]), style: const TextStyle(fontSize: 10)),
                          Container(
                            height: 130 * days[i] / maxDay + 2,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: i == 6 ? purple : const Color(0xFFB9A4F2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          Text(week[ago(6 - i).weekday - 1], style: const TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ]),
          card([
            title('সাপ্তাহিক তুলনা'),
            Text('গত ৭ দিন: ${time(thisWeek)}'),
            Text('তার আগের ৭ দিন: ${time(lastWeek)}'),
            if (lastWeek > 0)
              Text(thisWeek >= lastWeek
                  ? '${((thisWeek - lastWeek) * 100 / lastWeek).round()}% বেশি 📈'
                  : '${((lastWeek - thisWeek) * 100 / lastWeek).round()}% কম 📉')
            else
              const Text('আগের ৭ দিনের পর্যাপ্ত তথ্য নেই।'),
          ]),
          card([
            title('মাসিক তুলনা'),
            Text('এই মাস: ${time(thisMonth)}'),
            Text('গত মাস (পুরো): ${time(lastMonth)}'),
            Text('গত মাসের এই তারিখ পর্যন্ত: ${time(lastSameDate)}'),
            if (percent != null)
              Text(percent >= 0 ? '$percent% বেশি 📈' : '${percent.abs()}% কম 📉')
            else
              const Text('তুলনার জন্য গত মাসের এই তারিখ পর্যন্ত তথ্য নেই।'),
            const SizedBox(height: 8),
            title('গত ৬ মাসের পড়ার Graph'),
            monthGraph(),
          ]),
          card([
            title('Subject অনুযায়ী (গত ৭ দিন)'),
            if (sortedSubjects.isEmpty) const Text('এখনো কোনো হিসাব নেই।'),
            for (final entry in sortedSubjects)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(entry.key),
                trailing: Text(time(entry.value)),
              ),
          ]),
        ],
      ),
    );
  }
}
