/// يعيد الرقم بالصيغة الدولية الموحّدة `9665XXXXXXXX`، أو null إن
/// لم يكن رقم جوال سعودي صالحًا.
///
/// يقبل الصيغ المحلية والدولية الشائعة (+966 و00966 و0) بعد إزالة
/// المسافات والشرطات والأقواس، ويتطلب أن يبدأ الرقم المحلي بـ 5 متبوعًا
/// بثمانية أرقام.
String? canonicalSaudiPhone(String phone) {
  var value = phone.trim().replaceAll(
    RegExp(r'[\s\-()]'),
    '',
  );

  value = value.replaceFirst(
    RegExp(r'^(?:\+?966|00966|0)+'),
    '',
  );

  if (!RegExp(r'^5\d{8}$').hasMatch(value)) return null;

  return '966$value';
}

/// يتحقق من أن [phone] رقم جوال سعودي بصيغة مقبولة.
bool isValidSaudiPhone(String phone) {
  return canonicalSaudiPhone(phone) != null;
}
