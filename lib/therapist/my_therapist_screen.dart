import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/gradient_header.dart';
import '../widgets/line_icon.dart';
import 'ot_note_card.dart';

const _calendarIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/></svg>';
const _buildingIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="2" width="16" height="20" rx="2"/><path d="M9 22v-4h6v4M8 6h.01M16 6h.01M12 6h.01M8 10h.01M16 10h.01M12 10h.01M8 14h.01M16 14h.01M12 14h.01"/></svg>';
const _phoneIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.13.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.57 2.81.7A2 2 0 0 1 22 16.92z"/></svg>';
const _mailIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="4" width="20" height="16" rx="2"/><path d="m22 7-10 6L2 7"/></svg>';

const _photoSize = 124.0;

/// My therapist (T4): the Patient's OT and Clinic, the next appointment and
/// the OT note, read-only, from what the tablet last cached.
class MyTherapistScreen extends StatefulWidget {
  const MyTherapistScreen({
    super.key,
    required this.database,
    this.clock = DateTime.now,
  });

  final HandsDatabase database;

  /// Tells now, so an appointment that has passed can be hidden.
  final DateTime Function() clock;

  @override
  State<MyTherapistScreen> createState() => _MyTherapistScreenState();
}

class _MyTherapistScreenState extends State<MyTherapistScreen> {
  late final _state = widget.database.cachedPatientState();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _state,
    builder: (context, snapshot) {
      final state = snapshot.data;
      if (state == null) {
        // Still loading, nothing cached, or unreadable: keep Back.
        final done = snapshot.connectionState == ConnectionState.done;
        return Scaffold(
          body: Column(
            children: [
              const GradientHeader(
                eyebrow: 'MY THERAPIST',
                title: 'Your therapist',
                backLabel: 'Back to home',
              ),
              if (done)
                Expanded(
                  child: Center(
                    child: Text(
                      snapshot.hasError
                          ? "Couldn't load this"
                          : 'Nothing to show yet',
                      style: HandsText.body,
                    ),
                  ),
                ),
            ],
          ),
        );
      }
      final ot = state.ot;
      final upcoming = switch (state.nextAppointment) {
        final at? when !at.isBefore(widget.clock()) => at,
        _ => null,
      };
      return Scaffold(
        body: Column(
          children: [
            GradientHeader(
              eyebrow: 'MY THERAPIST',
              title: ot.fullName,
              backLabel: 'Back to home',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HandsSizes.pagePadH,
                  HandsSizes.gap + HandsSizes.gapXS / 2,
                  HandsSizes.pagePadH,
                  HandsSizes.gap,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: HandsSizes.gap,
                  children: [
                    Expanded(flex: 5, child: _OtCard(ot)),
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: HandsSizes.gap,
                        children: [
                          AppointmentCard(upcoming),
                          Expanded(
                            child: OtNoteCard(
                              state.otNote,
                              large: true,
                              otName: ot.fullName,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _OtCard extends StatelessWidget {
  const _OtCard(this.ot);

  final OtDetails ot;

  @override
  Widget build(BuildContext context) {
    final names = ot.fullName.trim().split(RegExp(r'\s+'));
    final initials = names.first.isEmpty
        ? ''
        : names.first[0] + (names.length > 1 ? names.last[0] : '');
    final fallback = Container(
      width: _photoSize,
      height: _photoSize,
      alignment: Alignment.center,
      color: HandsColors.panel,
      child: Text(initials.toUpperCase(), style: HandsText.cardTitle),
    );
    return Container(
      padding: const EdgeInsets.all(HandsSizes.gap + HandsSizes.gapXS),
      decoration: BoxDecoration(
        color: HandsColors.white,
        border: Border.all(color: HandsColors.border),
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: HandsSizes.gap,
            children: [
              ClipOval(
                child: ot.photo == null
                    ? fallback
                    : Image.memory(
                        ot.photo!,
                        width: _photoSize,
                        height: _photoSize,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => fallback,
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fit(
                      ot.fullName,
                      HandsText.cardTitle.copyWith(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: HandsColors.tealLink,
                      ),
                    ),
                    _fit(
                      [
                        if (ot.credentials.isNotEmpty) ot.credentials,
                        'Occupational therapist',
                      ].join(' · '),
                      HandsText.body.copyWith(color: HandsColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (ot.clinic.isNotEmpty) ...[
            const SizedBox(height: HandsSizes.gap),
            Row(
              spacing: HandsSizes.gapXS,
              children: [
                lineIcon(_buildingIcon, HandsColors.red, 26),
                Expanded(
                  child: _fit(
                    ot.clinic,
                    HandsText.body.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
          if (ot.phone.isNotEmpty || ot.email.isNotEmpty) ...[
            const Divider(
              height: HandsSizes.gap * 2,
              color: HandsColors.border,
            ),
            Text('CONTACT', style: HandsText.eyebrow),
            const SizedBox(height: HandsSizes.gapS),
            // Plain text on purpose: the tablet can't call or write.
            if (ot.phone.isNotEmpty) _contact(_phoneIcon, ot.phone, 30),
            if (ot.phone.isNotEmpty && ot.email.isNotEmpty)
              const SizedBox(height: HandsSizes.gapS),
            if (ot.email.isNotEmpty) _contact(_mailIcon, ot.email, 24),
          ],
          const Spacer(),
          Text(
            'To change an appointment, please call the clinic.',
            style: HandsText.caption,
          ),
        ],
      ),
    );
  }

  Widget _contact(String icon, String text, double size) => Row(
    spacing: HandsSizes.gapS,
    children: [
      lineIcon(icon, HandsColors.red, 26),
      Expanded(
        child: _fit(
          text,
          HandsText.body.copyWith(fontSize: size, fontWeight: FontWeight.w800),
        ),
      ),
    ],
  );

  // Scales a line down rather than overflowing on a narrow tablet.
  Widget _fit(String text, TextStyle style) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text, style: style, maxLines: 1),
  );
}

class AppointmentCard extends StatelessWidget {
  const AppointmentCard(this.startsAt, {super.key});

  /// Null when none is set or it has passed.
  final DateTime? startsAt;

  @override
  Widget build(BuildContext context) {
    final at = startsAt;
    final radius = BorderRadius.circular(HandsSizes.radiusCard);
    return Container(
      padding: const EdgeInsets.all(HandsSizes.gap + HandsSizes.gapXS),
      decoration: BoxDecoration(
        gradient: at == null ? null : HandsGradients.brand,
        color: at == null ? HandsColors.panel : null,
        borderRadius: radius,
      ),
      child: Row(
        spacing: HandsSizes.gap,
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: at == null ? HandsColors.white : HandsColors.onTealFill,
            ),
            child: lineIcon(
              _calendarIcon,
              at == null ? HandsColors.tealLink : HandsColors.redOnTeal,
              32,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NEXT APPOINTMENT',
                  style: at == null
                      ? HandsText.eyebrow.copyWith(fontSize: 14)
                      : HandsText.eyebrowOnTeal,
                ),
                if (at == null) ...[
                  Text(
                    'No upcoming appointment',
                    style: HandsText.cardTitle.copyWith(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: HandsColors.tealLink,
                    ),
                  ),
                  Text(
                    'Your therapist will add your next visit here.',
                    style: HandsText.caption,
                  ),
                ] else ...[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      DateFormat('EEEE, MMM d').format(at.toLocal()),
                      style: HandsText.heroTitle.copyWith(fontSize: 42),
                    ),
                  ),
                  Text(
                    DateFormat('h:mm a').format(at.toLocal()),
                    style: HandsText.bannerMeta.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
