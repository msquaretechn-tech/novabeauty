import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../checkout/domain/entities/booking_draft.dart';
import '../../data/repositories/bookings_repository_impl.dart';
import '../../domain/entities/beautician.dart';
import '../../domain/repositories/bookings_repository.dart';
import '../../domain/usecases/bookings_usecases.dart';
import '../bloc/reschedule_cubit.dart';

class ReschedulePage extends StatelessWidget {
  final BookingDraft draft;
  final String title;
  final BookingsRepository? repository;
  final DateTime Function()? nowProvider;

  const ReschedulePage({
    super.key,
    required this.draft,
    this.title = 'Reschedule',
    this.repository,
    this.nowProvider,
  });

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? BookingsRepositoryImpl();
    final beauticianLoader = repo is BookingsRepositoryImpl
        ? repo.getBeauticians
        : null;
    return BlocProvider(
      create: (_) => RescheduleCubit(
        GetTimeSlots(repo),
        draft.dateTime ?? (nowProvider?.call() ?? DateTime.now()),
        nowProvider: nowProvider,
        loadBeauticians: beauticianLoader,
      )..load(),
      child: _RescheduleView(draft: draft, title: title),
    );
  }
}

class _RescheduleView extends StatelessWidget {
  final BookingDraft draft;
  final String title;

  const _RescheduleView({required this.draft, required this.title});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RescheduleCubit, RescheduleState>(
      builder: (context, state) {
        final cubit = context.read<RescheduleCubit>();
        final days = state.weekDays;
        return Scaffold(
          appBar: AppTopBar(title: title),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Text(state.weekStart.monthYear, style: AppTextStyles.h3),
                  const Spacer(),
                  InkWell(
                    onTap: state.canShiftBack
                        ? () => cubit.shiftWeek(-1)
                        : null,
                    child: Icon(
                      Icons.chevron_left,
                      size: 20,
                      color: state.canShiftBack
                          ? AppColors.navy
                          : AppColors.textMuted.withValues(alpha: 0.4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => cubit.shiftWeek(1),
                    child: const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final day in days)
                    Expanded(
                      child: _DayChip(
                        day: day,
                        selected: DateUtils.isSameDay(day, state.selectedDate),
                        disabled: RescheduleCubit.isPastDate(day),
                        onTap: () => cubit.selectDate(day),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              const Text('Available Time Slots', style: AppTextStyles.h3),
              const SizedBox(height: 10),
              if (state.slots.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFF2B8B5),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: Color(0xFFC62828),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          state.errorMessage ??
                              'No upcoming slots available for this date. Please choose another date.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: const Color(0xFFC62828),
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < state.slots.length; i++)
                      Builder(
                        builder: (context) {
                          final slot = state.slots[i];
                          final isSelected =
                              i == state.slotIndex && slot.isAvailable;
                          final isAvailable = slot.isAvailable;
                          return GestureDetector(
                            onTap: isAvailable
                                ? () => cubit.selectSlot(i)
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: !isAvailable
                                    ? AppColors.surfaceMuted
                                    : isSelected
                                    ? AppColors.navy
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.navy
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                slot.label,
                                style: AppTextStyles.caption.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: !isAvailable
                                      ? AppColors.textMuted
                                      : isSelected
                                      ? Colors.white
                                      : AppColors.navy,
                                  decoration: !isAvailable
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              const SizedBox(height: 22),
              Text(
                state.beauticians.length > 1
                    ? 'Select Beautician'
                    : 'Selected Beautician',
                style: AppTextStyles.h3,
              ),
              const SizedBox(height: 10),
              if (state.loadingBeauticians)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                )
              else if (state.beauticians.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'No beauticians available in this city yet.',
                    style: AppTextStyles.caption,
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < state.beauticians.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: i == state.beauticians.length - 1 ? 0 : 10,
                        ),
                        child: _BeauticianCard(
                          beautician: state.beauticians[i],
                          selected: i == state.beauticianIndex,
                          onTap: () => cubit.selectBeautician(i),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: CustomButton(
                label: draft.bookingId != null && draft.bookingId!.isNotEmpty
                    ? 'Confirm Reschedule'
                    : 'Continue',
                onPressed: state.selectedDateTime == null
                    ? null
                    : () async {
                        if (draft.bookingId != null &&
                            draft.bookingId!.isNotEmpty) {
                          try {
                            await RescheduleBooking(
                              BookingsRepositoryImpl(),
                            ).call(draft.bookingId!, state.selectedDateTime!);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Appointment rescheduled'),
                              ),
                            );
                            Navigator.pop(context, true);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                          return;
                        }
                        final selectedB = state.selectedBeautician;
                        final nextDraft = selectedB != null
                            ? draft
                                  .copyWith(
                                    beauticianId: selectedB.id,
                                    beauticianName: selectedB.name,
                                    beauticianRole: selectedB.summaryRole,
                                    beauticianRating: selectedB.rating,
                                  )
                                  .withDateTime(state.selectedDateTime!)
                            : draft.withDateTime(state.selectedDateTime!);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.bookingSummary,
                          arguments: nextDraft,
                        );
                      },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime day;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  const _DayChip({
    required this.day,
    required this.selected,
    required this.onTap,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: disabled
              ? AppColors.surfaceMuted
              : selected
              ? AppColors.navy
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected && !disabled ? AppColors.navy : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Text(
              day.weekdayShort,
              style: AppTextStyles.caption.copyWith(
                fontSize: 10,
                color: disabled
                    ? AppColors.textMuted.withValues(alpha: 0.5)
                    : selected
                    ? Colors.white70
                    : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.day}',
              style: AppTextStyles.bodyStrong.copyWith(
                color: disabled
                    ? AppColors.textMuted.withValues(alpha: 0.5)
                    : selected
                    ? Colors.white
                    : AppColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BeauticianCard extends StatelessWidget {
  final Beautician beautician;
  final bool selected;
  final VoidCallback onTap;

  const _BeauticianCard({
    required this.beautician,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.navy : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                beautician.profilePic != null
                    ? AppImage(
                        beautician.profilePic,
                        width: 48,
                        height: 48,
                        borderRadius: BorderRadius.circular(24),
                        placeholderIcon: Icons.person,
                      )
                    : const CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.goldTint,
                        child: Icon(Icons.person, color: AppColors.gold),
                      ),
                if (beautician.isOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E7D32),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          beautician.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyStrong,
                        ),
                      ),
                      if (beautician.isOnline) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'ONLINE',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (beautician.rating > 0) ...[
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: AppColors.star,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          beautician.rating.toStringAsFixed(1),
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          beautician.summaryRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  if (beautician.experience > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.work_outline_rounded,
                          size: 12,
                          color: AppColors.navy,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${beautician.experience} ${beautician.experience == 1 ? 'year' : 'years'} experience',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (beautician.skills.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final skill in beautician.skills)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.goldTint,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              skill,
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? AppColors.navy : AppColors.border,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
