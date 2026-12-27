import 'package:flutter/foundation.dart';

import 'golden_crack_style.dart';

/// What the field offers to its controller.
abstract interface class GoldenCrackHandle {
  /// What the field shows.
  GoldenCrackStatus get status;

  /// Whether an answer is awaited.
  bool get isChecking;

  /// Checks the text.
  Future<bool> submit();

  /// Empties the field and makes it whole.
  void reset();
}

/// Moves a `GoldenCrack.field` from anywhere: a button of the page, a tap on a
/// picture, a code that came in a message.
///
/// ```dart
/// late final GoldenCrackController door;
///
/// // in initState
/// door = GoldenCrackController();
///
/// // in build
/// GoldenCrack.field(controller: door, check: isRight);
///
/// // from anywhere
/// door.submit();
/// ```
///
/// Its listeners hear when [status] or [isChecking] changes. Whoever creates it
/// disposes it.
class GoldenCrackController extends ChangeNotifier {
  GoldenCrackHandle? _field;

  /// Whether a field is using it now.
  bool get isAttached => _field != null;

  /// What the field shows; whole while there is none.
  GoldenCrackStatus get status => _field?.status ?? GoldenCrackStatus.whole;

  /// Whether `check` is still looking for its answer.
  bool get isChecking => _field?.isChecking ?? false;

  /// Checks what is written, as the button in the field does, and gives the
  /// answer. While one is awaited, it is the same one; with no field on the
  /// screen, it is false.
  Future<bool> submit() async => await _field?.submit() ?? false;

  /// Empties the field and makes it whole. An answer still awaited is ignored.
  void reset() => _field?.reset();

  /// Called by the field when it appears.
  void attach(GoldenCrackHandle field) {
    assert(
      _field == null || identical(_field, field),
      'A GoldenCrackController moves one field at a time',
    );
    _field = field;
  }

  /// Called by the field when it goes away.
  void detach(GoldenCrackHandle field) {
    if (identical(_field, field)) _field = null;
  }

  /// Called by the field when something changed.
  void changed() => notifyListeners();
}
