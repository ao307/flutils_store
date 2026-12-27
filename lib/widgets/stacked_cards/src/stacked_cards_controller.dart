import 'package:flutter/widgets.dart';

/// What a [StackedCardsController] asks of its pile. Not exported.
abstract interface class StackedCardsHandle {
  /// The item on the front card, null when none is left.
  int? get frontIndex;

  /// Whether a card has left and can come back.
  bool get canUndo;

  /// Sends the front card away.
  bool swipe(AxisDirection direction);

  /// Brings the last card back.
  bool undo();

  /// Puts an item in front, with no animation.
  void jumpTo(int index);
}

/// Moves a `StackedCards` from outside: from a button, a timer, anything.
///
/// ```dart
/// late final StackedCardsController cards;
///
/// // in initState
/// cards = StackedCardsController();
///
/// // from anywhere
/// cards.swipe(AxisDirection.right);
/// cards.undo();
/// ```
///
/// It notifies its listeners when its pile appears and whenever [index] changes,
/// so a page counter can simply listen to it. Whoever
/// creates it disposes it. One controller drives one pile.
class StackedCardsController extends ChangeNotifier {
  StackedCardsHandle? _pile;

  /// Whether a pile is on screen and listening.
  bool get isAttached => _pile != null;

  /// The index of the front card's item; null when no card is left, or when no
  /// pile is attached.
  int? get index => _pile?.frontIndex;

  /// Whether [undo] would bring a card back now.
  bool get canUndo => _pile?.canUndo ?? false;

  /// Sends the front card away towards [direction], even one the user is not
  /// allowed to drag to.
  ///
  /// Returns false, and does nothing, when no card is left, when a finger is
  /// holding the card, or when no pile is attached.
  bool swipe(AxisDirection direction) => _pile?.swipe(direction) ?? false;

  /// Brings the last card back from where it went.
  ///
  /// Returns false, and does nothing, when there is none, when a finger is
  /// holding the front card, or when no pile is attached.
  bool undo() => _pile?.undo() ?? false;

  /// Puts the item at [index] in front at once, and forgets what [undo] could
  /// bring back. Does nothing when no pile is attached.
  void jumpTo(int index) => _pile?.jumpTo(index);

  /// Called by the pile when it appears. Not for you to call.
  void attach(StackedCardsHandle pile) => _pile = pile;

  /// Called by the pile when it goes. Not for you to call.
  void detach(StackedCardsHandle pile) {
    // Another pile may have taken over in the same frame.
    if (_pile == pile) _pile = null;
  }

  /// Called by the pile when its front card changes. Not for you to call.
  void frontChanged() => notifyListeners();
}
