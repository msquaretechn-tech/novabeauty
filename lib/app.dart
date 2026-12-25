import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/constants/app_constants.dart';
import 'core/notifications/notification_service.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/login_with_email.dart';
import 'features/auth/domain/usecases/logout.dart';
import 'features/auth/domain/usecases/register_customer.dart';
import 'features/auth/domain/usecases/send_otp.dart';
import 'features/auth/domain/usecases/verify_otp.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/cart/data/repositories/cart_repository_impl.dart';
import 'features/cart/domain/usecases/cart_usecases.dart';
import 'features/cart/presentation/bloc/cart_cubit.dart';
import 'features/notifications/data/repositories/notifications_repository.dart';
import 'features/notifications/presentation/bloc/notifications_cubit.dart';

class NovaBeautyApp extends StatefulWidget {
  const NovaBeautyApp({super.key});

  @override
  State<NovaBeautyApp> createState() => _NovaBeautyAppState();
}

class _NovaBeautyAppState extends State<NovaBeautyApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final NotificationsCubit _notificationsCubit;
  StreamSubscription<String?>? _notificationTapSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notificationsCubit = NotificationsCubit(NotificationsRepository())..load();
    _notificationTapSub = NotificationService.instance.onNotificationTap.listen(
      _navigateFromNotification,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final (hasTap, route) =
          NotificationService.instance.consumePendingInitialTap();
      if (hasTap) {
        _navigateFromNotification(route);
      }
    });
  }

  void _navigateFromNotification(String? payload) {
    final targetRoute = (payload != null && payload.startsWith('/'))
        ? payload
        : AppRoutes.notifications;
    _navigatorKey.currentState?.pushNamed(targetRoute);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Sync any notifications saved by the background isolate.
      _notificationsCubit.load();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationTapSub?.cancel();
    _notificationsCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            const auth = AuthRepositoryImpl();
            return AuthCubit(
              const SendOtp(auth),
              const VerifyOtp(auth),
              const LoginWithEmail(auth),
              const Logout(auth),
              const RegisterCustomer(auth),
            );
          },
        ),
        BlocProvider(
          create: (_) {
            final cart = CartRepositoryImpl();
            return CartCubit(
              GetCartItems(cart),
              AddToCart(cart),
              UpdateCartQuantity(cart),
              RemoveFromCart(cart),
              ClearCart(cart),
            )..load();
          },
        ),
        BlocProvider.value(
          value: _notificationsCubit,
        ),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
