import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../profile/data/repositories/profile_repository_impl.dart';
import '../../../profile/domain/entities/address.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../../../services/data/repositories/services_repository_impl.dart';
import '../../../services/domain/entities/additional_charge.dart';
import '../../domain/entities/bill.dart';
import '../../domain/entities/booking_draft.dart';
import '../../domain/entities/coupon_apply_result.dart';
import '../../domain/usecases/apply_coupon.dart';

class BookingSummaryState {
  final BookingDraft draft;
  final double discount;
  final bool applying;
  final String? couponMessage;
  final bool couponError;
  final CouponApplyResult? couponResult;
  final List<Address> addresses;
  final bool loadingAddresses;
  final List<AdditionalCharge> additionalCharges;

  const BookingSummaryState({
    required this.draft,
    this.discount = 0,
    this.applying = false,
    this.couponMessage,
    this.couponError = false,
    this.couponResult,
    this.addresses = const [],
    this.loadingAddresses = false,
    this.additionalCharges = const [],
  });

  Bill get bill => Bill.forSubtotal(
    draft.price,
    discount: discount,
    additionalCharges: additionalCharges,
  );

  BookingSummaryState copyWith({
    BookingDraft? draft,
    double? discount,
    bool? applying,
    String? couponMessage,
    bool clearCouponMessage = false,
    bool? couponError,
    CouponApplyResult? couponResult,
    bool clearCouponResult = false,
    List<Address>? addresses,
    bool? loadingAddresses,
    List<AdditionalCharge>? additionalCharges,
  }) => BookingSummaryState(
    draft: draft ?? this.draft,
    discount: discount ?? this.discount,
    applying: applying ?? this.applying,
    couponMessage: clearCouponMessage
        ? null
        : (couponMessage ?? this.couponMessage),
    couponError: couponError ?? this.couponError,
    couponResult: clearCouponResult
        ? null
        : (couponResult ?? this.couponResult),
    addresses: addresses ?? this.addresses,
    loadingAddresses: loadingAddresses ?? this.loadingAddresses,
    additionalCharges: additionalCharges ?? this.additionalCharges,
  );
}

class BookingSummaryCubit extends Cubit<BookingSummaryState> {
  final ApplyCoupon _applyCoupon;
  final ProfileRepository _profileRepository;

  BookingSummaryCubit(
    BookingDraft draft,
    this._applyCoupon, {
    ProfileRepository? profileRepository,
  }) : _profileRepository = profileRepository ?? ProfileRepositoryImpl.shared,
       super(BookingSummaryState(draft: draft));

  Future<void> loadAddresses() async {
    emit(state.copyWith(loadingAddresses: true));
    try {
      final addresses = await _profileRepository.getAddresses();
      BookingDraft updatedDraft = state.draft;
      final activeCity =
          (CurrentLocationService.cached?.city.trim().isNotEmpty == true)
          ? CurrentLocationService.cached!.city.trim()
          : (AuthSession.currentUser?['city']?.toString().trim() ?? '');
      if (addresses.isNotEmpty) {
        final matching = activeCity.isEmpty
            ? addresses
            : addresses
                  .where(
                    (a) =>
                        (a.city ?? '').trim().toLowerCase() ==
                        activeCity.toLowerCase(),
                  )
                  .toList();

        final existingMatch = updatedDraft.addressId == null
            ? null
            : matching
                  .where((a) => a.id == '${updatedDraft.addressId}')
                  .firstOrNull;

        if (existingMatch != null) {
          updatedDraft = updatedDraft.copyWith(
            address: existingMatch.line,
            addressId: existingMatch.id,
          );
        } else if (matching.isNotEmpty) {
          final selected = matching.firstWhere(
            (a) => a.isDefault,
            orElse: () => matching.first,
          );
          updatedDraft = updatedDraft.copyWith(
            address: selected.line,
            addressId: selected.id,
          );
        } else if (activeCity.isNotEmpty) {
          // Do not keep or auto-pick an address from another city (e.g. Delhi when Etawah is selected).
          updatedDraft = updatedDraft.copyWith(
            address: '',
            clearAddressId: true,
          );
        }
      } else if (AuthSession.isAuthenticated) {
        updatedDraft = updatedDraft.copyWith(
          address: '',
          clearAddressId: true,
        );
      }
      emit(
        state.copyWith(
          draft: updatedDraft,
          addresses: addresses,
          loadingAddresses: false,
        ),
      );
    } catch (_) {
      emit(state.copyWith(loadingAddresses: false));
    }
  }

  Future<void> loadAdditionalCharges({String? city}) async {
    try {
      final activeCity = (city != null && city.trim().isNotEmpty)
          ? city.trim()
          : (CurrentLocationService.cached?.city.trim().isNotEmpty == true)
          ? CurrentLocationService.cached!.city.trim()
          : (AuthSession.currentUser?['city']?.toString().trim() ?? '');
      final charges = await ServicesRepositoryImpl.shared
          .getVendorAdditionalCharges(city: activeCity);
      if (!isClosed) {
        emit(state.copyWith(additionalCharges: charges));
      }
    } catch (_) {}
  }

  void selectAddress(Address address) {
    emit(
      state.copyWith(
        draft: state.draft.copyWith(
          address: address.line,
          addressId: address.id,
        ),
      ),
    );
    if (address.city != null && address.city!.trim().isNotEmpty) {
      loadAdditionalCharges(city: address.city);
    }
  }

  void setSpecialInstructions(String value) {
    emit(
      state.copyWith(
        draft: state.draft.copyWith(specialInstructions: value),
      ),
    );
  }

  Future<void> apply(String code, {String? city}) async {
    final clean = code.trim();
    if (clean.isEmpty) return;
    emit(state.copyWith(applying: true));

    final result = await _applyCoupon(clean, state.draft.price, city: city);

    if (result.success && result.discountAmount > 0) {
      emit(
        state.copyWith(
          draft: state.draft.copyWith(couponCode: result.code ?? clean),
          discount: result.discountAmount,
          applying: false,
          couponError: false,
          couponMessage: result.message.isNotEmpty
              ? result.message
              : 'Coupon applied successfully',
          couponResult: result,
        ),
      );
    } else {
      emit(
        state.copyWith(
          discount: 0,
          applying: false,
          couponError: true,
          couponMessage: result.message.isNotEmpty
              ? result.message
              : 'Coupon not applicable',
          clearCouponResult: true,
        ),
      );
    }
  }

  void removeCoupon() {
    emit(
      state.copyWith(
        draft: state.draft.copyWith(couponCode: ''),
        discount: 0,
        applying: false,
        couponError: false,
        clearCouponMessage: true,
        clearCouponResult: true,
      ),
    );
  }
}
