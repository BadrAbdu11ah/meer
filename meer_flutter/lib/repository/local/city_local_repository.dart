import 'dart:async';

import 'package:meer_client/meer_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// يحتفظ بالمدينة المختارة حاليًا ويحفظها على الجهاز.
class CityLocalRepository {
  static const _key = 'selected_city';

  MeerCity _current = MeerCity.madinah;

  // يتغير عند كل عملية save حتى نكتشف عمليات load القديمة.
  int _revision = 0;

  // تسلسل عمليات الحفظ لمنع كتابة مدينة قديمة بعد مدينة أحدث.
  Future<void> _saveQueue = Future<void>.value();

  /// المدينة المختارة حاليًا (الافتراضي: المدينة المنورة).
  MeerCity get current => _current;

  /// يحمّل المدينة المحفوظة.
  /// يرجع true إذا وُجدت مدينة محفوظة ولم يتم تجاوز الطلب.
  Future<bool> load() async {
    final revision = _revision;
    final pendingSaves = _saveQueue;

    // انتظر عمليات الحفظ التي بدأت قبل هذا التحميل.
    await pendingSaves;

    if (revision != _revision) {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();

    // ربما اختار المستخدم مدينة أثناء انتظار SharedPreferences.
    if (revision != _revision) {
      return false;
    }

    final saved = MeerCity.values.asNameMap()[prefs.getString(_key)];

    if (saved == null) {
      return false;
    }

    _current = saved;
    return true;
  }

  /// يحفظ المدينة المختارة.
  Future<void> save(MeerCity city) async {
    final revision = ++_revision;

    // تحديث القيمة المحلية فورًا، دون انتظار التخزين.
    _current = city;

    final previousSave = _saveQueue;
    final completer = Completer<void>();

    _saveQueue = completer.future;

    try {
      await previousSave;

      // تخطّ عملية الحفظ إذا سبقها اختيار أحدث.
      if (revision != _revision) {
        return;
      }

      final prefs = await SharedPreferences.getInstance();

      if (revision != _revision) {
        return;
      }

      await prefs.setString(_key, city.name);
    } finally {
      // إبقاء طابور الحفظ صالحًا حتى لو فشلت عملية التخزين.
      completer.complete();
    }
  }
}
