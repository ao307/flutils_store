import 'package:flutter/services.dart';

/// Lets only digits through, and writes those of an Arabic or a Persian keyboard
/// as 0 to 9, so that what is checked is always the same.
class DigitsOnly extends TextInputFormatter {
  /// Creates the filter.
  const DigitsOnly();

  static final _dropped = RegExp('[^0-9٠-٩۰-۹]');

  /// Where the three sets of digits start: Latin, Arabic, Persian.
  static const _zeros = [0x30, 0x660, 0x6F0];

  static String _digits(String text) => String.fromCharCodes([
    for (final code in text.replaceAll(_dropped, '').codeUnits)
      code - _zeros.lastWhere((zero) => code >= zero) + _zeros.first,
  ]);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = _digits(newValue.text);
    if (text == newValue.text) return newValue;
    final cursor = newValue.selection.end;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: cursor < 0
            ? text.length
            : _digits(newValue.text.substring(0, cursor)).length,
      ),
    );
  }
}
