import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String appName = 'MUDARIS';
const String appTagline = 'A small gradebook for a teacher';
const String appDesc = 'Students, their marks, and the average of each one and of the class. For a tutor or a teacher keeping marks on a phone.';
const String appDescAr = 'الطلبة ودرجاتهم ومتوسط كل واحد ومتوسط الفصل. لمدرّس أو مدرّس خصوصي بيسجل الدرجات على الموبايل.';
const String developer = 'احمد عصام محمد توفيق حسن';
const Color seed = Color(0xFFFFB020);

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: seed, useMaterial3: true, brightness: Brightness.dark),
        home: const HomePage(),
      );
}

/// Tiny JSON store on the device. Nothing leaves the phone.
class Store {
  static Future<List<Map<String, dynamic>>> load(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<void> save(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }

  static Future<String> getStr(String key, [String fallback = '']) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key) ?? fallback;
  }

  static Future<void> setStr(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }
}

void showAbout(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(appName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(appDesc),
            const SizedBox(height: 10),
            Text(appDescAr, textDirection: TextDirection.rtl, style: const TextStyle(height: 1.7)),
            const Divider(height: 26),
            const Text('DEVELOPER', style: TextStyle(fontSize: 11, letterSpacing: 1.4)),
            const SizedBox(height: 4),
            const Text(developer, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Free, works offline, no account, no ads.', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
      actions: <Widget>[TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close'))],
    ),
  );
}

Widget panel(String title, Widget child, {String? note}) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            child,
            if (note != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(note, style: const TextStyle(fontSize: 12, color: Colors.white60)),
            ],
          ],
        ),
      ),
    );

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
List<Map<String, dynamic>> students = <Map<String, dynamic>>[];
bool ready = false;
static const String storeKey = 'mudaris_students';

@override
void initState() {
  super.initState();
  _load();
}

Future<void> _load() async {
  final List<Map<String, dynamic>> data = await Store.load(storeKey);
  setState(() {
    students = data;
    ready = true;
  });
}

Future<void> _persist() async {
  await Store.save(storeKey, students);
}

double _avg(Map<String, dynamic> s) {
  final List<dynamic> m = (s['marks'] as List<dynamic>?) ?? <dynamic>[];
  if (m.isEmpty) return 0;
  double t = 0;
  for (final dynamic v in m) {
    t += (v as num).toDouble();
  }
  return t / m.length;
}

Future<void> _addStudent() async {
  final TextEditingController c = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Add a student'),
      content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Name')),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (c.text.trim().isEmpty) return;
            setState(() => students.add(<String, dynamic>{'name': c.text.trim(), 'marks': <double>[]}));
            Navigator.of(ctx).pop();
            _persist();
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
}

Future<void> _addMark(Map<String, dynamic> s) async {
  final TextEditingController c = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: Text('Mark for ${s['name']}'),
      content: TextField(controller: c, autofocus: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Mark out of 100')),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final double? v = double.tryParse(c.text);
            if (v == null) return;
            setState(() {
              final List<dynamic> m = (s['marks'] as List<dynamic>?) ?? <dynamic>[];
              m.add(v);
              s['marks'] = m;
            });
            Navigator.of(ctx).pop();
            _persist();
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
}

@override
Widget build(BuildContext context) {
  double classTotal = 0;
  for (final Map<String, dynamic> s in students) {
    classTotal += _avg(s);
  }
  final double classAvg = students.isEmpty ? 0 : classTotal / students.length;
  return Scaffold(
    appBar: AppBar(
      title: const Text(appName),
      actions: <Widget>[IconButton(onPressed: () => showAbout(context), icon: const Icon(Icons.info_outline))],
    ),
    floatingActionButton: FloatingActionButton(onPressed: _addStudent, child: const Icon(Icons.person_add_alt)),
    body: !ready
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: <Widget>[
              panel('Class', Text('${students.length} students · class average ${classAvg.toStringAsFixed(1)}', style: const TextStyle(fontSize: 15))),
              for (final Map<String, dynamic> s in students)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('${s['name']}'),
                    subtitle: Text('${((s['marks'] as List<dynamic>?) ?? <dynamic>[]).map((dynamic v) => (v as num).toStringAsFixed(0)).join(' · ')}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(_avg(s).toStringAsFixed(1), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _addMark(s)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            setState(() => students.remove(s));
                            _persist();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );
}
}
