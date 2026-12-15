import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';

/// The OT note the Patient's tablet last cached, or null when there is none.
Future<OtNote?> cachedOtNote(HandsDatabase database) async =>
    (await database.cachedPatientState())?.otNote;

/// Tallest the small card gets before its text scrolls.
const _maxSmallH = 120.0;

/// The pink "FROM YOUR THERAPIST" card. [large] is My therapist's version,
/// which also says who the empty state's notes will come from.
class OtNoteCard extends StatelessWidget {
  const OtNoteCard(this.note, {super.key, this.large = false, this.otName});

  final OtNote? note;
  final bool large;

  /// The OT's full name, for the large empty state.
  final String? otName;

  @override
  Widget build(BuildContext context) {
    // The OT clearing the note saves blank text.
    final note = this.note == null || this.note!.text.trim().isEmpty
        ? null
        : this.note;
    final style = large
        ? HandsText.note.copyWith(fontSize: 24, height: 1.45)
        : HandsText.note;
    final first = otName?.trim().split(RegExp(r'\s+')).first ?? '';
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? HandsSizes.gap + HandsSizes.gapXS : 20,
        vertical: large ? HandsSizes.gap : HandsSizes.notePadV,
      ),
      decoration: BoxDecoration(
        color: HandsColors.pinkCard,
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HandsSizes.gapS,
        children: [
          lineIcon(noteIcon, HandsColors.red, HandsSizes.noteIcon),
          Expanded(
            // A 280-character note scrolls rather than overflowing.
            child: _scrolls(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text('FROM YOUR THERAPIST', style: HandsText.noteLabel),
                  Text(
                    note?.text ?? 'No note from your therapist yet',
                    style: style,
                  ),
                  if (note case final n?)
                    Text(
                      'Updated ${DateFormat('MMM d').format(n.updatedAt.toLocal())}',
                      style: HandsText.noteLabel.copyWith(letterSpacing: 0),
                    )
                  else if (large && first.isNotEmpty)
                    Text(
                      'Notes from $first will show here.',
                      style: HandsText.note.copyWith(fontSize: 16),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scrolls(Widget child) => large
      ? SingleChildScrollView(child: child)
      : ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: _maxSmallH),
          child: SingleChildScrollView(child: child),
        );
}
