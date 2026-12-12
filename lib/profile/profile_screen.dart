import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cloud/cloud_backend.dart';
import '../database.dart';
import '../models.dart';
import '../pairing/unpair_dialog.dart';
import '../plan_rules.dart';
import '../theme.dart';
import '../widgets/gradient_header.dart';
import '../widgets/line_icon.dart';
import 'photo_source.dart';
import 'profile_data.dart';

const _cameraIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 8a2 2 0 0 1 2-2h2l2-2h6l2 2h2a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><circle cx="12" cy="13" r="4"/></svg>';
const _galleryIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="3"/><circle cx="9" cy="9" r="1.5"/><path d="M21 15l-5-5L5 21"/></svg>';
const _flameIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2c1 4 6 6 6 12a6 6 0 0 1-12 0c0-3 2-4 3-6 1 1 2 2 2 3 1-2 1-5 1-9z"/></svg>';
const _checkIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l5 5 9-10"/></svg>';
const _lockIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>';

// Sizes from the T3 spec; only this screen uses them.
const _sidePanelW = 400.0;
const _avatar = 236.0;
const _changeButtonH = 76.0;
const _dayCircle = 40.0;
const _tileH = 140.0;

/// The Patient profile: photo, Streak, and the details the OT entered.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.database,
    required this.backend,
    this.photos,
    this.onPhotoChanged,
  });

  final HandsDatabase database;
  final CloudBackend backend;

  /// The camera and gallery; the device's own when null.
  final PhotoSource? photos;

  /// Called once a new photo is saved here; Home's refresh uploads it.
  final Future<void> Function()? onPhotoChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final PhotoSource _photos = widget.photos ?? DevicePhotoSource();
  late final _profile = widget.database.watchProfile();
  late final _plan = _loadPlan();
  bool _busy = false;

  Future<({Streak streak, List<({DateTime date, DayMark mark})> week})>
  _loadPlan() async {
    final db = widget.database;
    final history = (await db.cachedPatientState())?.planHistory ?? const [];
    final runs = await db.select(db.exerciseRuns).get();
    final now = DateTime.now();
    return (
      streak: streak(history, runs, now),
      week: weekStrip(history, runs, now),
    );
  }

  Future<void> _changePhoto() async {
    if (_busy) return;
    _busy = true;
    try {
      await _pickPhoto();
    } finally {
      _busy = false;
    }
  }

  Future<void> _pickPhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showModalBottomSheet<bool>(
      context: context,
      barrierColor: const Color(0x8C000000),
      backgroundColor: HandsColors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ChangePhotoSheet(),
    );
    if (choice == null) return;
    try {
      final photo = await (choice
          ? _photos.takePhoto()
          : _photos.chooseFromGallery());
      if (photo != null) {
        await widget.database.savePhoto(photo);
        // Uploads in the background; a failure retries on the next refresh.
        unawaited(widget.onPhotoChanged?.call());
      }
    } on CameraDenied {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Camera is turned off for HANDS. You can choose from gallery instead.',
          ),
        ),
      );
    } catch (e, stack) {
      debugPrint('Changing the profile photo failed: $e\n$stack');
      // Anything else (an unreadable image, a gallery error) must not vanish.
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            "HANDS couldn't use that photo. Please try another one.",
          ),
        ),
      );
    }
  }

  Future<void> _unpair(PatientProfile patient) => showUnpairDialog(
    context,
    database: widget.database,
    backend: widget.backend,
    patient: patient,
  );

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _profile,
    builder: (context, snapshot) {
      final profile = snapshot.data;
      if (profile == null) return const Scaffold();
      return Scaffold(
        body: Column(
          children: [
            GradientHeader(
              eyebrow: 'MY PROFILE',
              title: profile.fullName,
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
                    SizedBox(
                      width: _sidePanelW,
                      child: _PhotoPanel(
                        name: profile.fullName,
                        photo: profile.photo,
                        onChange: _changePhoto,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: HandsSizes.gapS + HandsSizes.gapXS / 2,
                        children: [
                          FutureBuilder(
                            future: _plan,
                            builder: (context, plan) => _StreakCard(plan.data),
                          ),
                          _InfoCard(
                            patientId: profile.patientId,
                            startDate: profile.startDate,
                            birthday: profile.birthday,
                          ),
                          const Spacer(),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _UnpairLink(onTap: () => _unpair(profile)),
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

String _initials(String name) => name
    .split(' ')
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w[0].toUpperCase())
    .join();

class _PhotoPanel extends StatelessWidget {
  const _PhotoPanel({
    required this.name,
    required this.photo,
    required this.onChange,
  });

  final String name;
  final Uint8List? photo;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      color: HandsColors.pinkPill,
      alignment: Alignment.center,
      child: Text(
        _initials(name),
        style: HandsText.heroTitle.copyWith(color: HandsColors.tealHeading),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HandsColors.panel,
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: HandsSizes.gap,
        children: [
          Semantics(
            label: 'Profile photo',
            excludeSemantics: true,
            image: true,
            child: Container(
              width: _avatar,
              height: _avatar,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: HandsColors.white,
                boxShadow: [
                  BoxShadow(
                    color: HandsColors.shadow,
                    blurRadius: HandsSizes.shadowBlur,
                    offset: Offset(0, HandsSizes.shadowDy),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(6),
              child: ClipOval(
                child: photo == null
                    ? initials
                    : Image.memory(
                        photo!,
                        fit: BoxFit.cover,
                        // Without this a new photo flashes the old one.
                        gaplessPlayback: true,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => initials,
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Semantics(
              button: true,
              label: 'Change photo',
              excludeSemantics: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: HandsGradients.brandButton,
                  borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
                  boxShadow: const [
                    BoxShadow(
                      color: HandsColors.shadowStrong,
                      blurRadius: HandsSizes.selectedShadowBlur,
                      offset: Offset(0, HandsSizes.selectedShadowDy),
                    ),
                  ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: onChange,
                    borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
                    child: SizedBox(
                      height: _changeButtonH,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: HandsSizes.gapS,
                        children: [
                          lineIcon(
                            _cameraIcon,
                            HandsColors.white,
                            HandsSizes.startIcon - 6,
                          ),
                          Text(
                            'Change photo',
                            style: HandsText.button.copyWith(fontSize: 24),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Text('Your therapist sees this photo too.', style: HandsText.caption),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard(this.plan);

  final ({Streak streak, List<({DateTime date, DayMark mark})> week})? plan;

  @override
  Widget build(BuildContext context) {
    final days = plan?.streak.days ?? 0;
    return Container(
      padding: const EdgeInsets.all(HandsSizes.gap + HandsSizes.gapXS / 2),
      decoration: BoxDecoration(
        gradient: HandsGradients.brand,
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
        boxShadow: const [
          BoxShadow(
            color: HandsColors.shadow,
            blurRadius: HandsSizes.shadowBlur,
            offset: Offset(0, HandsSizes.shadowDy),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HandsSizes.gapS,
        children: [
          Row(
            spacing: HandsSizes.gap - HandsSizes.gapXS,
            children: [
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: HandsColors.onTealFill,
                ),
                child: lineIcon(_flameIcon, HandsColors.redOnTeal, 36),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOUR STREAK', style: HandsText.eyebrowOnTeal),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$days-day streak',
                        style: HandsText.screenTitle.copyWith(fontSize: 46),
                      ),
                    ),
                    Text(
                      days == 0
                          ? 'Finish every plan item to start a streak.'
                          : 'Every plan finished for $days plan '
                                '${days == 1 ? 'day' : 'days'} in a row.',
                      style: HandsText.bannerMeta.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d
                  in plan?.week ?? const <({DateTime date, DayMark mark})>[])
                _DayDot(d.date, d.mark),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot(this.date, this.mark);

  final DateTime date;
  final DayMark mark;

  @override
  Widget build(BuildContext context) {
    final isToday =
        mark == DayMark.today || DateUtils.isSameDay(date, DateTime.now());
    final label = isToday ? 'Today' : DateFormat('EEEEE').format(date);
    final spoken = DateFormat('EEEE').format(date);
    final circle = switch (mark) {
      DayMark.done => Container(
        width: _dayCircle,
        height: _dayCircle,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: HandsColors.white,
        ),
        child: lineIcon(_checkIcon, HandsColors.tealLink, 20),
      ),
      DayMark.today => CustomPaint(
        size: const Size.square(_dayCircle),
        painter: _DashedRing(),
      ),
      DayMark.rest => const SizedBox(
        width: _dayCircle,
        height: _dayCircle,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HandsColors.onTealMuted,
            ),
            child: SizedBox.square(dimension: 10),
          ),
        ),
      ),
      DayMark.missed => Container(
        width: _dayCircle,
        height: _dayCircle,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: HandsColors.onTealOutline,
            width: HandsSizes.dashedBorderW,
          ),
        ),
      ),
    };
    return Semantics(
      label: switch (mark) {
        DayMark.done => 'Done, $spoken',
        DayMark.today => 'Today, not finished yet',
        DayMark.rest => 'Rest day, $spoken',
        DayMark.missed => 'Missed, $spoken',
      },
      excludeSemantics: true,
      child: Column(
        spacing: HandsSizes.gapXS,
        children: [
          Text(
            label,
            style: HandsText.tab.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: HandsColors.onTealMuted,
            ),
          ),
          circle,
        ],
      ),
    );
  }
}

class _DashedRing extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = HandsSizes.dashedBorderW
      ..color = HandsColors.onTealOutline;
    const dashes = 14;
    final rect = Offset.zero & size;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        rect.deflate(1),
        i * 2 * math.pi / dashes,
        math.pi / dashes,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) => false;
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.patientId,
    required this.startDate,
    required this.birthday,
  });

  final String patientId;
  final DateTime startDate, birthday;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(HandsSizes.gap + HandsSizes.gapXS / 2),
    decoration: BoxDecoration(
      color: HandsColors.white,
      border: Border.all(color: HandsColors.border, width: HandsSizes.borderW),
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HandsSizes.gapS,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Field('PATIENT ID', patientId, big: true)),
            Expanded(
              child: _Field(
                'PRACTISING SINCE',
                DateFormat.yMMMd().format(startDate),
              ),
            ),
          ],
        ),
        Text(
          'Birthday: ${DateFormat('MMMM d').format(birthday)}',
          style: HandsText.caption,
        ),
      ],
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {this.big = false});

  final String label, value;
  final bool big;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: HandsText.statLabel),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: HandsText.metric.copyWith(
            fontSize: big ? 34 : 28,
            color: big ? HandsColors.tealLink : HandsColors.tealDeep,
          ),
        ),
      ),
    ],
  );
}

class _UnpairLink extends StatelessWidget {
  const _UnpairLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Un-pair this tablet, for your OT',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: HandsSizes.minTouch),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HandsSizes.gapS),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: HandsSizes.gapXS,
            children: [
              lineIcon(
                _lockIcon,
                HandsColors.inkMuted,
                HandsSizes.chipIcon - 6,
              ),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    style: HandsText.caption,
                    children: [
                      TextSpan(
                        text: 'Un-pair this tablet',
                        style: HandsText.caption.copyWith(
                          fontWeight: FontWeight.w800,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      const TextSpan(text: ' (for your OT)'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ChangePhotoSheet extends StatelessWidget {
  const _ChangePhotoSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 14, 40, HandsSizes.gap),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: HandsSizes.gapS + HandsSizes.gapXS / 2,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 6,
                  decoration: BoxDecoration(
                    color: HandsColors.borderControl,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Text(
                'Change your photo',
                style: HandsText.cardTitle.copyWith(fontSize: 30),
              ),
              Row(
                spacing: HandsSizes.gap,
                children: [
                  Expanded(
                    child: _Tile(
                      icon: _cameraIcon,
                      label: 'Take a photo',
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                  Expanded(
                    child: _Tile(
                      icon: _galleryIcon,
                      label: 'Choose from gallery',
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                ],
              ),
              Semantics(
                button: true,
                label: 'Cancel',
                excludeSemantics: true,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      HandsSizes.buttonSecondaryH,
                    ),
                    foregroundColor: HandsColors.tealDeep,
                    side: const BorderSide(
                      color: HandsColors.borderStrong,
                      width: HandsSizes.controlBorderW,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        HandsSizes.radiusCard,
                      ),
                    ),
                  ),
                  child: Text('Cancel', style: HandsText.buttonSmall),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap});

  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: HandsColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
        side: const BorderSide(
          color: HandsColors.borderControl,
          width: HandsSizes.controlBorderW,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
        child: SizedBox(
          height: _tileH,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: HandsSizes.gapS,
            children: [
              lineIcon(icon, HandsColors.red, 48),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: HandsText.buttonSmall.copyWith(fontSize: 24),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
