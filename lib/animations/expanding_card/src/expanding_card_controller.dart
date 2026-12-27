import 'package:flutter/foundation.dart';

/// What the card offers to its controller.
abstract interface class ExpandingCardHandle {
  /// Whether the page is open.
  bool get isOpen;

  /// Opens the page; false when it is open already.
  bool open();

  /// Closes the page; false when it is closed already.
  bool close();
}

/// Opens and closes an `ExpandingCard` from outside.
///
/// Its listeners hear when the card opens and when it is back in its place.
/// Whoever creates it disposes it.
class ExpandingCardController extends ChangeNotifier {
  ExpandingCardHandle? _card;

  /// Whether a card is using it now.
  bool get isAttached => _card != null;

  /// Whether the page is open. It stays true until the card is back.
  bool get isOpen => _card?.isOpen ?? false;

  /// Opens the page. Returns false, and does nothing, when it is open already.
  bool open() => _card?.open() ?? false;

  /// Closes the page, and any page opened over it. Returns false, and does
  /// nothing, when it is closed already.
  bool close() => _card?.close() ?? false;

  /// Called by the card when it appears.
  void attach(ExpandingCardHandle card) {
    assert(
      _card == null || identical(_card, card),
      'An ExpandingCardController moves one card at a time',
    );
    _card = card;
  }

  /// Called by the card when it goes away.
  void detach(ExpandingCardHandle card) {
    if (identical(_card, card)) _card = null;
  }

  /// Called by the card when [isOpen] changes.
  void changed() => notifyListeners();
}
