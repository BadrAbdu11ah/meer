# إصلاح أيقونة الإشعارات لمِيْر

1. انسخ المجلد `drawable` إلى `meer_flutter/android/app/src/main/res/` بحيث يصبح المسار:
   `android/app/src/main/res/drawable/ic_notification.png`
2. انسخ `raw/keep.xml` إلى `meer_flutter/android/app/src/main/res/raw/keep.xml`. إذا كان `keep.xml` موجودًا بالفعل، ادمج قاعدة `@drawable/ic_notification` معه ولا تستبدل قواعده الحالية.
3. في `notification_service.dart` غيّر:
   `AndroidInitializationSettings('@mipmap/ic_launcher')`
   إلى:
   `AndroidInitializationSettings('ic_notification')`
4. شغّل `flutter clean` ثم أعد بناء APK release.

الأيقونة أحادية اللون باللون الأبيض وخلفيتها شفافة، ومبنية من شعار مِيْر لتناسب قناع أيقونة إشعار Android.
