import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../cloud/cloud_backend.dart';
import '../models.dart';
import '../profile/photo_source.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';
import 'my_details_dialog.dart';
import 'patient_facts.dart';
import 'web_parts.dart';

/// What the shell loaded for its pages: the OT and their Patients.
typedef ShellData = ({OtDetails ot, List<PatientListRow> patients});

/// Every signed-in page ("Patient-list sidebar B"): the OT's Patients in the
/// sidebar, and [child], the page, beside it. It loads the list once.
class OtShell extends StatefulWidget {
  const OtShell({
    super.key,
    required this.backend,
    required this.selectedId,
    required this.onOpen,
    required this.onAddPatient,
    required this.onSignOut,
    required this.newPatients,
    required this.child,
    this.photoSource,
  });

  final CloudBackend backend;

  /// Where My details gets a new photo; the device gallery if null.
  final PhotoSource? photoSource;

  /// The Patient whose page is open, if any.
  final String? selectedId;
  final ValueChanged<String> onOpen;
  final VoidCallback onAddPatient;
  final VoidCallback onSignOut;

  /// Patient IDs added in this visit, marked NEW until their tablet pairs.
  final Set<String> newPatients;
  final Widget child;

  /// Skeletons show only if loading takes longer than this.
  static const skeletonDelay = Duration(milliseconds: 300);

  /// The loaded data, for the pages inside the shell.
  static ShellData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Loaded>()!.data;

  /// Re-reads the Patient list, after a page changed a Patient. Get it
  /// before awaiting anything, so it still works if the page is gone by then.
  static Future<void> Function() reloader(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Loaded>()!.reload;

  @override
  State<OtShell> createState() => _OtShellState();
}

class _OtShellState extends State<OtShell> {
  final _searchFocus = FocusNode(debugLabel: 'Search Patients');
  ShellData? _data;
  OtDetails? _ot;
  late final PhotoSource _photos = widget.photoSource ?? DevicePhotoSource();
  bool _failed = false;
  bool _slow = false;
  Timer? _slowTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _slowTimer = Timer(OtShell.skeletonDelay, () {
      if (mounted) setState(() => _slow = true);
    });
    // The OT shows in the account button even if their Patients fail.
    final ot = widget.backend.otDetails().then((ot) {
      if (mounted) setState(() => _ot = ot);
      return ot;
    })..ignore();
    try {
      final patients = await widget.backend.patients();
      final data = (ot: await ot, patients: patients);
      if (mounted) setState(() => _data = data);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _slowTimer?.cancel();
    }
  }

  Future<void> _reloadPatients() async {
    try {
      final patients = await widget.backend.patients();
      final data = _data;
      if (mounted && data != null) {
        setState(() => _data = (ot: data.ot, patients: patients));
      }
    } on CloudException {
      // The change was saved; the list catches up on the next load.
    }
  }

  void _saved(OtDetails ot) => setState(() {
    _ot = ot;
    final data = _data;
    if (data != null) _data = (ot: ot, patients: data.patients);
  });

  void _retry() {
    setState(() {
      _failed = false;
      _slow = false;
    });
    _load();
  }

