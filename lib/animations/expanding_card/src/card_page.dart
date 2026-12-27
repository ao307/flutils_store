import 'package:flutter/material.dart';

import 'expanding_card_style.dart';

/// The ready page of an `ExpandingCard`: the card at the top, as wide as the
/// screen, the details under it, and a button to close.
class CardPage extends StatelessWidget {
  /// Creates the page.
  const CardPage({
    super.key,
    required this.card,
    required this.shape,
    required this.details,
    required this.style,
    required this.onClose,
  });

  /// What the card shows.
  final Widget card;

  /// The width of the card for each unit of its height, which it keeps here:
  /// that is what makes the two read as one.
  final double shape;

  /// What is under it.
  final Widget details;

  /// The look.
  final ExpandingCardStyle style;

  /// Goes back to the card.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final edges = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: style.color ?? Theme.of(context).colorScheme.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: edges.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(aspectRatio: shape, child: card),
                Align(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth:
                          style.detailsWidth + style.detailsPadding.horizontal,
                    ),
                    child: Padding(
                      padding: style.detailsPadding,
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: details,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (style.closeButton)
            PositionedDirectional(
              top: edges.top + 12,
              end: 16,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: onClose,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0x73000000),
                  foregroundColor: const Color(0xFFFFFFFF),
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
        ],
      ),
    );
  }
}
