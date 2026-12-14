import 'package:flutter/material.dart';

/// Matches the compact filter chips in the calendar.
class CompactChoice<T extends Object> extends StatelessWidget {
  const CompactChoice({super.key, required this.label, required this.value,
    required this.choices, this.onChanged});

  final String label;
  final T value;
  final Map<T, String> choices;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final locked = onChanged == null || choices.length < 2;
    final caption = '$label: ${choices[value] ?? '—'}';
    final chip = Chip(
      avatar: Icon(locked ? Icons.lock_outline : Icons.expand_more, size: 16),
      label: Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    if (locked) return Tooltip(message: caption, child: chip);
    return PopupMenuButton<T>(
      tooltip: caption,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 136, maxWidth: 220, maxHeight: 216),
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final entry in choices.entries)
          PopupMenuItem<T>(
            value: entry.key,
            height: 44,
            child: Row(children: [
              Expanded(child: Text(entry.value)),
              if (entry.key == value) const Icon(Icons.check, size: 16),
            ]),
          ),
      ],
      child: chip,
    );
  }
}
