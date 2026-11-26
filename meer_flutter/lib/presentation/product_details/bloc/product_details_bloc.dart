import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

part 'product_details_event.dart';
part 'product_details_state.dart';
part 'product_details_bloc.freezed.dart';

class ProductDetailsBloc
    extends Bloc<ProductDetailsEvent, ProductDetailsState> {
  final SellerRepository _sellerRepository;

  ProductDetailsBloc(this._sellerRepository)
    : super(const ProductDetailsState.initial()) {
    on<ProductDetailsOwnershipCheckRequested>(
      _onOwnershipCheckRequested,
    );
  }

  /// التحقق مما إذا كان المنتج تابعًا للمستخدم الحالي.
  Future<void> _onOwnershipCheckRequested(
    ProductDetailsOwnershipCheckRequested event,
    Emitter<ProductDetailsState> emit,
  ) async {
    emit(const ProductDetailsState.loading());

    try {
      final result = await _sellerRepository.getMyProfile();

      result.fold(
        (failure) {
          emit(ProductDetailsState.error(failure.message));
        },
        (profile) {
          final currentProfileId = profile.id;

          if (currentProfileId == null) {
            emit(
              const ProductDetailsState.error(
                'تعذر التحقق من ملكية المنتج. حاول مرة أخرى.',
              ),
            );
            return;
          }

          emit(
            ProductDetailsState.loaded(
              isOwnProduct: currentProfileId == event.sellerId,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      emit(
        const ProductDetailsState.error(
          'حدث خطأ أثناء التحقق من ملكية المنتج.',
        ),
      );
    }
  }
}
