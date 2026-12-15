import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/line_icon.dart';

// Thin stroke icons from the web mockups (docs/design/specs/sprint-ot-web).
const searchIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="7"/><path d="M21 21l-4.3-4.3"/></svg>';
const closeIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 6L6 18M6 6l12 12"/></svg>';
const plusIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg>';
const alertIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/><path d="M12 9v4M12 17h.01"/></svg>';
const chevronUpIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M18 15l-6-6-6 6"/></svg>';
const usersIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.9M16 3.1a4 4 0 0 1 0 7.8"/></svg>';
const cloudOffIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22.6 17.3A5 5 0 0 0 18 10h-1.3A8 8 0 0 0 9.4 4.4M5 5a8 8 0 0 0 4 15h9a5 5 0 0 0 1.7-.3"/><path d="M1 1l22 22"/></svg>';
const refreshIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M23 4v6h-6M1 20v-6h6"/><path d="M3.5 9a9 9 0 0 1 14.9-3.4L23 10M1 14l4.6 4.4A9 9 0 0 0 20.5 15"/></svg>';
const flameIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22c4 0 7-2.8 7-7 0-3-1.8-5-3-6.5-.4 1.5-1.3 2.5-2.5 3C14 8 12.5 4.5 10 2 10 6 5 8.5 5 15c0 4.2 3 7 7 7z"/></svg>';
const clockIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/></svg>';
const tabletIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="5" width="20" height="14" rx="2"/><path d="M18 12h.01"/></svg>';
const calendarIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/></svg>';
const fileIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M8 13h8M8 17h8"/></svg>';
const userIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>';

/// A round photo, or initials when there's none, decorative only.
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.name,
    required this.photo,
    required this.size,
    this.ring = false,
  });

  final String name;
  final Uint8List? photo;
  final double size;

  /// A white ring, for the OT's own avatar.
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final names = name.trim().split(RegExp(r'\s+'));
    final first = names.first;
    final initials = first.isEmpty
        ? ''
        : (first[0] + (names.length > 1 ? names.last[0] : '')).toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: HandsColors.panel,
      child: Text(
        initials,
        style: HandsText.webLabel.copyWith(
          color: HandsColors.tealDeep,
          fontSize: size * 0.36,
        ),
      ),
    );
    final bytes = photo;
    return ExcludeSemantics(
      child: Container(
        decoration: ring
            ? BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: HandsColors.white, width: 2),
              )
            : null,
        child: ClipOval(
          child: bytes == null
              ? fallback
              : Image.memory(
                  bytes,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}

/// A white card with the web border, as every content block uses.
class WebCard extends StatelessWidget {
  const WebCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: HandsColors.white,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      border: Border.all(color: HandsColors.border),
    ),
    child: child,
  );
}

/// The gradient primary button, with a leading line icon.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
  });

  final String label;
  final String? icon;

  /// Null disables it.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: Colors.transparent,
      child: Ink(
        height: HandsSizes.webButtonH,
        decoration: BoxDecoration(
          gradient: HandsGradients.brandButton,
          borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                if (icon != null) lineIcon(icon!, HandsColors.white, 20),
                Text(label, style: HandsText.webButton),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// A centred card with an icon, a title, a message and one action: the
/// no-Patients welcome and "Couldn't load this".
class StateCard extends StatelessWidget {
  const StateCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.action,
  });

  final String icon;
  final Color iconColor;
  final String title;
  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) => WebCard(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 64),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: HandsSizes.webStateIcon,
              height: HandsSizes.webStateIcon,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: HandsColors.panel,
                shape: BoxShape.circle,
              ),
              child: lineIcon(icon, iconColor, 40),
            ),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(title, style: HandsText.webStateTitle),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              style: HandsText.webInfo.copyWith(fontSize: 17, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            action,
          ],
        ),
      ),
    ),
  );
}

InputDecoration webInputDecoration({Widget? suffix}) => InputDecoration(
  filled: true,
  fillColor: HandsColors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
  suffixIcon: suffix,
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(HandsSizes.radiusInput),
    borderSide: const BorderSide(color: HandsColors.borderControl),
  ),
  disabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(HandsSizes.radiusInput),
    borderSide: const BorderSide(color: HandsColors.borderControl),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(HandsSizes.radiusInput),
    borderSide: const BorderSide(color: HandsColors.tealMid, width: 2),
  ),
);

/// A label above an input, which carries the label for screen readers.
class WebField extends StatelessWidget {
  const WebField(this.label, this.field, {super.key, this.required = false});

  final String label;
  final Widget field;

  /// Shows a * and tells screen readers the field is required.
  final bool required;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Text(required ? '$label *' : label, style: HandsText.webLabel),
      ),
      const SizedBox(height: 8),
      Semantics(
        label: label,
        isRequired: required ? true : null,
        child: SizedBox(height: HandsSizes.webInputH, child: field),
      ),
    ],
  );
}

/// A read-only field showing [text] that opens a picker on tap, Enter or
/// Space.
class PickerField extends StatefulWidget {
  const PickerField(
    this.label, {
    super.key,
    required this.text,
    required this.icon,
    required this.onTap,
    this.required = false,
    this.focusNode,
  });

  final String label;
  final bool required;
  final FocusNode? focusNode;
  final String text;
  final String icon;
  final VoidCallback onTap;

  @override
  State<PickerField> createState() => _PickerFieldState();
}

class _PickerFieldState extends State<PickerField> {
  // A controller, not a new key, so the field keeps focus when text changes.
  late final _controller = TextEditingController(text: widget.text);

  @override
  void didUpdateWidget(PickerField old) {
    super.didUpdateWidget(old);
    _controller.text = widget.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WebField(
    widget.label,
    required: widget.required,
    Focus(
      // Only to catch keys from the field, never a Tab stop of its own.
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) {
        final key = event.logicalKey;
        if (event is! KeyDownEvent ||
            (key != LogicalKeyboardKey.enter &&
                key != LogicalKeyboardKey.space)) {
          return KeyEventResult.ignored;
        }
        widget.onTap();
        return KeyEventResult.handled;
      },
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        readOnly: true,
        onTap: widget.onTap,
        style: HandsText.webInput,
        decoration: webInputDecoration(
          suffix: Padding(
            padding: const EdgeInsets.all(14),
            child: lineIcon(widget.icon, HandsColors.ink, 20),
          ),
        ),
      ),
    ),
  );
}

/// [main] with [side] (a fixed [sideWidth]) beside it, or below it when the
/// room is narrower than [HandsSizes.webSplitBelow]. GlobalKeys carry both
/// subtrees across the switch, so a resize keeps their state and focus.
class SideColumn extends StatefulWidget {
  const SideColumn({
    super.key,
    required this.main,
    required this.side,
    required this.sideWidth,
    required this.gap,
  });

  final Widget main;
  final Widget side;
  final double sideWidth;
  final double gap;

  @override
  State<SideColumn> createState() => _SideColumnState();
}

class _SideColumnState extends State<SideColumn> {
  final _mainKey = GlobalKey();
  final _sideKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final main = KeyedSubtree(key: _mainKey, child: widget.main);
    final side = KeyedSubtree(key: _sideKey, child: widget.side);
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < HandsSizes.webSplitBelow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: widget.gap,
              children: [main, side],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: widget.gap,
              children: [
                Expanded(child: main),
                SizedBox(width: widget.sideWidth, child: side),
              ],
            ),
    );
  }
}
