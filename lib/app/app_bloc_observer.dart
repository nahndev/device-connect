import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/logging/logger.dart';

class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  static const _logger = Logger('bloc');

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    _logger.error('${bloc.runtimeType} failed', error, stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}
