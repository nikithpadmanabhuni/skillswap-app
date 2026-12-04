import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models.dart';

String newSkillId() => 'skill-${DateTime.now().microsecondsSinceEpoch}';

/// Bottom-sheet form to add or edit one skill. Returns the skill or null.
Future<Skill?> showSkillEditor(BuildContext context, {Skill? existing, required bool offering}) {
  return showModalBottomSheet<Skill>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SkillEditorSheet(existing: existing, offering: offering),
  );
}

class _SkillEditorSheet extends StatefulWidget {
  const _SkillEditorSheet({this.existing, required this.offering});

  final Skill? existing;
  final bool offering;

  @override
  State<_SkillEditorSheet> createState() => _SkillEditorSheetState();
}

class _SkillEditorSheetState extends State<_SkillEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late String _category;
  late String _level;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _description = TextEditingController(text: widget.existing?.description ?? '');
    _category = widget.existing?.category ?? 'tech';
    _level = widget.existing?.level ?? 'intermediate';
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? (widget.offering ? 'Add a skill you can teach' : 'Add a skill you want to learn')
                  : 'Edit skill',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Skill name', hintText: 'e.g. Guitar, Python, Spanish'),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the skill name' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: kSkillCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(kCategoryLabels[c]!)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? 'tech'),
            ),
            const SizedBox(height: 14),
            SegmentedButton<String>(
              segments: kSkillLevels
                  .map((l) => ButtonSegment(value: l, label: Text(kLevelLabels[l]!)))
                  .toList(),
              selected: {_level},
              onSelectionChanged: (s) => setState(() => _level = s.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: AppColors.brand.withValues(alpha: 0.14),
                selectedForegroundColor: AppColors.brand,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'What will you cover? What level are you at?',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.of(context).pop(Skill(
                  id: widget.existing?.id ?? newSkillId(),
                  title: _title.text.trim(),
                  category: _category,
                  level: _level,
                  description: _description.text.trim(),
                  isOffering: widget.offering,
                ));
              },
              child: Text(widget.existing == null ? 'Add skill' : 'Save skill'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Editable list of skills with add / edit / remove — used in onboarding
/// and profile editing.
class SkillListEditor extends StatelessWidget {
  const SkillListEditor({
    super.key,
    required this.title,
    required this.skills,
    required this.offering,
    required this.onChanged,
  });

  final String title;
  final List<Skill> skills;
  final bool offering;
  final ValueChanged<List<Skill>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
            TextButton.icon(
              onPressed: () async {
                final skill = await showSkillEditor(context, offering: offering);
                if (skill != null) onChanged([...skills, skill]);
              },
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Add'),
            ),
          ],
        ),
        if (skills.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              offering ? 'No skills yet — add what you can teach.' : 'No skills yet — add what you want to learn.',
              style: const TextStyle(color: AppColors.hint),
            ),
          )
        else
          ...skills.map(
            (s) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${kCategoryLabels[s.category] ?? s.category} · ${kLevelLabels[s.level] ?? s.level}${s.description.isEmpty ? '' : '\n${s.description}'}'),
                isThreeLine: s.description.isNotEmpty,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () async {
                        final edited = await showSkillEditor(context, existing: s, offering: offering);
                        if (edited != null) {
                          onChanged(skills.map((x) => x.id == s.id ? edited : x).toList());
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.danger),
                      onPressed: () => onChanged(skills.where((x) => x.id != s.id).toList()),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
