import '../../core/utils/formatters.dart';

extension RupeeX on num {
  String get rupees => formatRupees(this);
}