  // `/` jumps to search, unless the OT is typing in a field.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent || event.character != '/') {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.findAncestorStateOfType<EditableTextState>() != null) {
      return KeyEventResult.ignored;
    }
    _searchFocus.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final Widget content = switch (data) {
      _ when _failed => StateCard(
        icon: cloudOffIcon,
        iconColor: HandsColors.tealDeep,
        title: "Couldn't load this",
        message:
            "We couldn't reach the server. Check your connection and try "
            'again. Nothing has been lost.',
        action: GradientButton(
          label: 'Try again',
          icon: refreshIcon,
          onPressed: _retry,
        ),
      ),
      null => _slow ? const _PageSkeleton() : const SizedBox.shrink(),
      _ => _Loaded(data: data, reload: _reloadPatients, child: widget.child),
    };
    return Scaffold(
      backgroundColor: HandsColors.webCanvas,
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        // One tree at every width, so a resize keeps the page's state; below
        // webNarrowBelow the sidebar just gets narrower.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tab goes through the whole sidebar before the page.
            FocusTraversalGroup(
              child: PatientSidebar(
                width:
                    MediaQuery.sizeOf(context).width < HandsSizes.webNarrowBelow
                    ? HandsSizes.webSidebarNarrowW
                    : HandsSizes.webSidebarW,
                ot: _ot,
                patients: data?.patients,
                loading: data == null && !_failed && _slow,
                selectedId: widget.selectedId,
                searchFocus: _searchFocus,
                onOpen: widget.onOpen,
                onAddPatient: widget.onAddPatient,
                onSignOut: widget.onSignOut,
                newPatients: widget.newPatients,
                backend: widget.backend,
                photoSource: _photos,
                onDetailsSaved: _saved,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: HandsSizes.webContentPadH,
                  vertical: HandsSizes.webContentPadV,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: HandsSizes.webContentMaxW,
                    ),
                    child: FocusTraversalGroup(child: content),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Loaded extends InheritedWidget {
  const _Loaded({
    required this.data,
    required this.reload,
    required super.child,
  });

  final ShellData data;
  final Future<void> Function() reload;

  @override
  bool updateShouldNotify(_Loaded old) => data != old.data;
}

/// The sidebar: search, Add Patient, the OT's Patients and the account
/// button. [patients] is null until loaded.
class PatientSidebar extends StatefulWidget {
  const PatientSidebar({
    super.key,
    required this.width,
    required this.ot,
    required this.patients,
    required this.loading,
    required this.selectedId,
    required this.searchFocus,
    required this.onOpen,
    required this.onAddPatient,
    required this.onSignOut,
    required this.newPatients,
    required this.backend,
    required this.photoSource,
    required this.onDetailsSaved,
  });

  final CloudBackend backend;
  final PhotoSource photoSource;
  final ValueChanged<OtDetails> onDetailsSaved;
  final double width;
  final OtDetails? ot;
  final List<PatientListRow>? patients;

  /// Loading has taken long enough to show skeleton rows.
  final bool loading;
  final String? selectedId;
  final FocusNode searchFocus;
  final ValueChanged<String> onOpen;
  final VoidCallback onAddPatient;
  final VoidCallback onSignOut;
  final Set<String> newPatients;

  @override
  State<PatientSidebar> createState() => _PatientSidebarState();
}

class _PatientSidebarState extends State<PatientSidebar> {
  final _search = TextEditingController();

  /// The row ↑/↓ moved to, which Enter opens; null for none.
  int? _highlight;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _query => _search.text.trim().toLowerCase();

  void _clear() => setState(() {
    _search.clear();
    _highlight = null;
  });

  KeyEventResult _onSearchKey(
    List<PatientListRow> matches,
    FocusNode _,
    KeyEvent event,
  ) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final n = matches.length;
    final h = _highlight;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown when n > 0:
        _pick(matches, h == null ? 0 : (h + 1).clamp(0, n - 1));
      case LogicalKeyboardKey.arrowUp when n > 0:
        _pick(matches, h == null ? n - 1 : (h - 1).clamp(0, n - 1));
      case LogicalKeyboardKey.escape:
        _clear();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Moves the pick and tells screen readers, as focus stays in search.
  void _pick(List<PatientListRow> matches, int i) {
    setState(() => _highlight = i);
    final p = matches[i].profile;
    SemanticsService.sendAnnouncement(
      View.of(context),
      '${p.fullName}, ${p.patientId}, ${i + 1} of ${matches.length}',
      Directionality.of(context),
    );
  }

  bool isNew(PatientListRow p) =>
      !p.paired && widget.newPatients.contains(p.profile.patientId);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final patients = widget.patients;
    final facts = {
      for (final p in patients ?? const <PatientListRow>[])
        p.profile.patientId: patientFacts(p, now),
    };
    // New first, then needs attention, then by name.
    final sorted = [...?patients]
      ..sort((a, b) {
        final na = isNew(a);
        final nb = isNew(b);
        if (na != nb) return na ? -1 : 1;
        final fa = facts[a.profile.patientId]!.needsAttention;
        final fb = facts[b.profile.patientId]!.needsAttention;
        if (fa != fb) return fa ? -1 : 1;
        return a.profile.fullName.toLowerCase().compareTo(
          b.profile.fullName.toLowerCase(),
        );
      });
    final q = _query;
    final matches = q.isEmpty
        ? sorted
        : [
            for (final p in sorted)
              if (p.profile.fullName.toLowerCase().contains(q) ||
                  p.profile.patientId.toLowerCase().contains(q))
                p,
          ];
    final count = patients == null
        ? '…'
        : q.isEmpty
        ? '${patients.length}'
        : '${matches.length} of ${patients.length}';

    return Semantics(
      label: 'Your Patients',
      container: true,
      explicitChildNodes: true,
      child: Container(
        width: widget.width,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: const BoxDecoration(gradient: HandsGradients.brandVertical),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: HandsSizes.webSidebarGap,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 12),
                child: Image.asset(
                  'assets/logos/carle-health-white.png',
                  height: HandsSizes.webSidebarLogoH,
                  semanticLabel: 'Carle Health',
                ),
              ),
            ),
            _searchField(matches),
            _addPatient(),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'YOUR PATIENTS',
                        style: HandsText.webSidebarEyebrow,
                      ),
                    ),
                  ),
                  Semantics(
                    liveRegion: true,
                    label: patients == null ? null : '$count Patients',
                    excludeSemantics: true,
                    child: Text(count, style: HandsText.webSidebarEyebrow),
                  ),
                ],
              ),
            ),
            Expanded(child: _list(patients, matches, facts, q)),
            const Divider(height: 1, color: HandsColors.onTealLine),
            _AccountButton(
              ot: widget.ot,
              onSignOut: widget.onSignOut,
              backend: widget.backend,
              photoSource: widget.photoSource,
              onSaved: widget.onDetailsSaved,
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchField(List<PatientListRow> matches) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(HandsSizes.webRadiusRow),
      borderSide: BorderSide.none,
    );
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) => _onSearchKey(matches, node, event),
      child: Semantics(
        label: 'Search Patients',
        child: SizedBox(
          height: HandsSizes.webInputH,
          child: TextField(
            controller: _search,
            focusNode: widget.searchFocus,
            style: HandsText.webInput,
            // Enter opens the picked Patient, and search keeps focus.
            onSubmitted: (_) {
              final h = _highlight;
              if (h != null && h < matches.length) {
                widget.onOpen(matches[h].profile.patientId);
              }
            },
            onEditingComplete: () {},
            onChanged: (text) =>
                setState(() => _highlight = text.trim().isEmpty ? null : 0),
            decoration: InputDecoration(
              filled: true,
              fillColor: HandsColors.white,
              // The Semantics label names the field, even once the hint hides.
              hint: ExcludeSemantics(
                child: Text('Search Patients', style: HandsText.webHint),
              ),
              contentPadding: EdgeInsets.zero,
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  color: HandsColors.redOnTeal,
                  width: 2,
                ),
              ),
              prefixIcon: Padding(
                padding: const EdgeInsets.all(14),
                child: lineIcon(searchIcon, HandsColors.inkMuted, 20),
              ),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: _clear,
                      icon: lineIcon(closeIcon, HandsColors.inkMuted, 20),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _addPatient() => OutlinedButton(
    onPressed: widget.onAddPatient,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 44),
      foregroundColor: HandsColors.white,
      side: const BorderSide(color: HandsColors.onTealOutline, width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HandsSizes.webRadiusRow),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        lineIcon(plusIcon, HandsColors.white, 18),
        Flexible(
          child: Text(
            'Add Patient',
            overflow: TextOverflow.ellipsis,
            style: HandsText.webRowName.copyWith(fontSize: 16),
          ),
        ),
      ],
    ),
  );

  Widget _list(
    List<PatientListRow>? patients,
    List<PatientListRow> matches,
    Map<String, PatientFacts> facts,
    String q,
  ) {
    if (patients == null) {
      return widget.loading ? const _SidebarSkeleton() : const SizedBox();
    }
    final empty = patients.isEmpty
        ? 'No Patients yet. Add your first Patient to see them here.'
        : matches.isEmpty
        ? 'No Patients match "${_search.text.trim()}".'
        : null;
    if (empty != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        child: Text(
          empty,
          style: HandsText.webRowSub.copyWith(fontSize: 14, height: 1.5),
        ),
      );
    }
    return ListView(
      children: [
        for (final (i, p) in matches.indexed)
          _PatientRow(
            row: p,
            facts: facts[p.profile.patientId]!,
            isNew: isNew(p),
            query: q,
            selected: p.profile.patientId == widget.selectedId,
            highlighted: i == _highlight,
            onTap: () => widget.onOpen(p.profile.patientId),
          ),
      ],
    );
  }
}

