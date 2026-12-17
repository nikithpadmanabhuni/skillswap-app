import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _shareSheet(SessionDoc session, UserDoc me) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickAndSend(session, me, images: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.attach_file_rounded),
              title: const Text('File'),
              subtitle: const Text('PDF, Word, Excel, PowerPoint, text · up to 10 MB'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickAndSend(session, me, images: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link_rounded),
              title: const Text('Link'),
              onTap: () {
                Navigator.pop(sheetContext);
                _shareLink(session, me);
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_on_rounded),
              title: const Text('Location'),
              subtitle: const Text('One-time location, only when you tap'),
              onTap: () {
                Navigator.pop(sheetContext);
                _shareLocation(session, me);
              },
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                'Only the two people in this chat can open shared files. Never share passwords, OTPs or bank details.',
                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndSend(SessionDoc session, UserDoc me, {required bool images}) async {
    final result = await FilePicker.platform.pickFiles(
      type: images ? FileType.image : FileType.custom,
      allowedExtensions: images ? null : ['pdf', 'txt', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx'],
      withData: true,
    );
    final file = result?.files.single;
    if (file == null || file.bytes == null || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(firestoreServiceProvider).sendFileMessage(session, me,
          name: file.name, bytes: file.bytes!);
    } on StateError catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Upload failed. Check your connection.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _shareLink(SessionDoc session, UserDoc me) async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Share a link'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(hintText: 'https://…'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Share'),
          ),
        ],
      ),
    );
    if (raw == null || raw.trim().isEmpty) return;
    try {
      await ref.read(firestoreServiceProvider).sendLinkMessage(session, me, raw);
    } on StateError catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not share that link.');
    }
  }

  Future<void> _shareLocation(SessionDoc session, UserDoc me) async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) showSnack(context, 'Location permission was not allowed, so nothing was shared.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      await ref
          .read(firestoreServiceProvider)
          .sendLocationMessage(session, me, pos.latitude, pos.longitude);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not share your location.');
    }
  }

  Future<void> _send(SessionDoc session, UserDoc me) async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _input.clear();
    try {
      await ref.read(firestoreServiceProvider).sendMessage(session, me, text);
    } catch (e) {
      if (mounted) {
        _input.text = text;
        showSnack(context, 'Message not sent. Check your connection.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final sessions = ref.watch(mySessionsProvider).valueOrNull ?? const [];
    final session = sessions.where((s) => s.id == widget.sessionId).firstOrNull;
    final threadAsync = ref.watch(threadProvider(widget.sessionId));

    final otherName = (me != null && session != null) ? session.otherName(me.id) : 'Chat';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            UserAvatar(name: otherName, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(otherName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  if (session != null)
                    Text(session.requestedSkillTitle,
                        style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (session != null)
            IconButton(
              icon: const Icon(Icons.info_outline_rounded),
              tooltip: 'Session details',
              onPressed: () => context.push('/sessions/${session.id}'),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: threadAsync.when(
              loading: () => const LoadingView(),
              error: (_, __) => const ErrorView(message: 'Could not load messages.'),
              data: (messages) {
                if (me == null) return const LoadingView();
                _scrollToBottom();
                if (messages.isEmpty) {
                  return const EmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Say hello!',
                    subtitle: 'Agree on a time and place for your session here.',
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final m = messages[i];
                    if (m.isSystemEvent) return _SystemBubble(text: m.text);
                    final mine = m.senderId == me.id;
                    return _Bubble(message: m, mine: mine);
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    tooltip: 'Share photo, file, link or location',
                    onPressed: (session == null || me == null || _sending)
                        ? null
                        : () => _shareSheet(session, me),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        hintText: 'Message…',
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onSubmitted: (_) {
                        if (session != null && me != null) _send(session, me);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: (session == null || me == null || _sending)
                        ? null
                        : () => _send(session, me),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(52, 52),
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    child: const Icon(Icons.send_rounded),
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

class _SystemBubble extends StatelessWidget {
  const _SystemBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.elevated,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
          ),
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});

  final MessageDoc message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: mine ? AppColors.brand : AppColors.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          border: mine ? null : Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Text(message.senderName,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.brand)),
            _AttachmentBody(message: message, mine: mine),
            const SizedBox(height: 3),
            Text(
              timeAgo(message.timestamp),
              style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : AppColors.hint),
            ),
          ],
        ),
      ),
    );
  }
}


class _AttachmentBody extends StatelessWidget {
  const _AttachmentBody({required this.message, required this.mine});

  final MessageDoc message;
  final bool mine;

  Future<void> _open(String? url) async {
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final fg = mine ? Colors.white : AppColors.ink;
    final style = TextStyle(color: fg, height: 1.4);
    switch (message.kind) {
      case 'image':
        final url = message.attachmentDownloadUrl;
        if (url == null) return Text('📷 Photo (unavailable)', style: style);
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: url.startsWith('data:')
              ? Image.memory(base64Decode(url.split(',').last),
                  width: 240, fit: BoxFit.cover)
              : Image.network(url, width: 240, fit: BoxFit.cover),
        );
      case 'file':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => _open(message.attachmentDownloadUrl),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.attach_file_rounded, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(message.attachmentName ?? 'Shared file',
                        style: style.copyWith(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Text('Tap to download · only open files from people you trust.',
                style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : AppColors.hint)),
          ],
        );
      case 'link':
        return InkWell(
          onTap: () => _open(message.attachmentUrl),
          child: Text('🔗 ${message.attachmentUrl ?? message.text}',
              style: style.copyWith(decoration: TextDecoration.underline)),
        );
      case 'location':
        return InkWell(
          onTap: () => _open(
              'https://www.google.com/maps?q=${message.attachmentLat},${message.attachmentLng}'),
          child: Text('📍 Shared location\n${message.attachmentLabel ?? message.text}',
              style: style.copyWith(decoration: TextDecoration.underline)),
        );
      default:
        return Text(message.text, style: style);
    }
  }
}
