import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/home/screen/widgets/home_header.dart';

void main() {
  testWidgets('home header displays the Meer logo and brand text', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<HomeBloc>.value(
          value: _HomeBlocFake(),
          child: const Scaffold(body: HomeHeader()),
        ),
      ),
    );

    expect(find.text('مير'), findsOneWidget);
    expect(find.text('سوق الأسر المنتجة'), findsOneWidget);

    final logoFinder = find.byWidgetPredicate(
      (widget) {
        if (widget is! Image) return false;
        final image = widget.image;
        return image is AssetImage &&
            image.assetName == 'assets/images/meer_logo.png';
      },
    );
    expect(logoFinder, findsOneWidget);
    expect(tester.widget<Image>(logoFinder).semanticLabel, 'شعار مير');
  });
}

class _HomeBlocFake implements HomeBloc {
  @override
  MeerCity get city => MeerCity.values.first;

  @override
  HomeState get state => const HomeState.initial();

  @override
  Stream<HomeState> get stream => const Stream<HomeState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
