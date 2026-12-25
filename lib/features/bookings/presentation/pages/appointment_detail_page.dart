import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/invoice_sheet.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../checkout/domain/entities/booking_draft.dart';
import '../../../services/data/repositories/services_repository_impl.dart';
import '../../../services/domain/entities/service_item.dart';
import '../../../services/presentation/pages/all_services_page.dart';
import '../../data/repositories/bookings_repository_impl.dart';
import '../../domain/entities/service_booking.dart';
import '../../domain/repositories/bookings_repository.dart';

class AppointmentDetailPage extends StatefulWidget {
  final String bookingId;
  final ServiceBooking? initialBooking;
  final BookingsRepository? repository;

  const AppointmentDetailPage({
    super.key,
    required this.bookingId,
    this.initialBooking,
    this.repository,
  });

  @override
  State<AppointmentDetailPage> createState() => _AppointmentDetailPageState();
}

class _AppointmentDetailPageState extends State<AppointmentDetailPage> {
  late final BookingsRepository _repository;
  ServiceBooking? _booking;
  bool _loading = false;
  bool _updating = false;
  String? _error;
  // Services returned by the last add/remove call (details may omit them).
  List<BookedService> _patchedServices = const [];

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? BookingsRepositoryImpl();
    _booking = widget.initialBooking;
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    if (_booking == null) {
      setState(() => _loading = true);
    }
    try {
      final details = await _repository.getAppointmentDetails(widget.bookingId);
      if (mounted && details != null) {
        setState(() {
          _booking = details.services.isEmpty && _patchedServices.isNotEmpty
              ? details.withServices(_patchedServices)
              : details;
          _loading = false;
          _error = null;
        });
        return;
      }
    } catch (e) {
      if (mounted && _booking == null) {
        setState(() {
          _error = 'Failed to load appointment details';
          _loading = false;
        });
      }
    }
    if (mounted && _loading) {
      setState(() => _loading = false);
    }
  }

  Future<void> _changeServices(
    String action,
    int serviceId, {
    int quantity = 1,
    required String successMessage,
  }) async {
    setState(() => _updating = true);
    try {
      _patchedServices = await _repository.updateAppointmentServices(
        widget.bookingId,
        action: action,
        serviceId: serviceId,
        quantity: quantity,
      );
      await _fetchDetails();
      if (mounted) context.showMessage(successMessage);
    } on ApiException catch (e) {
      if (mounted) context.showMessage(e.message);
    } catch (_) {
      if (mounted) {
        context.showMessage('Could not update appointment services.');
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _confirmRemove(BookedService s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove service?', style: AppTextStyles.h2),
        content: Text(
          'Remove ${s.name} from this appointment? The total will be updated.',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Keep',
              style: AppTextStyles.button.copyWith(color: AppColors.navy),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Remove',
              style: AppTextStyles.button.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    var serviceId = s.serviceId;
    if (serviceId < 0) {
      // The API listed this service by name only; find its id in the catalog.
      try {
        final all = await ServicesRepositoryImpl.shared.getAllServices();
        final match = all.where(
          (e) => e.name.trim().toLowerCase() == s.name.trim().toLowerCase(),
        );
        if (match.isNotEmpty) serviceId = int.tryParse(match.first.id) ?? -1;
      } catch (_) {}
      if (serviceId < 0) {
        if (mounted) context.showMessage('Could not remove ${s.name} right now.');
        return;
      }
    }
    await _changeServices(
      'remove',
      serviceId,
      quantity: s.quantity,
      successMessage: '${s.name} removed',
    );
  }

  Future<void> _submitRating(int rating, String text) async {
    try {
      await _repository.submitReview(
        widget.bookingId,
        rating: rating,
        reviewText: text,
      );
      await _fetchDetails();
      if (mounted) context.showMessage('Thanks for your rating!');
    } on ApiException catch (e) {
      if (mounted) context.showMessage(e.message);
    } catch (_) {
      if (mounted) context.showMessage('Could not submit your rating.');
    }
  }

  Future<void> _pickServiceToAdd(ServiceBooking b) async {
    final existing = b.displayServices.map((s) => s.serviceId).toSet();
    final existingNames =
        b.displayServices.map((s) => s.name.trim().toLowerCase()).toSet();
    final picked = await Navigator.of(context).push<ServiceItem>(
      MaterialPageRoute(
        builder: (_) => AllServicesPage(
          pickMode: true,
          excludedIds: existing,
          excludedNames: existingNames,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final id = int.tryParse(picked.id);
    if (id == null) {
      context.showMessage('This service cannot be added right now.');
      return;
    }
    await _changeServices('add', id, successMessage: '${picked.name} added');
  }

  Widget _buildServicesCard(ServiceBooking b) {
    final services = b.displayServices;
    final editable =
        b.status == BookingStatus.pending ||
        b.status == BookingStatus.confirmed;
    final canRemove = editable && services.length > 1;
    return Container(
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
              Text(
                'Booked Services (${services.length})',
                style: AppTextStyles.h3.copyWith(fontSize: 14),
              ),
              const Spacer(),
              if (_updating)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final s in services)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  AppImage(
                    s.image,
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
                          s.name,
                          style: AppTextStyles.bodyStrong.copyWith(fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Qty ${s.quantity} · ${s.durationMinutes} mins',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (s.price > 0)
                              Text(
                                s.lineTotal.rupees,
                                style: AppTextStyles.price.copyWith(fontSize: 13),
                              ),
                            const Spacer(),
                            if (editable)
                              OutlinedButton.icon(
                                onPressed: _updating
                                    ? null
                                    : () => canRemove
                                        ? _confirmRemove(s)
                                        : context.showMessage(
                                            'A booking needs at least one service. Add another service first, or cancel the booking.',
                                          ),
                                icon: const Icon(Icons.delete_outline, size: 16),
                                label: const Text(
                                  'Remove',
                                  style: TextStyle(fontSize: 12),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  side: const BorderSide(
                                    color: AppColors.danger,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (editable) ...[
            const Divider(height: 16, color: AppColors.border),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _updating ? null : () => _pickServiceToAdd(b),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Service'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: const BorderSide(color: AppColors.gold),
                ),
              ),
            ),
            if (services.length <= 1)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Add another service before removing this one, or cancel the booking.',
                  style: AppTextStyles.caption,
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = _booking;
    return Scaffold(
      appBar: const AppTopBar(title: 'Appointment Details'),
      body: _loading
          ? const Center(child: AppLoader())
          : _error != null && b == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_error!, style: AppTextStyles.body),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 120,
                    child: CustomButton(
                      label: 'Retry',
                      size: CustomButtonSize.medium,
                      onPressed: _fetchDetails,
                    ),
                  ),
                ],
              ),
            )
          : b == null
          ? const Center(
              child: Text(
                'Appointment not found',
                style: AppTextStyles.caption,
              ),
            )
          : _buildDetailsView(context, b),
    );
  }

  Widget _buildDetailsView(BuildContext context, ServiceBooking b) {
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Status & Service Header Card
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppImage(
                    b.image,
                    width: 44,
                    height: 44,
                    borderRadius: BorderRadius.circular(8),
                    placeholderIcon: Icons.spa_outlined,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.serviceName, style: AppTextStyles.h3.copyWith(fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          b.bookingId != null && b.bookingId!.isNotEmpty
                              ? 'Booking ID: #${b.bookingId}'
                              : 'ID: #${b.id}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: statusLabel,
                    background: statusBg,
                    foreground: statusFg,
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.border),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.navy,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b.dateTime.fullDateTime,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    b.price.rupees,
                    style: AppTextStyles.price.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ],
          ),
        ),

        // OTP Banner Card (if OTP present)
        if (b.otp != null && b.otp!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.goldTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Service Verification OTP',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Share this OTP only when your beautician arrives',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.gold),
                  ),
                  child: Text(
                    b.otp!,
                    style: AppTextStyles.h2.copyWith(
                      color: AppColors.navy,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Booked services (add / remove)
        const SizedBox(height: 14),
        _buildServicesCard(b),

        // Beautician & Service Location Cards
        const SizedBox(height: 14),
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
              Text('Assigned Professional', style: AppTextStyles.h3.copyWith(fontSize: 14)),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  b.beauticianImage != null
                      ? AppImage(
                          b.beauticianImage,
                          width: 44,
                          height: 44,
                          borderRadius: BorderRadius.circular(22),
                          placeholderIcon: Icons.person,
                        )
                      : const CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.goldTint,
                          child: Icon(
                            Icons.person,
                            color: AppColors.gold,
                            size: 22,
                          ),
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
                                b.beauticianName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyStrong.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (b.beauticianRating > 0) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.star_rounded,
                                size: 13,
                                color: AppColors.star,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                b.beauticianRating.toStringAsFixed(1),
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          b.beauticianExperience > 0
                              ? '${b.beauticianRole} · ${b.beauticianExperience} ${b.beauticianExperience == 1 ? 'yr' : 'yrs'} exp'
                              : b.beauticianRole,
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                        if (b.beauticianSkills.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 5,
                            runSpacing: 5,
                            children: [
                              for (final skill in b.beauticianSkills)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldTint,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: AppColors.gold.withValues(
                                        alpha: 0.35,
                                      ),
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
                ],
              ),
              const Divider(height: 20, color: AppColors.border),
              Text('Service Location', style: AppTextStyles.h3.copyWith(fontSize: 14)),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.navy,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.address ?? 'Home Address',
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontSize: 11,
                          ),
                        ),
                        if (b.city != null && b.city!.isNotEmpty)
                          Text(
                            b.city!,
                            style: AppTextStyles.caption.copyWith(fontSize: 10),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (b.customerName != null || b.customerPhone != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${b.customerName ?? ''} (${b.customerPhone ?? ''})',
                      style: AppTextStyles.caption.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ],
              if (b.specialInstructions != null &&
                  b.specialInstructions!.isNotEmpty) ...[
                const Divider(height: 20, color: AppColors.border),
                Text(
                  'Special Instructions',
                  style: AppTextStyles.h3.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.note_alt_outlined,
                      size: 16,
                      color: AppColors.navy,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        b.specialInstructions!,
                        style: AppTextStyles.body.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        // Billing Details Card
        const SizedBox(height: 14),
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
                  Text(
                    'Payment Summary',
                    style: AppTextStyles.h3.copyWith(fontSize: 14),
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      final ref =
                          (b.bookingId != null && b.bookingId!.isNotEmpty)
                          ? b.bookingId!
                          : b.id;
                      showInvoiceSheet(
                        context,
                        referenceId: ref,
                        loadInvoice: () =>
                            _repository.getAppointmentInvoice(ref),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 14,
                            color: AppColors.navy,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'View Invoice',
                            style: AppTextStyles.bodyStrong.copyWith(
                              fontSize: 11.5,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...() {
                final subtotalVal = b.subtotal ?? b.price;
                final servicesSum = b.services.fold<double>(
                  0.0,
                  (sum, item) => sum + item.lineTotal,
                );
                final effectiveServicesPrice =
                    b.servicesPrice ?? (servicesSum > 0 ? servicesSum : null);
                final effectiveExtraCharges =
                    b.extraCharges ??
                    ((effectiveServicesPrice != null &&
                            subtotalVal > effectiveServicesPrice + 0.009)
                        ? subtotalVal - effectiveServicesPrice
                        : 0.0);
                final effectiveGst = b.gstAmount ?? 0.0;
                String fmt(double v) => '₹${v.toStringAsFixed(2)}';
                return <Widget>[
                  if (effectiveServicesPrice != null &&
                      effectiveServicesPrice > 0)
                    _billRow('Services Price', fmt(effectiveServicesPrice)),
                  if (effectiveExtraCharges > 0)
                    _billRow(
                      'Service Extra Charges',
                      fmt(effectiveExtraCharges),
                    ),
                  _billRow('Subtotal', fmt(subtotalVal)),
                  _billRow('GST', fmt(effectiveGst)),
                  const Divider(height: 16, color: AppColors.border),
                  Row(
                    children: [
                      Text(
                        'Total Amount',
                        style: AppTextStyles.bodyStrong.copyWith(fontSize: 12),
                      ),
                      const Spacer(),
                      Text(fmt(b.price), style: AppTextStyles.price),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _billRow(
                    'Payment Method',
                    b.paymentMethod ?? 'Cash on Delivery',
                  ),
                ];
              }(),
            ],
          ),
        ),

        if (b.status == BookingStatus.completed) ...[
          const SizedBox(height: 14),
          _RatingCard(
            key: ValueKey('rating-${b.id}-${b.rating}'),
            initialRating: b.rating,
            onSubmit: (rating, text) => _submitRating(rating, text),
          ),
        ],

        // Action Buttons
        const SizedBox(height: 20),
        if (b.status == BookingStatus.cancelled ||
            b.status == BookingStatus.completed)
          CustomButton(
            label: 'Book Again',
            variant: CustomButtonVariant.gold,
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.reschedule,
              arguments: RescheduleArgs(
                title: 'Select Date & Time',
                draft: b.toRebookDraft(),
              ),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  label: 'Reschedule',
                  variant: CustomButtonVariant.outline,
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.reschedule,
                    arguments: RescheduleArgs(
                      draft: BookingDraft(
                        serviceId: b.serviceId,
                        serviceName: b.serviceName,
                        image: b.image,
                        durationMinutes: b.durationMinutes,
                        price: b.price,
                        beauticianName: b.beauticianName,
                        beauticianRole: b.beauticianRole,
                        beauticianRating: 4.9,
                        address: b.address ?? 'Home Address',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _billRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Text(label, style: AppTextStyles.caption),
        const Spacer(),
        Text(value, style: AppTextStyles.bodyStrong.copyWith(fontSize: 11)),
      ],
    ),
  );
}


/// Star rating + optional review for a completed appointment.
class _RatingCard extends StatefulWidget {
  final int initialRating;
  final Future<void> Function(int rating, String text) onSubmit;

  const _RatingCard({
    super.key,
    required this.initialRating,
    required this.onSubmit,
  });

  @override
  State<_RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends State<_RatingCard> {
  late int _rating = widget.initialRating;
  final _text = TextEditingController();
  bool _submitting = false;

  bool get _rated => widget.initialRating > 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating < 1) {
      context.showMessage('Please select a star rating.');
      return;
    }
    setState(() => _submitting = true);
    await widget.onSubmit(_rating, _text.text);
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _rated ? 'Your Rating' : 'Rate this service',
            style: AppTextStyles.h3.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: _rated || _submitting
                      ? null
                      : () => setState(() => _rating = i),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      i <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                      size: 32,
                      color: AppColors.gold,
                    ),
                  ),
                ),
            ],
          ),
          if (!_rated) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _text,
              maxLines: 3,
              minLines: 2,
              enabled: !_submitting,
              decoration: const InputDecoration(
                hintText: 'Share your experience (optional)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: CustomButton(
                label: _submitting ? 'Submitting...' : 'Submit Rating',
                onPressed: _submitting ? null : _submit,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
