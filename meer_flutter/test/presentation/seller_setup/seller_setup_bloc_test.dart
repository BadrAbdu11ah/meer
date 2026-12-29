import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/seller_setup/bloc/seller_setup_bloc.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

class _FakeSellerRepository extends Fake implements SellerRepository {
  var activateCalls = 0;
  String? lastStoreName;
  Either<Failure, MeerUserProfile> activateResult = Right(_profile());

  @override
  Future<Either<Failure, MeerUserProfile>> activateSeller({
    required String storeName,
    String? storeDescription,
    required String storeAddress,
    required MeerCity city,
    String? district,
    required double latitude,
    required double longitude,
    required bool offersDelivery,
    required double deliveryFee,
  }) async {
    activateCalls++;
    lastStoreName = storeName;
    return activateResult;
  }
}

class _FakeLocationService extends Fake implements LocationService {
  @override
  Future<({double latitude, double longitude})?> currentCoordinates() async {
    return (latitude: 24.5, longitude: 46.6);
  }
}

MeerUserProfile _profile({String phone = '966500000001'}) {
  return MeerUserProfile(
    authUserId: UuidValue.fromString('00000000-0000-4000-8000-000000000001'),
    fullName: 'بائع تجريبي',
    phone: phone,
    role: 'seller',
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  late _FakeSellerRepository sellerRepository;
  late SellerSetupBloc bloc;

  setUp(() {
    sellerRepository = _FakeSellerRepository();
    bloc = SellerSetupBloc(sellerRepository, _FakeLocationService());
  });

  tearDown(() => bloc.close());

  bool isFailure() =>
      bloc.state.maybeWhen(failure: (_) => true, orElse: () => false);

  String? failureMessage() => bloc.state.maybeWhen(
    failure: (message) => message,
    orElse: () => null,
  );

  bool isSuccess() =>
      bloc.state.maybeWhen(success: (_) => true, orElse: () => false);

  bool isLocationFound() => bloc.state.maybeWhen(
    locationFound: (_, _) => true,
    orElse: () => false,
  );

  void syncPhoneLink({required bool ready, required bool phoneLinked}) {
    bloc.add(
      SellerSetupEvent.phoneLinkStatusChanged(
        ready: ready,
        phoneLinked: phoneLinked,
      ),
    );
  }

  void submit({bool isEditing = false}) {
    bloc.add(
      SellerSetupEvent.submitted(
        storeName: 'متجر تجريبي',
        storeDescription: null,
        storeAddress: 'شارع الملك فهد',
        city: MeerCity.madinah,
        district: null,
        latitude: 24.5,
        longitude: 46.6,
        offersDelivery: false,
        deliveryFee: 0,
        isEditing: isEditing,
      ),
    );
  }

  test(
    'submission is blocked before any phone link status is synced',
    () async {
      submit();
      await pumpEventQueue();

      expect(isFailure(), isTrue);
      expect(
        failureMessage(),
        'يجب ربط رقم هاتفك الموثق قبل تفعيل البيع.',
      );
      expect(sellerRepository.activateCalls, 0);
    },
  );

  test('submission is blocked when phoneLinked is false after sync', () async {
    syncPhoneLink(ready: true, phoneLinked: false);
    submit();
    await pumpEventQueue();

    expect(isFailure(), isTrue);
    expect(sellerRepository.activateCalls, 0);
  });

  test(
    'submission is blocked when the link status is unconfirmed '
    '(ready=false), even if phoneLinked was reported true',
    () async {
      syncPhoneLink(ready: false, phoneLinked: true);
      submit();
      await pumpEventQueue();

      expect(isFailure(), isTrue);
      expect(sellerRepository.activateCalls, 0);
    },
  );

  test('a valid profile phone alone does not allow activation', () async {
    // الملف الشخصي يحمل رقمًا بصيغة صحيحة لكن PhoneLinkBloc
    // لم يزامن أي حالة — التفعيل مرفوض.
    sellerRepository.activateResult = Right(_profile(phone: '966501234567'));

    submit();
    await pumpEventQueue();

    expect(sellerRepository.activateCalls, 0);
    expect(isFailure(), isTrue);
  });

  test('activation proceeds once phoneLinked is confirmed', () async {
    syncPhoneLink(ready: true, phoneLinked: true);
    submit();
    await pumpEventQueue();

    expect(sellerRepository.activateCalls, 1);
    expect(sellerRepository.lastStoreName, 'متجر تجريبي');
    expect(isSuccess(), isTrue);
  });

  test(
    'a phone link update from false to true allows activation '
    'without reopening the screen',
    () async {
      syncPhoneLink(ready: true, phoneLinked: false);
      submit();
      await pumpEventQueue();

      expect(sellerRepository.activateCalls, 0);
      expect(isFailure(), isTrue);

      // المستخدم يربط الهاتف داخل الشاشة؛ المزامنة تفتح التفعيل.
      syncPhoneLink(ready: true, phoneLinked: true);
      submit();
      await pumpEventQueue();

      expect(sellerRepository.activateCalls, 1);
      expect(isSuccess(), isTrue);
    },
  );

  test(
    'a phone link update arriving in any state is not lost',
    () async {
      // التحديث يصل أثناء locating — حقول البوابة مستقلة عن
      // حالة الـ bloc فلا يضيع.
      bloc.add(const SellerSetupEvent.locationRequested());
      await pumpEventQueue();
      expect(isLocationFound(), isTrue);

      syncPhoneLink(ready: true, phoneLinked: true);

      submit();
      await pumpEventQueue();

      expect(sellerRepository.activateCalls, 1);
      expect(isSuccess(), isTrue);
    },
  );

  test('losing confirmed link status re-blocks activation', () async {
    syncPhoneLink(ready: true, phoneLinked: true);
    syncPhoneLink(ready: true, phoneLinked: false);
    submit();
    await pumpEventQueue();

    expect(sellerRepository.activateCalls, 0);
    expect(isFailure(), isTrue);
  });

  test(
    'editing an existing seller is allowed without phone link sync',
    () async {
      // لا مزامنة إطلاقًا: حقول البوابة تبقى غير مؤكدة،
      // لكن وضع التعديل لا يتطلبها.
      submit(isEditing: true);
      await pumpEventQueue();

      expect(sellerRepository.activateCalls, 1);
      expect(isSuccess(), isTrue);
    },
  );

  test(
    'editing an existing seller is allowed when phoneLinked is false',
    () async {
      syncPhoneLink(ready: true, phoneLinked: false);
      submit(isEditing: true);
      await pumpEventQueue();

      expect(sellerRepository.activateCalls, 1);
      expect(isSuccess(), isTrue);
    },
  );

  test(
    'editing still fails through the repository path, not the phone gate',
    () async {
      sellerRepository.activateResult = const Left(
        ServerFailure('خطأ من الخادم'),
      );

      submit(isEditing: true);
      await pumpEventQueue();

      expect(sellerRepository.activateCalls, 1);
      expect(isFailure(), isTrue);
      expect(failureMessage(), 'خطأ من الخادم');
    },
  );

  test('location flow still works alongside the phone gate', () async {
    bloc.add(const SellerSetupEvent.locationRequested());
    await pumpEventQueue();

    expect(isLocationFound(), isTrue);
    final coords = bloc.state.maybeWhen(
      locationFound: (latitude, longitude) => (latitude, longitude),
      orElse: () => null,
    );
    expect(coords, isNotNull);
    expect(coords!.$1, 24.5);
    expect(coords.$2, 46.6);
  });
}
