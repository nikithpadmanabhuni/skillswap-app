import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';
import '../profile/skill_editor.dart';

/// First-run setup: who you are, what you teach, what you want to learn.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _name = TextEditingController();
  final _major = TextEditingController();
  final _bio = TextEditingController();
  final _roll = TextEditingController();
  List<Skill> _offered = [];
  List<Skill> _wanted = [];
  bool _busy = false;
  bool _prefilled = false;

  @override
  void dispose() {
    _name.dispose();
    _major.dispose();
    _bio.dispose();
    _roll.dispose();
    super.dispose();
  }

  void _prefill(UserDoc me) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = me.name;
    _major.text = me.major;
    _bio.text = me.bio;
    _roll.text = me.rollNumber;
    _offered = me.skillsOffered;
    _wanted = me.skillsWanted;
  }

  Future<void> _finish(UserDoc me) async {
    if (_name.text.trim().length < 2) {
      showSnack(context, 'Please enter your name.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(firestoreServiceProvider).saveProfile(
            me.id,
            name: _name.text.trim(),
            major: _major.text.trim(),
            bio: _bio.text.trim(),
            rollNumber: _roll.text.trim(),
            skillsOffered: _offered,
            skillsWanted: _wanted,
            onboarded: true,
          );
      // Router redirect sends the user home once onboarded == true.
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    if (me == null) {
      return const Scaffold(body: LoadingView());
    }
    _prefill(me);
    return Scaffold(
      appBar: AppBar(title: const Text('Set up your profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Welcome to SkillSwap Campus',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5, color: AppColors.ink),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tell your campus what you can teach and what you want to learn. Every session is free — reviews build your reputation.',
                style: TextStyle(color: AppColors.inkMuted, height: 1.45),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline_rounded)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _major,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Major / branch', prefixIcon: Icon(Icons.school_outlined)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _roll,
                decoration: const InputDecoration(labelText: 'Roll number (optional)', prefixIcon: Icon(Icons.badge_outlined)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _bio,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Short bio', hintText: 'A line or two about you…'),
              ),
              const SizedBox(height: 28),
              SkillListEditor(
                title: 'Skills I can teach',
                skills: _offered,
                offering: true,
                onChanged: (v) => setState(() => _offered = v),
              ),
              const SizedBox(height: 20),
              SkillListEditor(
                title: 'Skills I want to learn',
                skills: _wanted,
                offering: false,
                onChanged: (v) => setState(() => _wanted = v),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _busy ? null : () => _finish(me),
                child: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Start swapping'),
              ),
              const SizedBox(height: 12),
              Text(
                'Campus: $kCampus',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.hint, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
