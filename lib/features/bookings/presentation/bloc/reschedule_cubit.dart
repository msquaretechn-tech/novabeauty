import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/beautician.dart';
import '../../domain/entities/time_slot.dart';
import '../../domain/usecases/bookings_usecases.dart';

class RescheduleState {
  final DateTime weekStart;
  final DateTime selectedDate;
  final List<TimeSlot> slots;
  final int slotIndex;
  final String? errorMessage;
  final List<Beautician> beauticians;
  final int beauticianIndex;
  final bool loadingBeauticians;

  const RescheduleState({
    required this.weekStart,
    required this.selectedDate,
    this.slots = const [],
    this.slotIndex = 0,
    this.errorMessage,
    this.beauticians = const [],
    this.beauticianIndex = 0,
    this.loadingBeauticians = false,
  });

  Beautician? get selectedBeautician {
    if (beauticians.isEmpty) return null;
    return beauticians[beauticianIndex.clamp(0, beauticians.length - 1)];
  }

  List<DateTime> get weekDays => [
    for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i)),
  ];

  bool get canShiftBack {
    final now = DateTime.now();
    final currentWeekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    return weekStart.isAfter(currentWeekStart);
  }

  /// Null until slots load or if selected slot is not available.
  DateTime? get selectedDateTime {
    if (slots.isEmpty) return null;
    final slot = slots[slotIndex.clamp(0, slots.length - 1)];
    if (!slot.isAvailable) return null;
    return DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      slot.hour,
      slot.minute,
    );
  }

  RescheduleState copyWith({
    DateTime? weekStart,
    DateTime? selectedDate,
    List<TimeSlot>? slots,
    int? slotIndex,
    String? errorMessage,
    bool clearError = false,
    List<Beautician>? beauticians,
    int? beauticianIndex,
    bool? loadingBeauticians,
  }) => RescheduleState(
    weekStart: weekStart ?? this.weekStart,
    selectedDate: selectedDate ?? this.selectedDate,
    slots: slots ?? this.slots,
    slotIndex: slotIndex ?? this.slotIndex,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    beauticians: beauticians ?? this.beauticians,
    beauticianIndex: beauticianIndex ?? this.beauticianIndex,
    loadingBeauticians: loadingBeauticians ?? this.loadingBeauticians,
  );
}

class RescheduleCubit extends Cubit<RescheduleState> {
  final GetTimeSlots _getSlots;
  final Future<List<Beautician>> Function({String? city})? _loadBeauticians;
  final String? city;
  final DateTime Function() _nowProvider;

  RescheduleCubit(
    this._getSlots,
    DateTime initial, {
    this.city,
    DateTime Function()? nowProvider,
    Future<List<Beautician>> Function({String? city})? loadBeauticians,
  }) : _loadBeauticians = loadBeauticians,
       _nowProvider = nowProvider ?? DateTime.now,
       super(
         RescheduleState(
           weekStart: _mondayOf(
             _clampToToday(initial, nowProvider ?? DateTime.now),
           ),
           selectedDate: _clampToToday(initial, nowProvider ?? DateTime.now),
         ),
       );

  static bool isPastDate(DateTime d, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    return DateTime(d.year, d.month, d.day).isBefore(today);
  }

  static DateTime _clampToToday(DateTime d, DateTime Function() nowProvider) {
    final now = nowProvider();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    return target.isBefore(today) ? today : target;
  }

  static DateTime _mondayOf(DateTime d) =>
      DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

  static int _firstAvailable(List<TimeSlot> slots) {
    if (slots.isEmpty) return 0;
    final idx = slots.indexWhere((s) => s.isAvailable);
    return idx != -1 ? idx : 0;
  }

  List<TimeSlot> _filterFutureSlots(DateTime date, List<TimeSlot> raw) {
    final now = _nowProvider();
    return raw.where((slot) {
      final slotTime = DateTime(
        date.year,
        date.month,
        date.day,
        slot.hour,
        slot.minute,
      );
      return slotTime.isAfter(now);
    }).toList();
  }

  Future<void> _loadSlotsForDate(DateTime date) async {
    try {
      final raw = await _getSlots(date, city: city);
      final slots = _filterFutureSlots(date, raw);
      emit(
        state.copyWith(
          slots: slots,
          slotIndex: _firstAvailable(slots),
          clearError: true,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          slots: const [],
          slotIndex: 0,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          slots: const [],
          slotIndex: 0,
          errorMessage: 'Could not load time slots. Please try again.',
        ),
      );
    }
  }

  Future<void> _fetchBeauticians() async {
    final loader = _loadBeauticians;
    if (loader == null) return;
    emit(state.copyWith(loadingBeauticians: true));
    try {
      final list = await loader(city: city);
      emit(
        state.copyWith(
          beauticians: list,
          beauticianIndex: 0,
          loadingBeauticians: false,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          beauticians: const [],
          beauticianIndex: 0,
          loadingBeauticians: false,
        ),
      );
    }
  }

  Future<void> load() async {
    await Future.wait([
      _loadSlotsForDate(state.selectedDate),
      _fetchBeauticians(),
    ]);
  }

  void selectBeautician(int index) =>
      emit(state.copyWith(beauticianIndex: index));

  Future<void> selectDate(DateTime date) async {
    if (isPastDate(date, now: _nowProvider())) return;
    emit(state.copyWith(selectedDate: date, clearError: true));
    await _loadSlotsForDate(date);
  }

  void selectSlot(int index) => emit(state.copyWith(slotIndex: index));

  void shiftWeek(int weeks) {
    if (weeks < 0 && !state.canShiftBack) return;
    emit(
      state.copyWith(weekStart: state.weekStart.add(Duration(days: 7 * weeks))),
    );
  }
}
