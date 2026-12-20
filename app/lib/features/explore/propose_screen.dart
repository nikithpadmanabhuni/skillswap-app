import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

/// Propose a free swap session with a peer.
class ProposeScreen extends ConsumerStatefulWidget {
  const ProposeScreen({super.key, required this.userId, this.preselectedSkill});

  final String userId;
  final String? preselectedSkill;

  @override
  ConsumerState<ProposeScreen> createState() => _ProposeScreenState();
}

class _ProposeScreenState extends ConsumerState<ProposeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _location = TextEditingController();
  final _notes = TextEditingController();
  String? _skillTitle;
  String? _offeredTitle;
  DateTime? _when;
  double _duration = 1;
  bool _busy = false;

  @override
  void dispose() {
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 16, minute: 0));
    if (time == null) return;
    setState(() => _when = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _submit() async {
    final me = ref.read(myProfileProvider).valueOrNull;
    final profiles = ref.read(publicProfilesProvider).valueOrNull ?? const [];
    final peer = profiles.where((p) => p.id == widget.userId).firstOrNull;
    if (me == null || peer == null) return;
    if (_skillTitle == null) {
      showSnack(context, 'Choose the skill you want to learn.');
      return;
    }
    setState(() => _busy = true);
    try {
      final id = await ref.read(firestoreServiceProvider).createSession(
            requester: me,
            providerId: peer.id,
            providerName: peer.name,
            requestedSkillTitle: _skillTitle!,
            offeredSkillTitle: _offeredTitle,
            scheduledDateTime: _when?.toUtc().toIso8601String(),
            location: _location.text.trim(),
            durationHours: _duration,
            notes: _notes.text.trim(),
          );
      if (mounted) {
        showSnack(context, 'Swap request sent to ${peer.name}!');
        context.go('/sessions/$id');
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Could not send request: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final profiles = ref.watch(publicProfilesProvider).valueOrNull ?? const [];
    final peer = profiles.where((p) => p.id == widget.userId).firstOrNull;

    if (peer == null) {
      return Scaffold(appBar: AppBar(title: const Text('Propose a swap')), body: const LoadingView());
    }
    _skillTitle ??= widget.preselectedSkill ??
        (peer.skillsOffered.isNotEmpty ? peer.skillsOffered.first.title : null);

    return Scaffold(
      appBar: AppBar(title: Text('Swap with ${peer.name}')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    UserAvatar(name: peer.name, avatarUrl: peer.avatarUrl, size: 56),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(peer.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                          Text(peer.major.isEmpty ? peer.campus : '${peer.major} · ${peer.campus}',
                              style: const TextStyle(color: AppColors.inkMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text('I want to learn', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 10),
                if (peer.skillsOffered.isEmpty)
                  const Text('This student has not listed teaching skills yet.', style: TextStyle(color: AppColors.hint))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in peer.skillsOffered)
                        ChoiceChip(
                          label: Text('${s.title} · ${kLevelLabels[s.level] ?? s.level}'),
                          selected: _skillTitle == s.title,
                          onSelected: (_) => setState(() => _skillTitle = s.title),
                        ),
                    ],
                  ),
                const SizedBox(height: 22),
                const Text('In return, I can teach (optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 10),
                if (me == null || me.skillsOffered.isEmpty)
                  const Text('Add teaching skills on your profile to offer a swap back.', style: TextStyle(color: AppColors.hint))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in me.skillsOffered)
                        ChoiceChip(
                          label: Text(s.title),
                          selected: _offeredTitle == s.title,
                          onSelected: (sel) => setState(() => _offeredTitle = sel ? s.title : null),
                        ),
                    ],
                  ),
                const SizedBox(height: 22),
                const Text('When? (optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _pickWhen,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(_when == null ? 'Pick date & time' : DateFormat('EEE d MMM, h:mm a').format(_when!)),
                ),
                const SizedBox(height: 18),
                const Text('Duration', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Slider(
                        value: _duration,
                        min: 0.5,
                        max: 4,
                        divisions: 7,
                        label: '${fmtHours(_duration)}h',
                        activeColor: AppColors.brand,
                        onChanged: (v) => setState(() => _duration = v),
                      ),
                    ),
                    Text('${fmtHours(_duration)} hour${_duration == 1 ? '' : 's'}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.brand)),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _location,
                  decoration: const InputDecoration(labelText: 'Location (optional)', hintText: 'e.g. Block C, Room 204', prefixIcon: Icon(Icons.place_outlined)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notes,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Notes (optional)', hintText: 'Anything they should know?'),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(_busy ? 'Sending…' : 'Send swap request — free'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
