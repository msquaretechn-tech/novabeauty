import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../offers/data/repositories/offers_repository_impl.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../../data/repositories/checkout_repository_impl.dart';
import '../../domain/entities/booking_draft.dart';
import '../../domain/entities/booking_quote.dart';
import '../../domain/repositories/checkout_repository.dart';
import '../../domain/usecases/apply_coupon.dart';
import '../bloc/booking_summary_cubit.dart';
import '../widgets/bill_card.dart';

class BookingSummaryPage extends StatelessWidget {
  final BookingDraft draft;
  final CheckoutRepository? repository;
  final ProfileRepository? profileRepository;

  const BookingSummaryPage({
    super.key,
    required this.draft,
    this.repository,
    this.profileRepository,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = BookingSummaryCubit(
          draft,
          ApplyCoupon(repository ?? const CheckoutRepositoryImpl()),
          profileRepository: profileRepository,
        )
          ..loadAddresses()
          ..loadAdditionalCharges();
        if (draft.couponCode != null && draft.couponCode!.isNotEmpty) {
          cubit.apply(draft.couponCode!);
        }
        return cubit;
      },
      child: const _BookingSummaryView(),
    );
  }
}

class _BookingSummaryView extends StatefulWidget {
  const _BookingSummaryView();

  @override
  State<_BookingSummaryView> createState() => _BookingSummaryViewState();
}

class _BookingSummaryViewState extends State<_BookingSummaryView> {
  final _coupon = TextEditingController();
  late final TextEditingController _instructions;

  @override
  void initState() {
    super.initState();
    _instructions = TextEditingController(
      text: context.read<BookingSummaryCubit>().state.draft.specialInstructions ??
          '',
    );
  }

