import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/theme.dart';
import '../../state/providers.dart';

/// Help assistant — same real-AI relay as the website, scripted fallback.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});
  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _Msg {
  _Msg(this.fromUser, this.text);
  final bool fromUser;
  final String text;
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _ctrl = TextEditingController();
  final _msgs = <_Msg>[
    _Msg(false,
        'Hi! Ask me about your matches, sessions, reviews, or how SkillSwap works. Chat opens after a request is accepted — photos and files work there.'),
  ];
  bool _busy = false;

  Future<void> _ask(String raw) async {
    final q = raw.trim();
    if (q.isEmpty || _busy) return;
    _ctrl.clear();
    setState(() {
      _msgs.add(_Msg(true, q));
      _busy = true;
    });
    var reply = '';
    try {
      final me = ref.read(myProfileProvider).valueOrNull;
      final peers = peersExcept(ref.read(publicProfilesProvider).valueOrNull ?? const [], me?.id);
      final matches = me == null ? const [] : computeMatches(me, peers);
      final context = me == null
          ? ''
          : 'Name ${me.name}; teaches ${me.skillsOffered.map((s) => s.title).join(', ')}; '
              'wants ${me.skillsWanted.map((s) => s.title).join(', ')}; '
              'rating ${me.rating} (${me.reviewCount} reviews); '
              '${matches.isEmpty ? 'no matches yet' : 'best match ${matches.first.peer.name} ${matches.first.matchPercentage}% (${matches.first.reasoning})'}';
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      final r = await http
          .post(Uri.parse('https://skillswap-push.vercel.app/api/assistant'),
              headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
              body: jsonEncode({'message': q, 'context': context}))
          .timeout(const Duration(seconds: 30));
      if (r.statusCode == 200) reply = (jsonDecode(r.body)['reply'] ?? '') as String;
    } catch (_) {
      reply = '';
    }
    if (reply.isEmpty) reply = _fallback(q);
    if (!mounted) return;
    setState(() {
      _msgs.add(_Msg(false, reply));
      _busy = false;
    });
  }

  String _fallback(String q) {
    final t = q.toLowerCase();
    if (t.contains('match')) {
      return 'Open Explore → Matching. Mutual swaps (you teach each other) come first. Add skills you teach and want on your profile to get better matches.';
    }
    if (t.contains('chat') || t.contains('photo') || t.contains('file')) {
      return 'Send a request from a student profile. After they accept, chat opens in Messages — you can send photos, files, links and location there. No video call.';
    }
    if (t.contains('session') || t.contains('request') || t.contains('accept')) {
      return 'Propose a session from a profile, the other student accepts or declines, then you schedule, meet, complete and review. Everything is free.';
    }
    if (t.contains('review') || t.contains('rating')) {
      return 'After a completed session both students leave a review. 4–5 stars show publicly; ratings build your reputation.';
    }
    return 'I could not reach the AI service just now. I can still answer about matches, sessions, chat and reviews — try one of those.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help assistant')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _msgs.length + (_busy ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == _msgs.length) {
                  return const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Thinking…', style: TextStyle(color: AppColors.inkMuted)),
                  );
                }
                final m = _msgs[i];
                return Align(
                  alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                    decoration: BoxDecoration(
                      color: m.fromUser ? AppColors.brand : AppColors.elevated,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(m.text,
                        style: TextStyle(
                            color: m.fromUser ? Colors.white : AppColors.ink, height: 1.35)),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: const InputDecoration(hintText: 'Ask about matches, sessions…'),
                      onSubmitted: _ask,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _busy ? null : () => _ask(_ctrl.text),
                    child: const Text('Ask'),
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
