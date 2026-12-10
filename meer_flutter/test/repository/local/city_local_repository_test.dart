import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'selected_city': MeerCity.madinah.name,
    });
  });

  test('a load started before save is invalidated', () async {
    final repository = CityLocalRepository();

    // load يلتقط الإصدار الحالي ثم ينتظر اكتمال Future داخلي.
    final loadFuture = repository.load();

    // save يرفع الإصدار مباشرة، قبل أول await.
    final saveFuture = repository.save(MeerCity.madinah);

    expect(await loadFuture, isFalse);

    await saveFuture;

    expect(repository.current, MeerCity.madinah);

    final preferences = await SharedPreferences.getInstance();

    expect(
      preferences.getString('selected_city'),
      MeerCity.madinah.name,
    );
  });

  test('load restores the saved city when no newer save exists', () async {
    final repository = CityLocalRepository();

    final loaded = await repository.load();

    expect(loaded, isTrue);
    expect(repository.current, MeerCity.madinah);
  });
}
