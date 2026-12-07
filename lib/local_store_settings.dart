import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStoreSettings extends ChangeNotifier {
  LocalStoreSettings._();

  static const String _legacyStoreName = 'عطور حسين رائد';
  static const List<String> _defaults = ['حسين رعد براند', '9647830120286'];
  static const String _storageKey = 'local_store_settings';

  static final LocalStoreSettings instance = LocalStoreSettings._();

  String _storeName = _defaults[0];
  String _whatsAppNumber = _defaults[1];

  String get storeName => _storeName;
  String get whatsAppNumber => _whatsAppNumber;

  Future<void> load() async {
    final List<String>? saved = (await SharedPreferences.getInstance())
        .getStringList(_storageKey);
    if (saved == null) {
      _storeName = _defaults[0];
      _whatsAppNumber = _defaults[1];
      notifyListeners();
      return;
    }
    if (saved.length != 2 || saved[0].trim().isEmpty) {
      throw const FormatException('إعدادات المتجر المحلية غير صالحة.');
    }

    final String phone = _normalizePhone(saved[1]);
    final String savedName = saved[0].trim();
    _storeName = savedName == _legacyStoreName ? _defaults[0] : savedName;
    _whatsAppNumber = phone;
    if (_storeName != savedName) {
      final bool migrated = await (await SharedPreferences.getInstance())
          .setStringList(_storageKey, [_storeName, phone]);
      if (!migrated) throw StateError('تعذر تحديث اسم المتجر على هذا الجهاز.');
    }
    notifyListeners();
  }

  Future<void> save({
    required String storeName,
    required String whatsAppNumber,
  }) async {
    final String name = storeName.trim();
    if (name.isEmpty || name.length > 40) {
      throw ArgumentError('اكتب اسمًا للمتجر لا يتجاوز 40 حرفًا.');
    }
    final String phone = _normalizePhone(whatsAppNumber);
    final bool saved = await (await SharedPreferences.getInstance())
        .setStringList(_storageKey, [name, phone]);
    if (!saved) throw StateError('تعذر حفظ الإعدادات على هذا الجهاز.');

    _storeName = name;
    _whatsAppNumber = phone;
    notifyListeners();
  }

  String _normalizePhone(String value) {
    final String phone = value.replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(phone)) {
      throw ArgumentError('أدخل رقم واتساب دوليًا صحيحًا مع رمز الدولة.');
    }
    return phone.replaceFirst('+', '');
  }
}
