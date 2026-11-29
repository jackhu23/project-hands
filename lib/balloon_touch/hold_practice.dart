import 'dart:async';

import 'package:flutter/material.dart';

import 'balloon_illustration.dart';
import 'exercise_screen.dart' show PopBurst;

/// An unscored rehearsal for reviewing the release cue with the OT.
class HoldPractice extends StatefulWidget {
  const HoldPractice({super.key});

  @override
  State<HoldPractice> createState() => _HoldPracticeState();
}

class _HoldPracticeState extends State<HoldPractice> {
  static const width = 152.0;
  static const hold = Duration(milliseconds: 500);
  final contacts = <int>{};
  late final AppLifecycleListener lifecycle;
  Timer? timer;
  int? active;
  bool ready = false;
  bool popped = false;
  bool showingBurst = false;
  String cue = 'Touch the balloon';

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onInactive: () {
        setState(() {
          contacts.clear();
          if (!popped) reset('Touch the balloon');
        });
      },
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  void reset(String message) {
    timer?.cancel();
    active = null;
    ready = false;
    cue = message;
  }

  bool inside(Offset point) =>
      balloonBodyPath(balloonBodyRect(const Size.square(width * 1.75), width))
          .contains(point);

  void down(PointerDownEvent e) {
    contacts.add(e.pointer);
    if (contacts.length > 1) {
      setState(() => reset('Lift your fingers and try again'));
    } else if (inside(e.localPosition)) {
      setState(() {
        active = e.pointer;
        cue = 'Hold';
      });
      timer = Timer(
        hold,
        () => setState(() {
          ready = true;
          cue = 'Lift your finger';
        }),
      );
    }
  }

  void up(PointerUpEvent e) {
    contacts.remove(e.pointer);
    if (active != e.pointer) return;
    setState(() {
      popped = ready && inside(e.localPosition);
      showingBurst = popped;
      reset(popped ? '' : 'Try again. Wait for “Lift your finger”.');
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Balloon practice')),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              showingBurst ? ' ' : cue,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: 12),
          if (showingBurst)
            PopBurst(
              bodyWidth: width,
              onDone: () => setState(() {
                showingBurst = false;
                cue = 'Balloon popped!';
              }),
            )
          else if (popped)
            FilledButton(
              onPressed: () => setState(() {
                popped = false;
                reset('Touch the balloon');
              }),
              child: const Text('Try again'),
            )
          else
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: down,
              onPointerUp: up,
              onPointerMove: (e) {
                if (active == e.pointer && !inside(e.localPosition)) {
                  setState(() => reset('Lift and touch the balloon again'));
                }
              },
              onPointerCancel: (e) {
                contacts.remove(e.pointer);
                if (e.pointer == active) {
                  setState(() => reset('Touch the balloon'));
                }
              },
              child: const BalloonIllustration(bodyWidth: width, halo: false),
            ),
        ],
      ),
    ),
  );
}
