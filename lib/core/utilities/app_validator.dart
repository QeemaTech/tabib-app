import 'package:easy_localization/easy_localization.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class AppValidator {
  AppValidator._();

  /// ================= Patterns =================

  static final _emailRegex = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+\-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+",
  );

  static final _digitsRegex = RegExp(r'^[0-9]+$');

  /// ================= Email =================

  static String? email(String? value) {
    final v = value?.trim();

    if (v == null || v.isEmpty) {
      return 'validation.email.required'.tr();
    }

    if (!_emailRegex.hasMatch(v)) {
      return 'validation.email.invalid'.tr();
    }

    return null;
  }

  /// ================= Password =================

  static String? password(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty) {
      return 'validation.password.required'.tr();
    }
    if (v.length < 8) {
      return 'validation.password.minLength'.tr();
    }
    return null;
  }

  /// ================= Confirm Password =================

  static String? confirmPassword(String? value, String password) {
    final v = value?.trim();
    if (v == null || v.isEmpty) {
      return 'validation.confirmPassword.required'.tr();
    }
    if (v != password) {
      return 'validation.confirmPassword.mismatch'.tr();
    }
    return null;
  }

  /// ================= Phone =================

  /// Validates a national phone number against the selected country dial code
  /// (e.g. `+252`). Falls back to a generic 6-15 digit check when the dial
  /// code is unknown.
  static String? phone(String? value, [String? dialCode]) {
    var v = value?.replaceAll(RegExp(r'[\s\-()]'), '') ?? '';

    if (v.isEmpty) {
      return 'validation.phone.required'.tr();
    }
    if (!_digitsRegex.hasMatch(v)) {
      return 'validation.phone.invalid'.tr();
    }
    // Drop the trunk prefix (leading zeros) typed in national format.
    v = v.replaceFirst(RegExp(r'^0+'), '');
    if (v.isEmpty) {
      return 'validation.phone.invalid'.tr();
    }

    final code = dialCode?.trim() ?? '';
    if (code.isEmpty) {
      return v.length >= 6 && v.length <= 15
          ? null
          : 'validation.phone.invalid'.tr();
    }

    try {
      final number = PhoneNumber.parse(
        '${code.startsWith('+') ? code : '+$code'}$v',
      );
      return number.isValid()
          ? null
          : 'validation.phone.invalidForCountry'.tr();
    } catch (_) {
      return 'validation.phone.invalidForCountry'.tr();
    }
  }

  /// ================= Name =================

  static String? name(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty) {
      return 'validation.name.required'.tr();
    }
    if (v.length < 3) {
      return 'validation.name.minLength'.tr();
    }
    return null;
  }

  /// ================= Note =================

  static String? note(String? value) {
    final v = value?.trim();

    if (v != null && v.length > 500) {
      return 'validation.note.maxLength'.tr();
    }

    return null;
  }

  /// ================= OTP =================

  static String? otp(String? value, {int length = 6}) {
    final v = value?.trim();

    if (v == null || v.isEmpty) {
      return 'validation.otp.required'.tr();
    }
    if (!_digitsRegex.hasMatch(v)) {
      return 'validation.otp.digitsOnly'.tr();
    }
    if (v.length != length) {
      return 'validation.otp.exactLength'.tr(args: ['$length']);
    }
    return null;
  }

  /// ================= City =================

  static String? city(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.city.required'.tr();
    }
    return null;
  }

  static String? shouldEnter(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.required'.tr();
    }
    return null;
  }
}
