import 'package:flutter/material.dart';

import 'expanding_card_controller.dart';
import 'expanding_card_route.dart';
import 'expanding_card_style.dart';

/// Builds the page of an [ExpandingCard]. Call [close] from a button of its own
/// to go back to the card.
typedef ExpandingCardPageBuilder =
    Widget Function(BuildContext context, VoidCallback close);

/// A card that grows into a whole page where it stands, and goes back to its
/// place when the page is closed or pulled down.
///
/// ```dart
/// ExpandingCard(
///   pageBuilder: (context, close) => Scaffold(
///     appBar: AppBar(leading: CloseButton(onPressed: close)),
///     body: const Text('The whole story'),
///   ),
///   child: const Padding(
///     padding: EdgeInsets.all(24),
///     child: Text('The short one'),
///   ),
/// )
/// ```
///
/// Start the page with what the card shows, at the same proportions, and the
/// two read as one thing that grows.
///
/// The card is drawn a second time while it travels, over the pages of the
/// `Navigator`. So nothing in it can have a `GlobalKey`, and what it reads from
/// a provider must be provided above the `Navigator`, or handed to it.
class ExpandingCard extends StatefulWidget {
  /// Creates a card that opens into the page of [pageBuilder].
  const ExpandingCard({
    super.key,
    required this.child,
    required this.pageBuilder,
    this.controller,
    this.style = const ExpandingCardStyle(),
    this.enabled = true,
    this.rootNavigator = true,
    this.onOpened,
    this.onClosed,
    this.semanticLabel,
  });

  /// The card. Its corners are cut by [ExpandingCardStyle.radius].
  final Widget child;

  /// The page.
  final ExpandingCardPageBuilder pageBuilder;

  /// Opens and closes it from outside.
  final ExpandingCardController? controller;

  /// The look and the feel.
  final ExpandingCardStyle style;

  /// Whether a tap opens it. The controller still does when it is false.
  final bool enabled;

  /// Whether the page covers everything, a bottom bar included. When false, it
  /// opens in the nearest `Navigator`.
  final bool rootNavigator;

  /// Called when the page has filled the screen.
  final VoidCallback? onOpened;

  /// Called when the card is back in its place; not when the card itself was
  /// removed meanwhile.
  final VoidCallback? onClosed;

  /// What a screen reader calls it; without it, it reads the card.
  final String? semanticLabel;

  @override
  State<ExpandingCard> createState() => _ExpandingCardState();
}

class _ExpandingCardState extends State<ExpandingCard>
    implements ExpandingCardHandle {
  ExpandingCardRoute? _route;
  bool _pressed = false;
  bool _focused = false;

  @override
  bool get isOpen => _route != null;

  @override
  void initState() {
    super.initState();
    widget.controller?.attach(this);
  }

  @override
  void didUpdateWidget(ExpandingCard old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.detach(this);
      widget.controller?.attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller?.detach(this);
    super.dispose();
  }

  @override
  bool open() {
    if (isOpen) return false;
    final navigator = Navigator.of(
      context,
      rootNavigator: widget.rootNavigator,
    );
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final route = ExpandingCardRoute(
      style: widget.style,
      still: still,
      page: widget.pageBuilder,
      // Read again on the way back: the list may have scrolled, the screen may
      // have turned, or the card may be gone.
      readCard: () => _read(navigator),
      onOpened: () => widget.onOpened?.call(),
    );
    setState(() {
      _route = route;
      _pressed = false;
    });
    navigator.push(route);
    route.completed.whenComplete(() {
      if (!mounted || _route != route) return;
      setState(() => _route = null);
      widget.controller?.changed();
      widget.onClosed?.call();
    });
    widget.controller?.changed();
    return true;
  }

  @override
  bool close() {
    final route = _route;
    if (route == null || !route.isActive) return false;
    route.navigator!
      ..popUntil((other) => other == route)
      ..pop();
    return true;
  }

  CardInPlace? _read(NavigatorState navigator) {
    if (!mounted) return null;
    final box = context.findRenderObject();
    final screen = navigator.overlay?.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    if (screen is! RenderBox) return null;
    return CardInPlace(
      rect: MatrixUtils.transformRect(
        box.getTransformTo(screen),
        Offset.zero & box.size,
      ),
      size: box.size,
      // The card is moved out of its place in the tree while it travels, and
      // must still see the text style and the direction it had there.
      child: InheritedTheme.capture(from: context, to: navigator.context).wrap(
        Directionality(
          textDirection: Directionality.of(context),
          child: widget.child,
        ),
      ),
    );
  }

  void _press(bool pressed) {
    if (mounted && _pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final corners = BorderRadius.circular(style.radius);
    final colors = Theme.of(context).colorScheme;
    final canTap = widget.enabled && !isOpen;
    return Visibility(
      // Its place stays empty while the card is away.
      visible: !isOpen,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Semantics(
        button: true,
        enabled: widget.enabled,
        label: widget.semanticLabel,
        onTap: canTap ? open : null,
        child: FocusableActionDetector(
          enabled: canTap,
          mouseCursor: canTap
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onShowFocusHighlight: (focused) => setState(() => _focused = focused),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => open(),
            ),
          },
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTapDown: canTap ? (_) => _press(true) : null,
            onTapCancel: canTap ? () => _press(false) : null,
            onTap: canTap ? open : null,
            child: AnimatedScale(
              scale: _pressed ? style.pressedScale : 1,
              duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: style.color ?? colors.surface,
                  borderRadius: corners,
                  boxShadow: style.shadow,
                ),
                position: DecorationPosition.background,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: corners,
                    border: _focused
                        ? Border.all(color: colors.primary, width: 3)
                        : null,
                  ),
                  child: ClipRRect(borderRadius: corners, child: widget.child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
