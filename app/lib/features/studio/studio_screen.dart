import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Study Studio — solo learning tools that work fully offline, with no
/// account and no other users needed: focus timer, flashcards, skill
/// roadmaps and daily goals. All progress is saved on the device.
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  int _focusSessions = 0;
  int _focusMinutes = 0;
  int _cardsKnown = 0;
  int _goalsDone = 0;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _focusSessions = prefs.getInt('studio_focus_sessions') ?? 0;
      _focusMinutes = prefs.getInt('studio_focus_minutes') ?? 0;
      _cardsKnown = prefs.getInt('studio_cards_known') ?? 0;
      _goalsDone = prefs.getInt('studio_goals_done') ?? 0;
      _streak = prefs.getInt('studio_streak') ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Studio')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.brand, AppColors.ocean],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Learn solo, anytime',
                  style: TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Focus timer, flashcards, skill roadmaps and daily goals — '
                  'works offline, no account needed.',
                  style: TextStyle(color: Colors.white70, height: 1.45),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatChip(icon: Icons.timer_rounded, label: '$_focusSessions focus sessions'),
                    _StatChip(icon: Icons.schedule_rounded, label: '$_focusMinutes focus min'),
                    _StatChip(icon: Icons.style_rounded, label: '$_cardsKnown cards known'),
                    _StatChip(icon: Icons.flag_rounded, label: '$_goalsDone goals done'),
                    _StatChip(icon: Icons.local_fire_department_rounded, label: '$_streak day streak'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _ToolCard(
            icon: Icons.timer_rounded,
            color: AppColors.brand,
            title: 'Focus Timer',
            subtitle: 'Pomodoro-style deep-work timer with presets and session tracking.',
            onTap: () async {
              await context.push('/studio/focus');
              _load();
            },
          ),
          _ToolCard(
            icon: Icons.style_rounded,
            color: AppColors.violet,
            title: 'Flashcards',
            subtitle: 'Built-in decks for coding, English and maths — plus your own cards.',
            onTap: () async {
              await context.push('/studio/flashcards');
              _load();
            },
          ),
          _ToolCard(
            icon: Icons.route_rounded,
            color: AppColors.ocean,
            title: 'Skill Roadmaps',
            subtitle: '7-day step-by-step plans for Flutter, Python, web, DSA and more.',
            onTap: () async {
              await context.push('/studio/roadmaps');
              _load();
            },
          ),
          _ToolCard(
            icon: Icons.flag_rounded,
            color: AppColors.emerald,
            title: 'Daily Goals',
            subtitle: 'Plan today\'s learning goals, tick them off, build a streak.',
            onTap: () async {
              await context.push('/studio/goals');
              _load();
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'Tip: pair Study Studio with a swap session — practise solo here, '
            'then teach or learn with a student from Explore.',
            style: TextStyle(color: AppColors.inkMuted, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          title: Text(title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle, style: const TextStyle(height: 1.4)),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// Records a learning activity for today and updates the day streak.
Future<void> recordStudioActivity() async {
  final prefs = await SharedPreferences.getInstance();
  final today = DateTime.now();
  final todayKey = '${today.year}-${today.month}-${today.day}';
  final last = prefs.getString('studio_last_active');
  if (last == todayKey) return;
  final yesterday = today.subtract(const Duration(days: 1));
  final yesterdayKey = '${yesterday.year}-${yesterday.month}-${yesterday.day}';
  final streak = last == yesterdayKey ? (prefs.getInt('studio_streak') ?? 0) + 1 : 1;
  await prefs.setInt('studio_streak', streak);
  await prefs.setString('studio_last_active', todayKey);
}

// ---------------------------------------------------------------------------
// Focus Timer
// ---------------------------------------------------------------------------

class FocusTimerScreen extends StatefulWidget {
  const FocusTimerScreen({super.key});

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen> {
  static const _presets = [15, 25, 45, 60];
  int _totalSeconds = 25 * 60;
  int _remaining = 25 * 60;
  Timer? _timer;
  bool _running = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setPreset(int minutes) {
    _timer?.cancel();
    setState(() {
      _totalSeconds = minutes * 60;
      _remaining = _totalSeconds;
      _running = false;
    });
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_remaining <= 1) {
        _timer?.cancel();
        final minutes = _totalSeconds ~/ 60;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
            'studio_focus_sessions', (prefs.getInt('studio_focus_sessions') ?? 0) + 1);
        await prefs.setInt(
            'studio_focus_minutes', (prefs.getInt('studio_focus_minutes') ?? 0) + minutes);
        await recordStudioActivity();
        if (!mounted) return;
        setState(() {
          _remaining = 0;
          _running = false;
        });
        showSnack(context, 'Focus session complete — $minutes minutes. Well done!');
      } else {
        setState(() => _remaining--);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _remaining = _totalSeconds;
      _running = false;
    });
  }

  String get _label {
    final m = (_remaining ~/ 60).toString().padLeft(2, '0');
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalSeconds == 0 ? 0.0 : 1 - (_remaining / _totalSeconds);
    return Scaffold(
      appBar: AppBar(title: const Text('Focus Timer')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Wrap(
              spacing: 10,
              children: [
                for (final p in _presets)
                  ChoiceChip(
                    label: Text('$p min'),
                    selected: _totalSeconds == p * 60,
                    onSelected: (_) => _setPreset(p),
                  ),
              ],
            ),
            const Spacer(),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 240,
                  height: 240,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 14,
                    backgroundColor: AppColors.elevated,
                    color: AppColors.brand,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_label,
                        style: const TextStyle(
                            fontSize: 54, fontWeight: FontWeight.w900, letterSpacing: -1)),
                    Text(_running ? 'Stay focused…' : 'Ready when you are',
                        style: const TextStyle(color: AppColors.inkMuted)),
                  ],
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _remaining == 0 ? _reset : _toggle,
                    icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    label: Text(_remaining == 0
                        ? 'Start again'
                        : _running
                            ? 'Pause'
                            : 'Start focus'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Put your phone face-down, pick one task, and work until the timer ends. '
              'Completed sessions are saved to your Study Studio stats.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.inkMuted, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Flashcards
// ---------------------------------------------------------------------------

class _Card {
  const _Card(this.front, this.back);
  final String front;
  final String back;
}

const Map<String, List<_Card>> _builtInDecks = {
  'Coding basics': [
    _Card('What is a variable?', 'A named place in memory that stores a value which can change.'),
    _Card('What does HTTP stand for?', 'HyperText Transfer Protocol — how browsers and servers talk.'),
    _Card('Array vs list?', 'An array has a fixed size in many languages; a list can grow and shrink.'),
    _Card('What is a function?', 'A reusable block of code that takes input and can return output.'),
    _Card('What is Git?', 'A version-control system that tracks changes in your code.'),
    _Card('SQL primary key?', 'A column (or set) that uniquely identifies each row in a table.'),
    _Card('What is an API?', 'A defined way for two programs to request and exchange data.'),
    _Card('Loop types?', 'for, while and do-while — they repeat code while a condition holds.'),
  ],
  'English speaking': [
    _Card('Introduce yourself', 'My name is … I am a student, and I am learning web and app development.'),
    _Card('Ask for help politely', 'Could you please help me with this? I would really appreciate it.'),
    _Card('Agree with someone', 'I completely agree with you because …'),
    _Card('Disagree politely', 'I see your point, but I think …'),
    _Card('Talk about your goal', 'My goal is to become a skilled developer and build useful products.'),
    _Card('Ask someone to repeat', 'Sorry, could you please repeat that slowly?'),
    _Card('Thank someone', 'Thank you so much for your time and guidance.'),
    _Card('End a conversation', 'It was great talking to you. Let us catch up again soon.'),
  ],
  'Maths quick fire': [
    _Card('15% of 200?', '30'),
    _Card('Square root of 144?', '12'),
    _Card('7 × 8?', '56'),
    _Card('Next prime after 13?', '17'),
    _Card('Area of a circle?', 'π × r²'),
    _Card('25² ?', '625'),
    _Card('Half of 3/4?', '3/8'),
    _Card('Angles in a triangle sum to?', '180 degrees'),
  ],
};

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  String _deckName = 'Coding basics';
  List<_Card> _custom = [];
  int _index = 0;
  bool _flipped = false;
  int _knownThisRound = 0;

  List<_Card> get _deck =>
      _deckName == 'My cards' ? _custom : (_builtInDecks[_deckName] ?? []);

  @override
  void initState() {
    super.initState();
    _loadCustom();
  }

  Future<void> _loadCustom() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('studio_custom_cards');
    if (raw == null || !mounted) return;
    final list = (jsonDecode(raw) as List)
        .map((e) => _Card(e['f'] as String, e['b'] as String))
        .toList();
    setState(() => _custom = list);
  }

  Future<void> _saveCustom() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'studio_custom_cards',
      jsonEncode(_custom.map((c) => {'f': c.front, 'b': c.back}).toList()),
    );
  }

  void _selectDeck(String name) {
    setState(() {
      _deckName = name;
      _index = 0;
      _flipped = false;
      _knownThisRound = 0;
    });
  }

  Future<void> _answer(bool known) async {
    if (known) {
      _knownThisRound++;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
          'studio_cards_known', (prefs.getInt('studio_cards_known') ?? 0) + 1);
      await recordStudioActivity();
    }
    if (!mounted) return;
    if (_index + 1 >= _deck.length) {
      showSnack(context,
          'Deck complete — you knew $_knownThisRound of ${_deck.length} cards.');
      setState(() {
        _index = 0;
        _flipped = false;
        _knownThisRound = 0;
      });
    } else {
      setState(() {
        _index++;
        _flipped = false;
      });
    }
  }

  Future<void> _addCard() async {
    final front = TextEditingController();
    final back = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add your flashcard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: front,
                decoration: const InputDecoration(labelText: 'Question (front)')),
            const SizedBox(height: 12),
            TextField(
                controller: back,
                decoration: const InputDecoration(labelText: 'Answer (back)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok == true && front.text.trim().isNotEmpty && back.text.trim().isNotEmpty) {
      setState(() {
        _custom = [..._custom, _Card(front.text.trim(), back.text.trim())];
        _deckName = 'My cards';
        _index = 0;
        _flipped = false;
      });
      await _saveCustom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final deck = _deck;
    return Scaffold(
      appBar: AppBar(title: const Text('Flashcards')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCard,
        icon: const Icon(Icons.add_rounded),
        label: const Text('My card'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final name in [..._builtInDecks.keys, 'My cards'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(name),
                        selected: _deckName == name,
                        onSelected: (_) => _selectDeck(name),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (deck.isEmpty)
              const Expanded(
                child: EmptyState(
                  icon: Icons.style_outlined,
                  title: 'No cards yet',
                  subtitle: 'Tap "My card" to create your first flashcard.',
                ),
              )
            else ...[
              Text('Card ${_index + 1} of ${deck.length} · known this round: $_knownThisRound',
                  style: const TextStyle(color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _flipped = !_flipped),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _flipped
                            ? [AppColors.emerald, AppColors.ocean]
                            : [AppColors.violet, AppColors.brand],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_flipped ? 'ANSWER' : 'QUESTION',
                            style: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2)),
                        const SizedBox(height: 16),
                        Text(
                          _flipped ? deck[_index].back : deck[_index].front,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1.35),
                        ),
                        const SizedBox(height: 20),
                        const Text('Tap card to flip',
                            style: TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _answer(false),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Review again'),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _answer(true),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('I know this'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 70),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Skill Roadmaps
// ---------------------------------------------------------------------------

const Map<String, List<String>> _roadmaps = {
  'Flutter apps': [
    'Day 1: Install Flutter, run your first app, learn widgets',
    'Day 2: Layouts — Row, Column, Stack, ListView',
    'Day 3: Navigation and passing data between screens',
    'Day 4: Forms, validation and local state with setState',
    'Day 5: Fetch data from a free REST API and show a list',
    'Day 6: Save data on device and add a simple login screen',
    'Day 7: Polish UI, build a release APK, share it with a friend',
  ],
  'Python': [
    'Day 1: Variables, data types, input and print',
    'Day 2: Conditions and loops with small programs',
    'Day 3: Functions and lists/dictionaries',
    'Day 4: Strings, files and error handling',
    'Day 5: Classes and objects basics',
    'Day 6: Build a mini project — to-do or expense tracker',
    'Day 7: Revise, solve 10 practice questions, plan week 2',
  ],
  'Web development': [
    'Day 1: HTML structure — headings, links, images, forms',
    'Day 2: CSS — colours, spacing, flexbox layout',
    'Day 3: Responsive design and media queries',
    'Day 4: JavaScript basics — variables, events, DOM',
    'Day 5: Fetch API data and render cards',
    'Day 6: Build and deploy a personal portfolio page',
    'Day 7: Add SEO basics and share your live link',
  ],
  'DSA & interviews': [
    'Day 1: Arrays — traversal, max/min, two pointers',
    'Day 2: Strings — reverse, palindrome, frequency count',
    'Day 3: Hash maps and sets for fast lookup',
    'Day 4: Sorting and binary search',
    'Day 5: Linked lists and stacks/queues',
    'Day 6: Recursion basics and pattern problems',
    'Day 7: Mock test — 5 problems in 60 minutes',
  ],
  'English speaking': [
    'Day 1: Introduce yourself in 5 sentences, record it',
    'Day 2: Talk about your daily routine for 2 minutes',
    'Day 3: Describe your favourite project or hobby',
    'Day 4: Learn 20 useful daily phrases and use them',
    'Day 5: Answer "Tell me about yourself" like an interview',
    'Day 6: Speak on one topic for 3 minutes without stopping',
    'Day 7: Record again and compare with Day 1',
  ],
  'Machine learning': [
    'Day 1: What ML is — supervised vs unsupervised',
    'Day 2: Python refresher with NumPy basics',
    'Day 3: Data cleaning with Pandas',
    'Day 4: Train/test split and simple regression',
    'Day 5: Classification with a decision tree',
    'Day 6: Evaluate accuracy and fix common errors',
    'Day 7: Mini project — predict from a small dataset',
  ],
};

class RoadmapsScreen extends StatefulWidget {
  const RoadmapsScreen({super.key});

  @override
  State<RoadmapsScreen> createState() => _RoadmapsScreenState();
}

class _RoadmapsScreenState extends State<RoadmapsScreen> {
  String _skill = 'Flutter apps';
  Map<String, List<bool>> _done = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('studio_roadmaps');
    if (!mounted) return;
    if (raw != null) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _done = decoded.map(
            (k, v) => MapEntry(k, (v as List).map((e) => e == true).toList()));
      });
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studio_roadmaps', jsonEncode(_done));
  }

  List<bool> _stepsFor(String skill) {
    final steps = _roadmaps[skill]!;
    final saved = _done[skill];
    if (saved != null && saved.length == steps.length) return saved;
    return List<bool>.filled(steps.length, false);
  }

  @override
  Widget build(BuildContext context) {
    final steps = _roadmaps[_skill]!;
    final done = _stepsFor(_skill);
    final doneCount = done.where((d) => d).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Skill Roadmaps')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final name in _roadmaps.keys)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(name),
                      selected: _skill == name,
                      onSelected: (_) => setState(() => _skill = name),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('$_skill — 7-day plan',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: steps.isEmpty ? 0 : doneCount / steps.length,
            minHeight: 10,
            borderRadius: BorderRadius.circular(999),
            backgroundColor: AppColors.elevated,
            color: AppColors.ocean,
          ),
          const SizedBox(height: 6),
          Text('$doneCount of ${steps.length} days complete',
              style: const TextStyle(color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: CheckboxListTile(
                  value: done[i],
                  onChanged: (v) async {
                    final updated = [...done];
                    updated[i] = v ?? false;
                    setState(() => _done = {..._done, _skill: updated});
                    await _save();
                    if (v == true) await recordStudioActivity();
                  },
                  title: Text(
                    steps[i],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: done[i] ? TextDecoration.lineThrough : null,
                      color: done[i] ? AppColors.inkMuted : AppColors.ink,
                    ),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Finish a day, tick it off, then find a student in Explore to practise '
            'the same skill together — teaching locks in what you learned.',
            style: TextStyle(color: AppColors.inkMuted, height: 1.45),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Daily Goals
// ---------------------------------------------------------------------------

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final _input = TextEditingController();
  List<Map<String, dynamic>> _goals = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('studio_goals');
    if (raw == null || !mounted) return;
    setState(() {
      _goals = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studio_goals', jsonEncode(_goals));
  }

  Future<void> _add() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _goals = [
        {'t': text, 'done': false, 'id': Random().nextInt(1 << 30)},
        ..._goals,
      ];
      _input.clear();
    });
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = _goals.where((g) => g['done'] == true).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Goals')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: const InputDecoration(
                      labelText: 'Today I will learn…',
                      hintText: 'e.g. Flutter layouts for 30 minutes',
                    ),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(onPressed: _add, child: const Text('Add')),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _goals.isEmpty
                  ? 'Add your first goal for today.'
                  : '$doneCount of ${_goals.length} goals complete',
              style: const TextStyle(color: AppColors.inkMuted, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _goals.isEmpty
                  ? const EmptyState(
                      icon: Icons.flag_outlined,
                      title: 'No goals yet',
                      subtitle: 'Small daily goals build big skills. Add one above.',
                    )
                  : ListView.builder(
                      itemCount: _goals.length,
                      itemBuilder: (context, i) {
                        final goal = _goals[i];
                        final done = goal['done'] == true;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: CheckboxListTile(
                              value: done,
                              onChanged: (v) async {
                                setState(() => _goals[i] = {...goal, 'done': v ?? false});
                                await _save();
                                if (v == true) {
                                  final prefs = await SharedPreferences.getInstance();
                                  await prefs.setInt('studio_goals_done',
                                      (prefs.getInt('studio_goals_done') ?? 0) + 1);
                                  await recordStudioActivity();
                                }
                              },
                              title: Text(
                                goal['t'] as String,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  decoration: done ? TextDecoration.lineThrough : null,
                                  color: done ? AppColors.inkMuted : AppColors.ink,
                                ),
                              ),
                              secondary: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () async {
                                  setState(() => _goals = [..._goals]..removeAt(i));
                                  await _save();
                                },
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
