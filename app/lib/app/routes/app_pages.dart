import 'package:get/get.dart';

import '../../modules/appointments/appointment_form_view.dart';
import '../../modules/authentication/change_password_view.dart';
import '../../modules/authentication/forgot_password_view.dart';
import '../../modules/authentication/login_view.dart';
import '../../modules/authentication/signup_view.dart';
import '../../modules/authentication/verify_email_controller.dart';
import '../../modules/authentication/verify_email_view.dart';
import '../../modules/health_records/record_details_view.dart';
import '../../modules/health_records/record_form_view.dart';
import '../../modules/health_records/records_view.dart';
import '../../modules/medicines/medicine_details_view.dart';
import '../../modules/medicines/medicine_form_view.dart';
import '../../modules/notifications/notifications_view.dart';
import '../../modules/profile/edit_profile_view.dart';
import '../../modules/profile/profile_view.dart';
import '../../modules/reminders/reminders_view.dart';
import '../../modules/search/search_view.dart';
import '../../modules/settings/appearance_view.dart';
import '../../modules/settings/help_views.dart';
import '../../modules/settings/notification_prefs_view.dart';
import '../../modules/settings/privacy_view.dart';
import '../../modules/settings/settings_view.dart';
import '../../modules/shell/home_shell.dart';
import '../../modules/splash/splash_view.dart';
import 'app_routes.dart';
import 'auth_middleware.dart';

/// Route table. Public pages have no guard; private pages use [AuthGuard].
abstract final class AppPages {
  static GetPage<dynamic> _private(String name, GetPageBuilder page) =>
      GetPage(name: name, page: page, middlewares: [AuthGuard()]);

  static GetPage<dynamic> _guest(String name, GetPageBuilder page) =>
      GetPage(name: name, page: page, middlewares: [GuestGuard()]);

  static final pages = <GetPage<dynamic>>[
    GetPage(name: Routes.splash, page: SplashView.new),
    _guest(Routes.login, LoginView.new),
    _guest(Routes.signup, SignupView.new),
    GetPage(name: Routes.forgotPassword, page: ForgotPasswordView.new),
    GetPage(
      name: Routes.verifyEmail,
      page: VerifyEmailView.new,
      binding: BindingsBuilder(() {
        Get.put(VerifyEmailController());
      }),
      middlewares: [AuthGuard(requireVerified: false)],
    ),
    // Privacy & Terms is readable before sign-up.
    GetPage(name: Routes.privacy, page: PrivacyView.new),
    _private(Routes.home, HomeShell.new),
    _private(Routes.search, SearchView.new),
    _private(Routes.notifications, NotificationsView.new),
    _private(Routes.medicineForm, MedicineFormView.new),
    _private(Routes.medicineDetails, MedicineDetailsView.new),
    _private(Routes.reminders, RemindersView.new),
    _private(Routes.appointmentForm, AppointmentFormView.new),
    _private(Routes.records, RecordsView.new),
    _private(Routes.recordForm, RecordFormView.new),
    _private(Routes.recordDetails, RecordDetailsView.new),
    _private(Routes.profile, ProfileView.new),
    _private(Routes.editProfile, EditProfileView.new),
    _private(Routes.settings, SettingsView.new),
    _private(Routes.changePassword, ChangePasswordView.new),
    _private(Routes.notificationPrefs, NotificationPrefsView.new),
    _private(Routes.appearance, AppearanceView.new),
    _private(Routes.faqs, FaqsView.new),
    _private(Routes.contactSupport, ContactSupportView.new),
  ];
}
