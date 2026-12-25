import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../checkout/domain/entities/booking_draft.dart';
import '../../data/repositories/bookings_repository_impl.dart';
import '../../domain/entities/product_order.dart';
import '../../domain/entities/service_booking.dart';
import '../../domain/repositories/bookings_repository.dart';
import '../../domain/usecases/bookings_usecases.dart';
import '../bloc/bookings_cubit.dart';
import '../widgets/booking_card_shell.dart';
import '../widgets/rating_sheet.dart';

class BookingsPage extends StatefulWidget {
  final BookingsRepository? repository;
  final int refreshTick;

  const BookingsPage({super.key, this.repository, this.refreshTick = 0});

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  late final BookingsCubit _cubit;

  @override
  void initState() {
    super.initState();
    final repo = widget.repository ?? BookingsRepositoryImpl();
    _cubit = BookingsCubit(
      GetServiceBookings(repo),
      GetProductOrders(repo),
      CancelBooking(repo),
    )..load();
  }

  @override
  void didUpdateWidget(covariant BookingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTick != oldWidget.refreshTick) {
      _cubit.load();
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(value: _cubit, child: const _BookingsView());
  }
}

class _BookingsView extends StatelessWidget {
  const _BookingsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<BookingsCubit, BookingsState>(
          builder: (context, state) {
            final cubit = context.read<BookingsCubit>();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Text('My Bookings', style: AppTextStyles.h1),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      for (final (i, label) in ['Services', 'Products'].indexed)
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => cubit.selectTab(i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: state.tab == i
                                    ? AppColors.surface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  if (state.tab == i)
                                    BoxShadow(
                                      color: AppColors.navy.withValues(
                                        alpha: 0.06,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                ],
                              ),
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodyStrong.copyWith(
                                  fontSize: 12.5,
                                  color: state.tab == i
                                      ? AppColors.navy
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.loading
                      ? const AppLoader()
                      : RefreshIndicator(
                          onRefresh: () => cubit.load(),
                          child: state.tab == 0
                              ? _ServicesList(bookings: state.services)
                              : _ProductsList(orders: state.products),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ServicesList extends StatelessWidget {
  final List<ServiceBooking> bookings;

  const _ServicesList({required this.bookings});

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return const Center(
        child: Text('No upcoming bookings', style: AppTextStyles.caption),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
      itemCount: bookings.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final b = bookings[i];
        final (statusLabel, statusBg, statusFg) = switch (b.status) {
          BookingStatus.confirmed => (
            'Confirmed',
            AppColors.successTint,
            AppColors.success,
          ),
          BookingStatus.pending => (
            'Pending',
            AppColors.warningTint,
            AppColors.warning,
          ),
          BookingStatus.completed => (
            'Completed',
            AppColors.surfaceMuted,
            AppColors.navy,
          ),
          BookingStatus.cancelled => (
            'Cancelled',
            AppColors.dangerTint,
            AppColors.danger,
          ),
        };
        final subtitleText = b.bookingId != null && b.bookingId!.isNotEmpty
            ? '#${b.bookingId} · ${b.beauticianName}'
            : '${b.beauticianName} (${b.beauticianRole})';
        final isActive =
            b.status == BookingStatus.confirmed ||
            b.status == BookingStatus.pending;
        final otpBadge = isActive && b.otp != null && b.otp!.isNotEmpty
            ? b.otp
            : null;

        return BookingCardShell(
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.appointmentDetail,
            arguments: b,
          ),
          image: b.image,
          title: b.serviceName,
          subtitle: subtitleText,
          subtitleLeading: const Icon(
            Icons.account_circle,
            size: 14,
            color: AppColors.textMuted,
          ),
          statusLabel: statusLabel,
          statusBackground: statusBg,
          statusForeground: statusFg,
          footnote: b.dateTime.fullDateTime,
          otpBadge: otpBadge,
          price: b.price,
          secondaryLabel: switch (b.status) {
            BookingStatus.cancelled => null,
            BookingStatus.completed => b.rating > 0 ? null : 'Rate Now',
            _ => 'Cancel',
          },
          secondaryVariant: switch (b.status) {
            BookingStatus.cancelled || BookingStatus.completed =>
              CustomButtonVariant.outline,
            _ => CustomButtonVariant.dangerOutline,
          },
          secondaryIcon: switch (b.status) {
            BookingStatus.cancelled => null,
            BookingStatus.completed =>
              b.rating > 0 ? null : Icons.star_outline_rounded,
            _ => Icons.close_rounded,
          },
          onSecondary: switch (b.status) {
            BookingStatus.cancelled => null,
            BookingStatus.completed =>
              b.rating > 0 ? null : () => _rateService(context, b),
            _ => () => _confirmCancel(context, b),
          },
          primaryLabel:
              (b.status == BookingStatus.cancelled ||
                  b.status == BookingStatus.completed)
              ? 'Book Again'
              : 'Reschedule',
          primaryVariant:
              (b.status == BookingStatus.cancelled ||
                  b.status == BookingStatus.completed)
              ? CustomButtonVariant.outline
              : CustomButtonVariant.soft,
          primaryIcon:
              (b.status == BookingStatus.cancelled ||
                  b.status == BookingStatus.completed)
              ? Icons.replay_rounded
              : Icons.calendar_month_outlined,
          onPrimary:
              (b.status == BookingStatus.cancelled ||
                  b.status == BookingStatus.completed)
              ? () => _rebook(context, b)
              : () async {
                  final bookingId =
                      (b.bookingId != null && b.bookingId!.isNotEmpty)
                      ? b.bookingId!
                      : b.id;
                  final updated = await Navigator.pushNamed(
                    context,
                    AppRoutes.reschedule,
                    arguments: RescheduleArgs(
                      draft: BookingDraft(
                        bookingId: bookingId,
                        serviceName: b.serviceName,
                        image: b.image,
                        durationMinutes: b.durationMinutes,
                        price: b.price,
                        beauticianName: b.beauticianName,
                        beauticianRole: b.beauticianRole,
                        beauticianRating: 4.9,
                        address: b.address ?? '',
                      ),
                    ),
                  );
                  if (updated == true && context.mounted) {
                    context.read<BookingsCubit>().load();
                  }
                },
        );
      },
    );
  }

  Future<void> _rateService(BuildContext context, ServiceBooking b) async {
    final cubit = context.read<BookingsCubit>();
    final result = await showRatingSheet(
      context,
      title: b.serviceName,
      heading: 'Rate your service',
    );
    if (result == null || !context.mounted) return;
    final ref = (b.bookingId != null && b.bookingId!.isNotEmpty)
        ? b.bookingId!
        : b.id;
    try {
      await BookingsRepositoryImpl().submitReview(
        ref,
        rating: result.rating,
        reviewText: result.text,
        type: 'appointment',
      );
      if (context.mounted) context.showMessage('Thanks for your rating!');
      await cubit.load();
    } on ApiException catch (e) {
      if (context.mounted) context.showMessage(e.message);
    } catch (_) {
      if (context.mounted) context.showMessage('Could not submit your rating.');
    }
  }

  void _rebook(BuildContext context, ServiceBooking b) {
    Navigator.pushNamed(
      context,
      AppRoutes.reschedule,
      arguments: RescheduleArgs(
        title: 'Select Date & Time',
        draft: b.toRebookDraft(),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, ServiceBooking b) async {
    final cubit = context.read<BookingsCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: Text('Cancel ${b.serviceName} on ${b.dateTime.fullDateTime}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await cubit.cancel(b);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Booking cancelled')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
        await cubit.load();
      }
    }
  }
}

class _ProductsList extends StatelessWidget {
  final List<ProductOrder> orders;

  const _ProductsList({required this.orders});

  Future<void> _rate(BuildContext context, ProductOrder o) async {
    final cubit = context.read<BookingsCubit>();
    final result = await showRatingSheet(context, title: o.productName);
    if (result == null || !context.mounted) return;
    try {
      await BookingsRepositoryImpl().submitReview(
        o.code,
        rating: result.rating,
        reviewText: result.text,
        type: 'product',
      );
      if (context.mounted) context.showMessage('Thanks for your rating!');
      cubit.load();
    } on ApiException catch (e) {
      if (context.mounted) context.showMessage(e.message);
    } catch (_) {
      if (context.mounted) context.showMessage('Could not submit your rating.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Center(
        child: Text('No product orders yet', style: AppTextStyles.caption),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final o = orders[i];
        final (label, bg, fg) = switch (o.status) {
          ProductOrderStatus.delivered => (
            'Delivered',
            AppColors.successTint,
            AppColors.success,
          ),
          ProductOrderStatus.shipped => (
            'Shipped',
            AppColors.warningTint,
            AppColors.warning,
          ),
          ProductOrderStatus.processing => (
            'Processing',
            AppColors.surfaceMuted,
            AppColors.textMuted,
          ),
        };
        void track() => Navigator.pushNamed(
          context,
          AppRoutes.trackOrder,
          arguments: TrackOrderArgs(
            orderCode: o.code,
            productName: o.productName,
          ),
        );
        return BookingCardShell(
          image: o.image,
          title: o.productName,
          subtitle: 'Order: #${o.code}',
          statusLabel: label,
          statusBackground: bg,
          statusForeground: fg,
          footnote: 'Qty ${o.quantity} · ${o.placedAt.dayMonthYear}',
          price: o.price,
          secondaryLabel: 'Track Order',
          onSecondary: track,
          primaryLabel: o.status == ProductOrderStatus.delivered && o.rating == 0
              ? 'Rate Now'
              : 'Details',
          onPrimary: o.status == ProductOrderStatus.delivered && o.rating == 0
              ? () => _rate(context, o)
              : track,
        );
      },
    );
  }
}
