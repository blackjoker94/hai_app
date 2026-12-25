import 'package:flutter/widgets.dart';

/// Lightweight bilingual (Arabic / English) string provider with zero codegen.
class AppStrings {
  final String localeCode;

  const AppStrings._(this.localeCode);

  factory AppStrings.forLocale(String code) =>
      AppStrings._(code == 'en' ? 'en' : 'ar');

  factory AppStrings.of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppStrings.forLocale(code);
  }

  bool get isEnglish => localeCode == 'en';

  // Navigation
  String get home => isEnglish ? 'Home' : 'الرئيسية';
  String get profile => isEnglish ? 'Profile' : 'البروفايل';
  String get report => isEnglish ? 'Report' : 'بلّغ';

  // Auth
  String get login => isEnglish ? 'Login' : 'تسجيل الدخول';
  String get signup => isEnglish ? 'Sign Up' : 'إنشاء حساب';
  String get forgotPassword =>
      isEnglish ? 'Forgot password?' : 'هل نسيت كلمه المرور';
  String get resetPasswordTitle =>
      isEnglish ? 'Reset Password' : 'إعادة تعيين كلمة المرور';
  String get resetPasswordHint => isEnglish
      ? 'Enter your email address to receive a reset link'
      : 'أدخل بريدك الإلكتروني لإرسال رابط إعادة التعيين';
  String get resetSent => isEnglish
      ? 'Password reset link sent to your email'
      : 'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني';
  String get send => isEnglish ? 'Send' : 'إرسال';
  String get cancel => isEnglish ? 'Cancel' : 'إلغاء';

  // Home & Leaderboard
  String get welcome => isEnglish ? 'Hello,' : 'مرحبا,';
  String get yourReports => isEnglish ? 'Your Reports:' : 'بلاغاتك:';
  String get cityNews => isEnglish ? 'City News:' : 'اخبار المدينه:';
  String get leaderboard => isEnglish ? 'Hero Leaderboard' : 'لوحة الأبطال';
  String get points => isEnglish ? 'pts' : 'نقطة';
  String get retry => isEnglish ? 'Retry' : 'إعادة المحاولة';

  // Post / Report Creation
  String get reportIssue => isEnglish ? 'Report an Issue' : 'بلّغ عن مشكلة';
  String get gallery => isEnglish ? 'Gallery' : 'المعرض';
  String get camera => isEnglish ? 'Camera' : 'الكاميرا';
  String get detectLocation =>
      isEnglish ? 'Detect Current Location' : 'تحديد موقعي الحالي';
  String get submit => isEnglish ? 'Submit Report' : 'إرسال البلاغ';
  String get descriptionHint => isEnglish
      ? 'Optional details (e.g., open manhole, large pile...)'
      : 'تفاصيل إضافية (اختياري، مثل: بلاعة مفتوحة، خطر...)';
  String get confirmCategory => isEnglish
      ? 'Confirm or adjust category:'
      : 'تأكيد أو تعديل نوع المشكلة:';
  String get duplicateFound => isEnglish
      ? 'Similar open issue reported nearby'
      : 'توجد مشكلة مماثلة مفتوحة بالقرب منك';
  String get upvoteExisting =>
      isEnglish ? 'Confirm Issue (+10 pts)' : 'تأكيد المشكلة (+10 نقاط)';
  String get submitAnyway =>
      isEnglish ? 'Submit as New Report' : 'إرسال كبلاغ جديد';
  String get savedOffline => isEnglish
      ? 'No connection — saved offline and will auto-sync when online.'
      : 'لا يوجد إنترنت — تم حفظ البلاغ محليًا وسيتم رفعه تلقائيًا عند عودة الاتصال.';
  String get severity => isEnglish ? 'Severity' : 'الخطورة';
  String get department => isEnglish ? 'Department' : 'الجهة المختصة';

  // Reports & Details
  String get myReports => isEnglish ? 'Your Reports' : 'بلاغاتك';
  String get all => isEnglish ? 'All' : 'الكل';
  String get ongoing => isEnglish ? 'Ongoing' : 'الحالي';
  String get completed => isEnglish ? 'Completed' : 'مكتمل';
  String get reportDetails => isEnglish ? 'Report Details' : 'تفاصيل البلاغ';
  String get timeline => isEnglish ? 'Repair Timeline' : 'مراحل متابعة البلاغ';
  String get beforeRepair => isEnglish ? 'Before Repair' : 'قبل الإصلاح';
  String get afterRepair => isEnglish ? 'After Repair' : 'بعد الإصلاح';
  String get pendingRepair => isEnglish
      ? 'After-repair photo will appear once resolved.'
      : 'ستظهر صورة ما بعد الإصلاح فور انتهاء الفريق المختص.';

  // Profile
  String get appearance => isEnglish ? 'Appearance:' : 'الشكل:';
  String get darkMode => isEnglish ? 'Dark Mode' : 'الوضع الداكن';
  String get account => isEnglish ? 'Account:' : 'الحساب:';
  String get language => isEnglish ? 'Language' : 'اللغه المستخدمه';
  String get myCoupons => isEnglish ? 'My Coupons' : 'كوبوناتي';
  String get helpSupport =>
      isEnglish ? 'Help & Support:' : 'المساعده والدعم:';
  String get faq => isEnglish ? 'FAQ' : 'الاساله المتكرره';
  String get contactSupport =>
      isEnglish ? 'Contact HAI Support' : 'تواصل مع دعم حي';
  String get logout => isEnglish ? 'Logout' : 'تسجيل الخروج';
  String get editProfile => isEnglish ? 'Edit Profile' : 'تعديل البيانات';
  String get save => isEnglish ? 'Save' : 'حفظ';
  String get addProfilePhoto =>
      isEnglish ? 'Add Profile Photo' : 'إضافة صورة شخصية';
  String get changeProfilePhoto =>
      isEnglish ? 'Change Profile Photo' : 'تغيير الصورة الشخصية';
  String get chooseFromGallery =>
      isEnglish ? 'Choose from Gallery' : 'اختر من المعرض';
  String get takePhoto => isEnglish ? 'Take Photo' : 'التقط صورة';
  String get removePhoto => isEnglish ? 'Remove Photo' : 'حذف الصورة';
  String get photoUpdated =>
      isEnglish ? 'Profile photo updated' : 'تم تحديث الصورة الشخصية بنجاح';
  String get photoRemoved =>
      isEnglish ? 'Profile photo removed' : 'تم حذف الصورة الشخصية';

  // Coupons
  String get couponsTitle => isEnglish ? 'Rewards & Coupons' : 'الكوبونات';
  String get availableRewards =>
      isEnglish ? 'Available Rewards' : 'مكافآت متاحة للاستبدال';
  String get myRedeemedCoupons =>
      isEnglish ? 'My Redeemed Coupons' : 'كوبوناتي المستبدلة';
  String get redeem => isEnglish ? 'Redeem' : 'استبدال';
  String get redeemSuccess =>
      isEnglish ? 'Coupon redeemed!' : 'تم استبدال الكوبون بنجاح!';
  String get insufficientPoints => isEnglish
      ? 'Not enough points for this reward'
      : 'نقاطك الحالية غير كافية لهذا الكوبون';

  // Notifications
  String get notificationsTitle =>
      isEnglish ? 'Notifications' : 'نود اخبارك بأن';
  String get markAllRead => isEnglish ? 'Mark all read' : 'اقرأ الكل';
  String get noNotifications =>
      isEnglish ? 'No notifications yet' : 'لا توجد إشعارات حتى الآن';

  // Issue Map
  String get issueMap => isEnglish ? 'Issue Map' : 'خريطة الحي';
  String get noActiveIssuesOnMap => isEnglish
      ? 'No active issues match your filters'
      : 'لا توجد مشكلات نشطة مطابقة للفلتر';
  String get centerOnMe => isEnglish ? 'My Location' : 'موقعي';
  String get alreadyConfirmed =>
      isEnglish ? 'Already confirmed' : 'تم التأكيد مسبقًا';

  // Severities & Search
  String get allSeverities => isEnglish ? 'All' : 'الكل';
  String get critical => isEnglish ? 'Critical' : 'عاجلة';
  String get medium => isEnglish ? 'Medium' : 'متوسطة';
  String get low => isEnglish ? 'Low' : 'منخفضة';
  String get searchReportsHint => isEnglish
      ? 'Search by title, district, or ticket...'
      : 'ابحث بالعنوان أو الحي أو رقم الشكوى...';

  // Password & Verification
  String get changePassword =>
      isEnglish ? 'Change Password' : 'تغيير كلمة المرور';
  String get oldPassword =>
      isEnglish ? 'Current Password' : 'كلمة المرور الحالية';
  String get newPassword =>
      isEnglish ? 'New Password' : 'كلمة المرور الجديدة';
  String get confirmPassword =>
      isEnglish ? 'Confirm New Password' : 'تأكيد كلمة المرور الجديدة';
  String get passwordChanged =>
      isEnglish ? 'Password updated successfully' : 'تم تغيير كلمة المرور بنجاح';
  String get verifyIdentity =>
      isEnglish ? 'Verify Identity' : 'توثيق الهوية';
  String get verifiedCitizen =>
      isEnglish ? 'Verified Citizen' : 'مواطن موثق';
  String get rememberMe => isEnglish ? 'Remember me' : 'تذكرني';

  // Clipboard
  String get copiedVoucher =>
      isEnglish ? 'Voucher code copied!' : 'تم نسخ كود الكوبون!';
  String get copiedTicket =>
      isEnglish ? 'Ticket ID copied!' : 'تم نسخ رقم البلاغ!';
}
