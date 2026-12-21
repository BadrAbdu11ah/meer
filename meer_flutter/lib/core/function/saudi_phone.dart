/// يتحقق من أن [phone] رقم جوال سعودي بصيغة مقبولة.
///
/// يقبل الصيغ المحلية والدولية الشائعة (+966 و00966 و0) بعد إزالة
/// المسافات والشرطات والأقواس، ويتطلب أن يبدأ الرقم المحلي بـ 5 متبوعًا
/// بثمانية أرقام.
bool isValidSaudiPhone(String phone) {
  var value = phone.trim().replaceAll(
    RegExp(r'[\s\-()]'),
    '',
  );

  value = value.replaceFirst(
    RegExp(r'^(?:\+?966|00966|0)+'),
    '',
  );

  return RegExp(r'^5\d{8}$').hasMatch(value);
}
