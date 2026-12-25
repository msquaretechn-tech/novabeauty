import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/home_content.dart';
import '../../domain/usecases/get_home_content.dart';

class HomeCubit extends Cubit<HomeContent?> {
  final GetHomeContent _getHome;

  HomeCubit(this._getHome) : super(null);

  Future<void> load({String? city}) async => emit(await _getHome(city: city));
}
