/// Endpoint paths for the backend.
class ApiEndpoints {
  ApiEndpoints._();

  static const baseUrl = 'http://200.141.4.67';
  static const serviceImageBaseUrl =
      'https://novabeauty.org.in/Beautician/Source/admin/uploads/services/';
  static const productImageBaseUrl =
      'https://novabeauty.org.in/Beautician/Source/admin/uploads/product/';

  /// Resolves a bare service image filename into its full CDN URL while
  /// preserving already-qualified URLs, data URIs, and local asset paths.
  static String? resolveServiceImage(dynamic raw) =>
      _resolveImage(raw, serviceImageBaseUrl);

  /// Resolves a bare product or product-category image filename into its full
  /// CDN URL while preserving full URLs, data URIs, and local asset paths.
  static String? resolveProductImage(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    // Ignore the backend's unbundled placeholder path so callers fall back
    // cleanly to a real product image or the branded placeholder widget.
    if (value == 'assets/images/prod1.jpg') return null;
    return _resolveImage(raw, productImageBaseUrl);
  }

  static String? _resolveImage(dynamic raw, String baseUrl) {
    final value = raw?.toString().trim() ?? '';
    if (value.isEmpty) return null;
    if (value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('data:image') ||
        value.startsWith('assets/')) {
      return value;
    }
    return '$baseUrl${value.startsWith('/') ? value.substring(1) : value}';
  }

  static const login = '/api/v1/auth/login';
  static const googleAuth = '/api/v1/auth/google';
  static const register = '/api/v1/auth/register';
  static const logout = '/api/v1/auth/logout';
  static const me = '/api/v1/auth/me';
  static const cities = '/api/v1/cities';
  static const addresses = '/api/v1/user/addresses';
  static String addressById(dynamic id) => '/api/v1/user/addresses/$id';
  static const banners = '/api/v1/banners';
  static const categories = '/api/v1/categories';
  static const services = '/api/v1/services';
  static String serviceById(dynamic id) => '/api/v1/services/$id';
  static const sendOtp = '/api/v1/auth/send-otp';
  static const verifyOtp = '/api/v1/auth/verify-otp';
  static const forgotPassword = '/api/v1/auth/forgot-password';
  static const resetPassword = '/api/v1/auth/reset-password';
  static const home = '/api/v1/home';
  static const products = '/api/v1/products';
  static const productCategories = '/api/v1/products/categories';
  static String productById(dynamic id) => '/api/v1/products/$id';
  static const cart = '/api/v1/cart';
  static String cartItemById(dynamic id) => '/api/v1/cart/$id';
  static const bookings = '/bookings';
  static const appointments = '/api/v1/appointments';
  static String appointmentDetails(dynamic id) => '/api/v1/appointments/$id';
  static String rescheduleAppointment(dynamic id) =>
      '/api/v1/appointments/$id/reschedule';
  static String cancelAppointment(dynamic id) =>
      '/api/v1/appointments/$id/cancel';
  static String appointmentServices(dynamic id) =>
      '/api/v1/appointments/$id/services';
  static String appointmentInvoice(dynamic id) =>
      '/api/v1/appointments/$id/invoice';
  static const reviews = '/api/v1/reviews';
  static const availableSlots = '/api/v1/bookings/available-slots';
  static const beauticians = '/api/v1/beauticians';
  static const coupons = '/api/v1/coupons';
  static const applyCoupon = '/api/v1/coupons/apply';
  static const orders = '/api/v1/orders';
  static String orderDetails(dynamic id) => '/api/v1/orders/$id';
  static String trackOrder(dynamic id) => '/api/v1/orders/$id/track';
  static String orderInvoice(dynamic id) => '/api/v1/orders/$id/invoice';
  static const offers = '/offers';
  static const profile = '/profile';
  static const userProfile = '/api/v1/user/profile';
  static const deleteAccount = '/api/v1/user/account';
  static const referral = '/api/v1/referrals';
  static const validateReferral = '/api/v1/referrals/validate';
  static const wallet = '/api/v1/wallet';
  static const walletTransactions = '/api/v1/wallet/transactions';
  static const fcmToken = '/api/v1/notifications/fcm-token';
  static const notifications = '/api/v1/notifications';
  static String markNotificationRead(dynamic id) =>
      '/api/v1/notifications/$id/read';
}
