/// Route names. Using constants avoids typos in Get.toNamed('...').
abstract final class Routes {
  static const splash = '/';
  static const login = '/login';
  static const signup = '/signup';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const search = '/search';
  static const notifications = '/notifications';
  static const medicineForm = '/medicines/form';
  static const medicineDetails = '/medicines/details';
  static const reminders = '/reminders';
  static const appointmentForm = '/appointments/form';
  static const records = '/records';
  static const recordForm = '/records/form';
  static const recordDetails = '/records/details';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const settings = '/settings';
  static const changePassword = '/settings/change-password';
  static const privacy = '/settings/privacy';
  static const notificationPrefs = '/settings/notifications';
  static const appearance = '/settings/appearance';
  static const faqs = '/help/faqs';
  static const contactSupport = '/help/contact';
}
