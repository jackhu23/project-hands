import 'package:flutter/material.dart';

import '../theme.dart';

/// Boxes for a setup PIN: a dot per digit entered, a teal border on the next
/// one, and red when the PIN was refused.
class PinBoxes extends StatelessWidget {
  const PinBoxes({
    super.key,
    required this.digits,
    this.length = 6,
    this.active = true,
    this.error = false,
    this.boxSize = const Size(52, 68),
    this.onTap,
  });

  final int digits, length;

  /// Whether the number pad types into these boxes.
  final bool active, error;
  final Size boxSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Setup PIN, $digits of $length digits entered',
    button: onTap != null,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          for (var i = 0; i < length; i++)
            Container(
              width: boxSize.width,
              height: boxSize.height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: HandsColors.white,
                borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
                border: Border.all(
                  width: active && !error && i == digits ? 3 : 2,
                  color: error
                      ? HandsColors.redDeep
                      : active && i == digits
                      ? HandsColors.tealMid
                      : HandsColors.borderControl,
                ),
              ),
              child: i < digits
                  ? const Icon(Icons.circle, size: 14, color: HandsColors.ink)
                  : null,
            ),
        ],
      ),
    ),
  );
}