  @override
  void dispose() {
    _coupon.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _showAvailableCoupons(
    BuildContext context,
    BookingSummaryCubit cubit,
  ) async {
    final offers = await const OffersRepositoryImpl().getOffers();
    if (!context.mounted) return;
    if (offers.coupons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active coupons available right now.')),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Available Coupons', style: AppTextStyles.h2),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: offers.coupons.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final c = offers.coupons[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(c.code, style: AppTextStyles.bodyStrong),
                      subtitle: Text(
                        '${c.title}\n${c.condition}',
                        style: AppTextStyles.caption,
                      ),
                      isThreeLine: true,
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _coupon.text = c.code;
                          cubit.apply(c.code);
                        },
                        child: const Text('Apply'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookingSummaryCubit, BookingSummaryState>(
      builder: (context, state) {
        final draft = state.draft;
        return Scaffold(
          appBar: const AppTopBar(title: 'Booking Summary'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (draft.services != null && draft.services!.length > 1) ...[
                      Text(
                        'Selected Services (${draft.services!.length})',
                        style: AppTextStyles.h3,
                      ),
                      const SizedBox(height: 10),
                      for (final s in draft.services!) ...[
                        Row(
                          children: [
                            AppImage(
                              s['image']?.toString(),
                              width: 36,
                              height: 36,
                              borderRadius: BorderRadius.circular(8),
                              placeholderIcon: Icons.spa_outlined,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${s['name'] ?? 'Service'}',
                                    style: AppTextStyles.bodyStrong,
                                  ),
                                  Text(
                                    'Qty ${s['quantity'] ?? 1} · ${s['duration_minutes'] ?? 45} mins',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              (((s['price'] is num
                                          ? (s['price'] as num).toDouble()
                                          : double.tryParse('${s['price']}') ??
                                              0) *
                                      (s['quantity'] is int
                                          ? s['quantity'] as int
                                          : int.tryParse('${s['quantity']}') ??
                                              1)))
                                  .rupees,
                              style: AppTextStyles.price,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ] else
                      Row(
                        children: [
                          AppImage(
                            draft.image,
                            width: 40,
                            height: 40,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(draft.serviceName, style: AppTextStyles.h3),
                                Text(
                                  '${draft.durationMinutes} mins · ${draft.price.rupees}',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    const Divider(height: 24, color: AppColors.border),
                    _IconLine(
                      Icons.calendar_today_outlined,
                      draft.dateTime?.fullDateTime ?? 'Choose a date',
                    ),
                    const SizedBox(height: 8),
                    _IconLine(
                      Icons.person_outline,
                      'Beautician: ${draft.beauticianName}',
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _IconLine(
                            Icons.location_on_outlined,
                            draft.address.isNotEmpty
                                ? draft.address
                                : (state.loadingAddresses
                                    ? 'Loading address...'
                                    : 'No address selected'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _showAddressPicker(context, state),
                          child: Text(
                            draft.address.isEmpty ? 'Select' : 'Change',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.allServices),
                  child: Text(
                    '+ Add More Services',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (state.discount > 0 &&
                  (state.draft.couponCode?.isNotEmpty ?? false))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${state.draft.couponCode} Applied',
                              style: AppTextStyles.bodyStrong.copyWith(
                                color: AppColors.success,
                                fontSize: 13,
                              ),
                            ),
                            if (state.couponResult?.title != null)
                              Text(
                                state.couponResult!.title!,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          _coupon.clear();
                          context.read<BookingSummaryCubit>().removeCoupon();
                        },
                        child: Text(
                          'Remove',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _coupon,
                        textCapitalization: TextCapitalization.characters,
                        style: AppTextStyles.bodyStrong,
                        decoration: InputDecoration(
                          hintText: 'Enter coupon code (e.g. FIRST ORDER)...',
                          hintStyle: AppTextStyles.caption,
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 76,
                      child: CustomButton(
                        label: 'Apply',
                        size: CustomButtonSize.medium,
                        isLoading: state.applying,
                        onPressed: () => context
                            .read<BookingSummaryCubit>()
                            .apply(_coupon.text),
                      ),
                    ),
                  ],
                ),
                if (state.couponMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Text(
                      state.couponMessage!,
                      style: AppTextStyles.caption.copyWith(
                        color: state.couponError
                            ? AppColors.danger
                            : AppColors.success,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => _showAvailableCoupons(
                      context,
                      context.read<BookingSummaryCubit>(),
                    ),
                    child: Text(
                      'View Available Coupons',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.note_alt_outlined,
                          size: 16,
                          color: AppColors.navy,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Special Instructions',
                          style: AppTextStyles.h3,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(Optional)',
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _instructions,
                      minLines: 2,
                      maxLines: 3,
                      maxLength: 250,
                      textCapitalization: TextCapitalization.sentences,
                      style: AppTextStyles.body,
                      onChanged: context
                          .read<BookingSummaryCubit>()
                          .setSpecialInstructions,
                      decoration: InputDecoration(
                        hintText:
                            'e.g., Call on arrival, sensitive skin, parking info...',
                        hintStyle: AppTextStyles.caption,
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.surfaceMuted.withValues(alpha: 0.4),
                        counterStyle: AppTextStyles.caption.copyWith(
                          fontSize: 10,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppColors.navy,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              BillCard(bill: state.bill),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: CustomButton(
                label: 'Proceed to Payment',
                onPressed: () {
                  if (draft.dateTime == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please select an appointment date and time slot.'),
                      ),
                    );
                    return;
                  }
                  if (draft.address.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text(
                          'Please add a service address before proceeding.',
                        ),
                        action: SnackBarAction(
                          label: 'Add Address',
                          textColor: AppColors.gold,
                          onPressed: () async {
                            final cubit = context.read<BookingSummaryCubit>();
                            await Navigator.pushNamed(
                              context,
                              AppRoutes.addresses,
                            );
                            if (context.mounted) {
                              cubit.loadAddresses();
                            }
                          },
                        ),
                      ),
                    );
                    return;
                  }
                  Navigator.pushNamed(
                    context,
                    AppRoutes.payment,
                    arguments: BookingQuote(draft: draft, bill: state.bill),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAddressPicker(BuildContext context, BookingSummaryState state) {
    final cubit = context.read<BookingSummaryCubit>();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Select Service Address', style: AppTextStyles.h2),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(sheetCtx);
                      await Navigator.pushNamed(context, AppRoutes.addresses);
                      if (context.mounted) {
                        cubit.loadAddresses();
                      }
                    },
                    child: Text(
                      '+ Add / Manage',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.addresses.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No saved addresses found. Tap "+ Add / Manage" to add your service address.',
                    style: AppTextStyles.body,
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: state.addresses.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final addr = state.addresses[index];
                      final isSelected = '${state.draft.addressId}' == addr.id;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.location_on_outlined,
                          color: isSelected ? AppColors.gold : AppColors.navy,
                        ),
                        title: Text(addr.label, style: AppTextStyles.bodyStrong),
                        subtitle: Text(addr.line, style: AppTextStyles.caption),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.gold,
                              )
                            : null,
                        onTap: () {
                          cubit.selectAddress(addr);
                          Navigator.pop(sheetCtx);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _IconLine(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 14, color: AppColors.navy),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: AppTextStyles.caption.copyWith(color: AppColors.navy),
        ),
      ),
    ],
  );
}