/// [text] with the first match of [query] marked, as the search shows it.
TextSpan _marked(String text, String query) {
  final lower = text.toLowerCase();
  // A case change that alters length (rare outside ASCII) can't be mapped.
  final i = query.isEmpty || lower.length != text.length
      ? -1
      : lower.indexOf(query);
  if (i < 0) return TextSpan(text: text);
  return TextSpan(
    children: [
      TextSpan(text: text.substring(0, i)),
      TextSpan(
        text: text.substring(i, i + query.length),
        style: const TextStyle(
          backgroundColor: HandsColors.redOnTeal,
          color: HandsColors.ink,
        ),
      ),
      TextSpan(text: text.substring(i + query.length)),
    ],
  );
}

class _PatientRow extends StatelessWidget {
  const _PatientRow({
    required this.row,
    required this.facts,
    required this.isNew,
    required this.query,
    required this.selected,
    required this.highlighted,
    required this.onTap,
  });

  final PatientListRow row;
  final PatientFacts facts;
  final bool isNew;
  final String query;
  final bool selected;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = row.profile;
    final nameStyle = HandsText.webRowName.copyWith(
      color: selected ? HandsColors.tealDeep : null,
    );
    final subStyle = HandsText.webRowSub.copyWith(
      color: selected ? HandsColors.inkMuted : null,
    );
    final warn = selected ? HandsColors.redDeep : HandsColors.redOnTeal;
    final radius = BorderRadius.circular(HandsSizes.webRadiusRow);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? HandsColors.white : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: highlighted
                ? const BorderSide(color: HandsColors.white, width: 2)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            hoverColor: HandsColors.onTealFill,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: HandsSizes.webRowMinH,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                spacing: 12,
                children: [
                  Avatar(
                    name: p.fullName,
                    photo: p.photo,
                    size: HandsSizes.webAvatar,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text.rich(_marked(p.fullName, query), style: nameStyle),
                        Text.rich(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          TextSpan(
                            children: [
                              _marked(p.patientId, query),
                              TextSpan(
                                text:
                                    ' · ${row.paired ? facts.today : 'Not paired yet'}',
                              ),
                            ],
                          ),
                          style: subStyle,
                        ),
                        Text(
                          facts.active,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: facts.inactive
                              ? subStyle.copyWith(
                                  color: warn,
                                  fontWeight: FontWeight.w800,
                                )
                              : subStyle,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 6,
                    children: [
                      if (isNew)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: HandsColors.pinkPill,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'NEW',
                            style: HandsText.webRowSub.copyWith(
                              color: HandsColors.redDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      if (facts.needsAttention)
                        Semantics(
                          label: 'Needs attention',
                          child: lineIcon(alertIcon, warn, 20),
                        ),
                      if (facts.streak > 0)
                        Semantics(
                          label: '${facts.streak}-day streak',
                          excludeSemantics: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 3,
                            children: [
                              lineIcon(flameIcon, subStyle.color!, 14),
                              Text(
                                '${facts.streak}',
                                style: subStyle.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountButton extends StatefulWidget {
  const _AccountButton({
    required this.ot,
    required this.onSignOut,
    required this.backend,
    required this.photoSource,
    required this.onSaved,
  });

  final OtDetails? ot;
  final VoidCallback onSignOut;
  final CloudBackend backend;
  final PhotoSource photoSource;
  final ValueChanged<OtDetails> onSaved;

  @override
  State<_AccountButton> createState() => _AccountButtonState();
}

class _AccountButtonState extends State<_AccountButton> {
  final _focus = FocusNode(debugLabel: 'Account');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _myDetails(OtDetails ot) async {
    final saved = await showDialog<OtDetails>(
      context: context,
      builder: (_) => MyDetailsDialog(
        backend: widget.backend,
        ot: ot,
        photoSource: widget.photoSource,
      ),
    );
    if (saved != null) widget.onSaved(saved);
    // The menu item that opened it is gone, so say where focus returns.
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final ot = widget.ot;
    final onSignOut = widget.onSignOut;
    // Not loaded (yet): the OT can still sign out.
    if (ot == null) {
      return OutlinedButton(
        onPressed: onSignOut,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: HandsColors.onTealOutline),
        ),
        child: Text('Sign out', style: HandsText.webRowName),
      );
    }
    return MenuAnchor(
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(HandsColors.white),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            spacing: 12,
            children: [
              Avatar(
                name: ot.fullName,
                photo: ot.photo,
                size: HandsSizes.webAvatar,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ot.fullName,
                    style: HandsText.webLabel.copyWith(
                      color: HandsColors.tealDeep,
                    ),
                  ),
                  Text(
                    '${ot.credentials} · ${ot.clinic}',
                    style: HandsText.webRowSub.copyWith(
                      color: HandsColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: HandsColors.border),
        MenuItemButton(
          // Takes focus as the menu opens, so the keyboard reaches it.
          autofocus: true,
          onPressed: () => _myDetails(ot),
          style: MenuItemButton.styleFrom(minimumSize: const Size(260, 48)),
          child: Text('My details', style: HandsText.webLabel),
        ),
        MenuItemButton(
          onPressed: onSignOut,
          style: MenuItemButton.styleFrom(minimumSize: const Size(260, 48)),
          child: Text('Sign out', style: HandsText.webLabel),
        ),
      ],
      builder: (context, controller, _) => Semantics(
        button: true,
        expanded: controller.isOpen,
        child: Material(
          color: HandsColors.onTealFill,
          borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          child: InkWell(
            focusNode: _focus,
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
            onTap: () =>
                controller.isOpen ? controller.close() : controller.open(),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                spacing: 12,
                children: [
                  Avatar(
                    name: ot.fullName,
                    photo: ot.photo,
                    size: HandsSizes.webAvatar,
                    ring: true,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ot.fullName, style: HandsText.webRowName),
                        Text(
                          ot.clinic,
                          style: HandsText.webRowSub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  lineIcon(chevronUpIcon, HandsColors.white, 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A grey bar or circle standing in for content while it loads.
Widget _bone(double w, double h, {Color color = HandsColors.skeleton}) =>
    Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(h / 2),
      ),
    );

class _SidebarSkeleton extends StatelessWidget {
  const _SidebarSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 12,
            children: [
              _bone(40, 40, color: HandsColors.onTealFill),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  _bone(120, 10, color: HandsColors.onTealFill),
                  _bone(160, 8, color: HandsColors.onTealFill),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}

/// The W-state-loading skeleton: the header, KPI cards, chart and table.
class _PageSkeleton extends StatelessWidget {
  const _PageSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        WebCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            spacing: 18,
            children: [
              _bone(72, 72),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [_bone(220, 22), _bone(320, 12)],
              ),
            ],
          ),
        ),
        Row(
          spacing: 14,
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: WebCard(
                  child: SizedBox(height: 104, child: _bone(80, 24)),
                ),
              ),
          ],
        ),
        WebCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              _bone(200, 18),
              Container(
                height: 140,
                decoration: BoxDecoration(
                  color: HandsColors.skeleton,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
        WebCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            spacing: 10,
            children: [
              for (var i = 0; i < 5; i++)
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: HandsColors.skeleton,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
