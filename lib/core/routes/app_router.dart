import 'package:flutter/material.dart';

import '../../features/auth/presentation/pages/email_login_page.dart';
import '../../features/auth/presentation/pages/location_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/otp_page.dart';
import '../../features/auth/presentation/pages/signup_page.dart';
import '../../features/bookings/domain/entities/service_booking.dart';
import '../../features/bookings/presentation/pages/appointment_detail_page.dart';
import '../../features/bookings/presentation/pages/reschedule_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/checkout/domain/entities/booking_confirmation.dart';
import '../../features/checkout/domain/entities/booking_draft.dart';
import '../../features/checkout/domain/entities/booking_quote.dart';
import '../../features/checkout/domain/entities/order_confirmation.dart';
import '../../features/checkout/presentation/pages/booking_confirmed_page.dart';
import '../../features/checkout/presentation/pages/booking_summary_page.dart';
import '../../features/checkout/presentation/pages/order_placed_page.dart';
import '../../features/checkout/presentation/pages/payment_page.dart';
import '../../features/home/presentation/pages/main_shell_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/offers/presentation/pages/offers_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/onboarding/presentation/pages/splash_page.dart';
import '../../features/orders/presentation/pages/track_order_page.dart';
import '../../features/product_details/presentation/pages/product_details_page.dart';
import '../../features/products/domain/entities/product.dart';
import '../../features/profile/presentation/pages/addresses_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/referral/presentation/pages/referral_page.dart';
import '../../features/wallet/presentation/pages/wallet_page.dart';
import '../../shared/models/app_user.dart';
import '../../shared/pages/in_app_web_view_page.dart';
import '../../features/search/domain/entities/search_result.dart';
import '../../features/search/presentation/pages/search_page.dart';
import '../../features/services/domain/entities/service_item.dart';
import '../../features/services/presentation/pages/all_services_page.dart';
import '../../features/services/presentation/pages/service_detail_page.dart';
import '../../features/services/presentation/pages/services_page.dart';

class AppRoutes {
  AppRoutes._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const emailLogin = '/email-login';
  static const otp = '/otp';
  static const signup = '/signup';
  static const location = '/location';
  static const shell = '/shell';
  static const editProfile = '/edit-profile';
  static const search = '/search';
  static const allServices = '/all-services';
  static const services = '/services';
  static const serviceDetail = '/service-detail';
  static const cart = '/cart';
  static const productDetails = '/product-details';
  static const reschedule = '/reschedule';
  static const bookingSummary = '/booking-summary';
  static const payment = '/payment';
  static const bookingConfirmed = '/booking-confirmed';
  static const orderPlaced = '/order-placed';
  static const trackOrder = '/track-order';
  static const addresses = '/addresses';
  static const appointmentDetail = '/appointment-detail';
  static const offers = '/offers';
  static const referral = '/referral';
  static const wallet = '/wallet';
  static const notifications = '/notifications';
  static const webView = '/web-view';
}

class SearchArgs {
  final String query;
  final SearchFilter? filter;

  const SearchArgs({this.query = '', this.filter});
}

class RescheduleArgs {
  final BookingDraft draft;
  final String title;

  const RescheduleArgs({required this.draft, this.title = 'Reschedule'});
}

class ServicesArgs {
  final String categoryId;
  final String title;

  const ServicesArgs({required this.categoryId, required this.title});
}

class TrackOrderArgs {
  final String orderCode;
  final String productName;

  const TrackOrderArgs({required this.orderCode, required this.productName});
}

class InAppWebViewArgs {
  final String title;
  final String url;

  const InAppWebViewArgs({required this.title, required this.url});
}

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    final Widget page = switch (settings.name) {
      AppRoutes.onboarding => const OnboardingPage(),
      AppRoutes.login => const LoginPage(),
      AppRoutes.emailLogin => const EmailLoginPage(),
      AppRoutes.otp => const OtpPage(),
      AppRoutes.signup => SignupPage(
        args: args is SignupArgs ? args : const SignupArgs(),
      ),
      AppRoutes.location => const LocationPage(),
      AppRoutes.shell => MainShellPage(initialIndex: args is int ? args : 0),
      AppRoutes.services => ServicesPage(
        categoryId: (args as ServicesArgs).categoryId,
        title: args.title,
      ),
      AppRoutes.search => SearchPage(
        args: args is SearchArgs ? args : const SearchArgs(),
      ),
      AppRoutes.allServices => const AllServicesPage(),
      AppRoutes.editProfile => EditProfilePage(user: args as AppUser),
      AppRoutes.cart => CartPage(initialTab: args is int ? args : null),
      AppRoutes.productDetails => ProductDetailsPage(product: args as Product),
      AppRoutes.reschedule => ReschedulePage(
        draft: (args as RescheduleArgs).draft,
        title: args.title,
      ),
      AppRoutes.serviceDetail => ServiceDetailPage(
        service: args as ServiceItem,
      ),
      AppRoutes.bookingSummary => BookingSummaryPage(
        draft: args as BookingDraft,
      ),
      AppRoutes.payment => PaymentPage(quote: args as BookingQuote),
      AppRoutes.bookingConfirmed => BookingConfirmedPage(
        confirmation: args as BookingConfirmation,
      ),
      AppRoutes.orderPlaced => OrderPlacedPage(
        confirmation: args as OrderConfirmation,
      ),
      AppRoutes.trackOrder => TrackOrderPage(args: args as TrackOrderArgs),
      AppRoutes.addresses => const AddressesPage(),
      AppRoutes.offers => const OffersPage(),
      AppRoutes.referral => const ReferralPage(),
      AppRoutes.wallet => const WalletPage(),
      AppRoutes.notifications => const NotificationsPage(),
      AppRoutes.webView => InAppWebViewPage(
        title: (args as InAppWebViewArgs).title,
        url: args.url,
      ),
      AppRoutes.appointmentDetail => AppointmentDetailPage(
        bookingId: args is ServiceBooking
            ? (args.bookingId ?? args.id)
            : (args?.toString() ?? ''),
        initialBooking: args is ServiceBooking ? args : null,
      ),
      _ => const SplashPage(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
