import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';
import 'skill_editor.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _name = TextEditingController();
  final _major = TextEditingController();
  final _bio = TextEditingController();
  final _roll = TextEditingController();
  final _phone = TextEditingController();
  final _availability = TextEditingController();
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
    _phone.dispose();
    _availability.dispose();
    super.dispose();
  }

  Future<void> _prefill(UserDoc me) async {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = me.name;
    _major.text = me.major;
    _bio.text = me.bio;
    _roll.text = me.rollNumber;
    _availability.text = me.availability.join(', ');
    _offered = List.of(me.skillsOffered);
    _wanted = List.of(me.skillsWanted);
    final contact = await ref.read(firestoreServiceProvider).getPrivateContact(me.id);
    if (mounted && contact != null) {
      _phone.text = (contact['phoneNumber'] ?? '') as String;
    }
  }

  Future<void> _save(UserDoc me) async {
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
            phoneNumber: _phone.text.trim(),
            skillsOffered: _offered,
            skillsWanted: _wanted,
            availability: _availability.text
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList(),
          );
      if (mounted) {
        showSnack(context, 'Profile saved!');
        Navigator.of(context).pop();
      }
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
      return Scaffold(appBar: AppBar(title: const Text('Edit profile')), body: const LoadingView());
    }
    _prefill(me);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                decoration: const InputDecoration(labelText: 'Roll number', prefixIcon: Icon(Icons.badge_outlined)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (private)',
                  helperText: 'Only you can see this. Never shown to other students.',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _bio,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Short bio'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _availability,
                decoration: const InputDecoration(
                  labelText: 'Availability',
                  hintText: 'e.g. Weekday evenings, Sunday mornings',
                  helperText: 'Separate with commas.',
                  prefixIcon: Icon(Icons.schedule_outlined),
                ),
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
                onPressed: _busy ? null : () => _save(me),
                child: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Save changes'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your name, skills and reputation are visible to other students. Email and phone stay private.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.hint, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
