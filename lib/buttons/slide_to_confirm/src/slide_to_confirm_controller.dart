import 'package:flutter/foundation.dart';

/// Where a `SlideToConfirm` stands.
enum SlideToConfirmStatus {
  /// Waiting to be slid.
  idle,

  /// Slid, and the work is running.
  loading,

  /// The work finished well.
  success,
}

/// What the button offers to its controller.
abstract interface class SlideToConfirmHandle {
  /// Where it stands.
  SlideToConfirmStatus get status;

  /// Slides by itself; false when it cannot now.
  bool confirm();

  /// Goes back to the start.
  void reset();
}

/// Moves a `SlideToConfirm` from outside, and tells where it stands.
///
/// Its listeners hear every change of [status]. Whoever creates it disposes it.
class SlideToConfirmController extends ChangeNotifier {
  SlideToConfirmHandle? _button;

  /// Whether a button is using it now.
  bool get isAttached => _button != null;

  /// Where the button stands; idle when there is none.
  SlideToConfirmStatus get status =>
      _button?.status ?? SlideToConfirmStatus.idle;

  /// Slides the button by itself, as if a finger did. Returns false, and does
  /// nothing, when it is disabled, already running or done.
  bool confirm() => _button?.confirm() ?? false;

  /// Takes the button back to the start. Work already running is not stopped,
  /// but its end no longer changes the button. Does nothing without a button.
  void reset() => _button?.reset();

  /// Called by the button when it appears.
  void attach(SlideToConfirmHandle button) {
    assert(
      _button == null || identical(_button, button),
      'A SlideToConfirmController moves one button at a time',
    );
    _button = button;
  }

  /// Called by the button when it goes away.
  void detach(SlideToConfirmHandle button) {
    if (identical(_button, button)) _button = null;
  }

  /// Called by the button when its status changes.
  void statusChanged() => notifyListeners();
}
