import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/habit.dart';
import '../../shared/widgets/pebble_motion.dart';

class HabitEditorResult {
  const HabitEditorResult({
    this.draft,
    this.deleteRequested = false,
    this.toggleArchiveRequested = false,
  });

  final HabitDraft? draft;
  final bool deleteRequested;
  final bool toggleArchiveRequested;
}

Future<HabitEditorResult?> showHabitEditorSheet(
  BuildContext context, {
  Habit? existing,
  HabitDraft? initialDraft,
  Future<bool> Function()? onRequestReminderPermission,
}) {
  return showModalBottomSheet<HabitEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _HabitEditorSheet(
      existing: existing,
      initialDraft: initialDraft,
      onRequestReminderPermission: onRequestReminderPermission,
    ),
  );
}

class _HabitEditorSheet extends StatefulWidget {
  const _HabitEditorSheet({
    this.existing,
    this.initialDraft,
    this.onRequestReminderPermission,
  });

  final Habit? existing;
  final HabitDraft? initialDraft;
  final Future<bool> Function()? onRequestReminderPermission;

  @override
  State<_HabitEditorSheet> createState() => _HabitEditorSheetState();
}

class _HabitEditorSheetState extends State<_HabitEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;

  late String _iconKey;
  late String _colorKey;
  late HabitFrequency _frequency;
  late Set<int> _selectedDays;
  late int _targetCount;
  String? _reminderTime;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final d = widget.initialDraft;

    _titleCtrl = TextEditingController(text: e?.title ?? d?.title ?? '');
    _descCtrl =
        TextEditingController(text: e?.description ?? d?.description ?? '');
    _iconKey = e?.iconKey ?? d?.iconKey ?? 'spa';
    _colorKey = e?.colorKey ?? d?.colorKey ?? 'sage';
    _frequency = e?.frequency ?? d?.frequency ?? HabitFrequency.daily;
    _selectedDays = {
      ...(e?.targetDays ?? d?.targetDays ?? const [1, 2, 3, 4, 5, 6, 7]),
    };
    _targetCount = e?.targetCount ?? d?.targetCount ?? 1;
    _reminderTime = e?.reminderTime ?? d?.reminderTime;
  }

  Future<void> _pickReminderTime() async {
    if (widget.onRequestReminderPermission != null) {
      final granted = await widget.onRequestReminderPermission!();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enable notifications in system settings to receive daily reminders.',
            ),
          ),
        );
        return;
      }
    }
    if (!mounted) return;

    TimeOfDay initial = const TimeOfDay(hour: 9, minute: 0);
    if (_reminderTime != null && _reminderTime!.contains(':')) {
      final parts = _reminderTime!.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) initial = TimeOfDay(hour: h, minute: m);
    }

    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() => _reminderTime = '$hh:$mm');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _setFrequency(HabitFrequency freq) {
    setState(() {
      _frequency = freq;
      if (freq == HabitFrequency.daily) {
        _selectedDays = {1, 2, 3, 4, 5, 6, 7};
      } else if (freq == HabitFrequency.weekdays) {
        _selectedDays = {1, 2, 3, 4, 5};
      } else if (_selectedDays.isEmpty) {
        _selectedDays = {1, 3, 5};
      }
    });
  }

  void _toggleDay(int isoDay) {
    setState(() {
      if (_selectedDays.contains(isoDay)) {
        if (_selectedDays.length > 1) _selectedDays.remove(isoDay);
      } else {
        _selectedDays.add(isoDay);
      }
      _frequency = _selectedDays.length == 7
          ? HabitFrequency.daily
          : (_selectedDays.length == 5 &&
                  !_selectedDays.contains(6) &&
                  !_selectedDays.contains(7))
              ? HabitFrequency.weekdays
              : HabitFrequency.custom;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final sortedDays = _selectedDays.toList()..sort();
    Navigator.of(context).pop(
      HabitEditorResult(
        draft: HabitDraft(
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          iconKey: _iconKey,
          colorKey: _colorKey,
          frequency: _frequency,
          targetDays: sortedDays,
          targetCount: _targetCount,
          reminderTime: _reminderTime,
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text(
          'This removes "${widget.existing!.title}" and its entire check-in history permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.of(context).pop(const HabitEditorResult(deleteRequested: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final brightness = Theme.of(context).brightness;
    final textTheme = Theme.of(context).textTheme;
    final selectedTone = AppPalette.toneFor(_colorKey, brightness);
    final isEditing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit habit' : 'New habit',
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleCtrl,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Habit name',
                  hintText: 'e.g., Read 20 minutes',
                  counterText: '',
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Give your habit a short name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 240,
                decoration: const InputDecoration(
                  labelText: 'Cue or note (optional)',
                  hintText: 'e.g., Right after morning coffee',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 20),
              Text('Color', style: textTheme.titleSmall),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final key in AppPalette.habitToneKeys) ...[
                    _ColorSwatch(
                      tone: AppPalette.toneFor(key, brightness),
                      selected: _colorKey == key,
                      onTap: () => setState(() => _colorKey = key),
                    ),
                    const SizedBox(width: 10),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              Text('Icon', style: textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in HabitIconCatalog.icons.entries)
                    _IconOption(
                      icon: entry.value,
                      selected: _iconKey == entry.key,
                      tone: selectedTone,
                      borderColor: colors.border,
                      mutedColor: colors.inkMuted,
                      onTap: () => setState(() => _iconKey = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Schedule', style: textTheme.titleSmall),
              const SizedBox(height: 10),
              SegmentedButton<HabitFrequency>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: HabitFrequency.daily,
                    label: Text('Daily'),
                  ),
                  ButtonSegment(
                    value: HabitFrequency.weekdays,
                    label: Text('Weekdays'),
                  ),
                  ButtonSegment(
                    value: HabitFrequency.custom,
                    label: Text('Custom'),
                  ),
                ],
                selected: {_frequency},
                onSelectionChanged: (set) => _setFrequency(set.first),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var d = 1; d <= 7; d++) ...[
                    if (d > 1) const SizedBox(width: 6),
                    Expanded(
                      child: _WeekdayPill(
                        label: HappitsDateUtils.weekdayShortLabel(d)
                            .substring(0, 1),
                        selected: _selectedDays.contains(d),
                        tone: selectedTone,
                        borderColor: colors.border,
                        mutedInk: colors.inkMuted,
                        onTap: () => _toggleDay(d),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daily target', style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          _targetCount == 1
                              ? 'Single daily check-in'
                              : '$_targetCount check-ins per day',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Decrease target',
                    onPressed: _targetCount > 1
                        ? () => setState(() => _targetCount--)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '$_targetCount',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Increase target',
                    onPressed: _targetCount < 12
                        ? () => setState(() => _targetCount++)
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daily reminder', style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          _reminderTime == null
                              ? 'Off'
                              : 'Every day at $_reminderTime',
                          style: textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_reminderTime != null) ...[
                    IconButton(
                      tooltip: 'Clear reminder',
                      onPressed: () => setState(() => _reminderTime = null),
                      icon: const Icon(Icons.notifications_off_outlined, size: 20),
                    ),
                  ],
                  OutlinedButton.icon(
                    onPressed: _pickReminderTime,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(Icons.notifications_outlined, size: 18),
                    label: Text(_reminderTime ?? 'Set time'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              PebbleGradientButton(
                onPressed: _save,
                child: Text(isEditing ? 'Save changes' : 'Add habit'),
              ),
              if (isEditing) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(
                          const HabitEditorResult(
                            toggleArchiveRequested: true,
                          ),
                        ),
                        icon: Icon(
                          widget.existing!.isArchived
                              ? Icons.unarchive_outlined
                              : Icons.archive_outlined,
                          size: 18,
                        ),
                        label: Text(
                          widget.existing!.isArchived ? 'Restore' : 'Archive',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _confirmDelete,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final HabitTone tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${tone.label} color',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: tone.accent,
            shape: BoxShape.circle,
            border: selected
                ? Border.all(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 2.5,
                  )
                : null,
          ),
          child: selected
              ? Icon(Icons.check_rounded, size: 18, color: tone.onAccent)
              : null,
        ),
      ),
    );
  }
}

class _IconOption extends StatelessWidget {
  const _IconOption({
    required this.icon,
    required this.selected,
    required this.tone,
    required this.borderColor,
    required this.mutedColor,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final HabitTone tone;
  final Color borderColor;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: selected ? tone.wash : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? tone.accent : borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Icon(
          icon,
          size: 21,
          color: selected ? tone.accent : mutedColor,
        ),
      ),
    );
  }
}

class _WeekdayPill extends StatelessWidget {
  const _WeekdayPill({
    required this.label,
    required this.selected,
    required this.tone,
    required this.borderColor,
    required this.mutedInk,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final HabitTone tone;
  final Color borderColor;
  final Color mutedInk;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? tone.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? tone.accent : borderColor),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: selected ? tone.onAccent : mutedInk,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}
