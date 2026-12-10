import 'package:flutter/material.dart';

import '../theme.dart';

/// A 3 x 4 number pad: 1 to 9, Clear, 0 and backspace. Used instead of the
/// system keyboard to enter a Patient ID or setup PIN.
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.onDigit,
    required this.onClear,
    required this.onBackspace,
    this.keySize = const Size(96, 76),
    this.gap = 12,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onClear, onBackspace;
  final Size keySize;
  final double gap;

  @override
  Widget build(BuildContext context) {
    Widget key(Widget label, VoidCallback onTap, {String? semantics}) =>
        Semantics(
          button: true,
          label: semantics,
          excludeSemantics: semantics != null,
          child: OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              fixedSize: keySize,
              padding: EdgeInsets.zero,
              side: const BorderSide(
                color: HandsColors.borderControl,
                width: HandsSizes.controlBorderW,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
              ),
            ),
            child: label,
          ),
        );

    final digit = HandsText.stepperValue.copyWith(
      fontSize: 34,
      color: HandsColors.tealDeep,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: gap,
            children: [
              for (final d in row) key(Text(d, style: digit), () => onDigit(d)),
            ],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: gap,
          children: [
            key(Text('Clear', style: HandsText.buttonSmall), onClear),
            key(Text('0', style: digit), () => onDigit('0')),
            key(
              const Icon(
                Icons.backspace_outlined,
                size: 30,
                color: HandsColors.tealDeep,
              ),
              onBackspace,
              semantics: 'Delete',
            ),
          ],
        ),
      ],
    );
  }
}
