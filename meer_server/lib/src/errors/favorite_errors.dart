import 'package:meer_server/src/generated/protocol.dart';

class FavoriteErrors {
  static MeerException productDataUnavailable() => MeerException(
    code: 'FAVORITE_PRODUCT_DATA_UNAVAILABLE',
    message: 'تعذر تحميل بيانات أحد المنتجات المفضلة.',
  );

  static MeerException productNotFound() => MeerException(
    code: 'FAVORITE_PRODUCT_NOT_FOUND',
    message: 'المنتج غير موجود.',
  );
}
