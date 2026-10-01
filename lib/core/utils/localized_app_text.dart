import 'package:flutter/widgets.dart';

class LocalizedAppText {
  const LocalizedAppText._();

  static bool isTurkishCode(String? languageCode) {
    return languageCode?.toLowerCase().startsWith('tr') ?? false;
  }

  static bool isTurkish(BuildContext context) {
    return isTurkishCode(Localizations.localeOf(context).languageCode);
  }

  static String usernameMaxLength(BuildContext context) {
    return isTurkish(context)
        ? 'Kullanici adi 20 karakterden kisa olmali'
        : 'Username must be less than 20 characters';
  }

  static String usernameAllowedCharacters(BuildContext context) {
    return isTurkish(context)
        ? 'Kullanici adi sadece harf, rakam ve alt cizgi icerebilir'
        : 'Username can only contain letters, numbers and underscores';
  }

  static String passwordMinLength(BuildContext context, int minLength) {
    return isTurkish(context)
        ? 'Sifre en az $minLength karakter olmali'
        : 'Password must be at least $minLength characters';
  }

  static String passwordNeedsUppercase(BuildContext context) {
    return isTurkish(context)
        ? 'Sifre en az bir buyuk harf icermeli'
        : 'Password must contain at least one uppercase letter';
  }

  static String passwordNeedsLowercase(BuildContext context) {
    return isTurkish(context)
        ? 'Sifre en az bir kucuk harf icermeli'
        : 'Password must contain at least one lowercase letter';
  }

  static String passwordNeedsNumber(BuildContext context) {
    return isTurkish(context)
        ? 'Sifre en az bir rakam icermeli'
        : 'Password must contain at least one number';
  }

  static String signInFailedFallback(BuildContext context) {
    return isTurkish(context)
        ? 'Giris basarisiz. Bilgilerini kontrol edip tekrar dene.'
        : 'Sign in failed. Please check your credentials and try again.';
  }

  static String accountCreatedNoVerification(BuildContext context) {
    return isTurkish(context)
        ? 'Hesabin olusturuldu ama dogrulama e-postasi su anda gonderilemedi. Daha sonra profil ekranindan tekrar deneyebilirsin.'
        : 'Your account was created, but the verification email could not be sent right now. You can resend it later from the profile screen.';
  }

  static String checkingEmailStatus(BuildContext context) {
    return isTurkish(context)
        ? 'E-posta durumu kontrol ediliyor...'
        : 'Checking email verification status...';
  }

  static String verificationEmailCouldNotBeSent(BuildContext context) {
    return isTurkish(context)
        ? 'Dogrulama e-postasi gonderilemedi.'
        : 'Verification email could not be sent.';
  }

  static String shiftSavedSuccessfully(BuildContext context) {
    return isTurkish(context)
        ? 'Vardiya basariyla kaydedildi.'
        : 'Shift saved successfully.';
  }

  static String errorSavingShift(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Vardiya kaydedilirken hata olustu: $error'
        : 'Error saving shift: $error';
  }

  static String expenseAddedSuccessfully(BuildContext context) {
    return isTurkish(context)
        ? 'Harcama basariyla eklendi.'
        : 'Expense added successfully.';
  }

  static String errorAddingExpense(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Harcama eklenirken hata olustu: $error'
        : 'Error adding expense: $error';
  }

  static String errorAddingShift(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Vardiya eklenirken hata olustu: $error'
        : 'Error adding shift: $error';
  }

  static String shiftUpdatedSuccessfully(BuildContext context) {
    return isTurkish(context)
        ? 'Vardiya basariyla guncellendi.'
        : 'Shift updated successfully.';
  }

  static String errorUpdatingShift(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Vardiya guncellenirken hata olustu: $error'
        : 'Error updating shift: $error';
  }

  static String shiftDeletedSuccessfully(BuildContext context) {
    return isTurkish(context)
        ? 'Vardiya basariyla silindi.'
        : 'Shift deleted successfully.';
  }

  static String errorDeletingShift(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Vardiya silinirken hata olustu: $error'
        : 'Error deleting shift: $error';
  }

  static String plannedShiftAdded(BuildContext context) {
    return isTurkish(context)
        ? 'Planli vardiya eklendi ve hatirlatici ayarlandi.'
        : 'Planned shift added and reminder scheduled.';
  }

  static String errorAddingPlannedShift(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Planli vardiya eklenirken hata olustu: $error'
        : 'Error adding planned shift: $error';
  }

  static String genericError(BuildContext context, Object error) {
    return isTurkish(context) ? 'Hata: $error' : 'Error: $error';
  }

  static String earningGoalSetSuccessfully(BuildContext context) {
    return isTurkish(context)
        ? 'Kazanc hedefi basariyla ayarlandi.'
        : 'Earning goal set successfully.';
  }

  static String errorSettingEarningGoal(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Kazanc hedefi ayarlanirken hata olustu: $error'
        : 'Error setting earning goal: $error';
  }

  static String earningGoalUpdatedSuccessfully(BuildContext context) {
    return isTurkish(context)
        ? 'Kazanc hedefi basariyla guncellendi.'
        : 'Earning goal updated successfully.';
  }

  static String errorUpdatingEarningGoal(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Kazanc hedefi guncellenirken hata olustu: $error'
        : 'Error updating earning goal: $error';
  }

  static String earningGoalDeletedSuccessfully(BuildContext context) {
    return isTurkish(context)
        ? 'Kazanc hedefi basariyla silindi.'
        : 'Earning goal deleted successfully.';
  }

  static String errorDeletingEarningGoal(BuildContext context, Object error) {
    return isTurkish(context)
        ? 'Kazanc hedefi silinirken hata olustu: $error'
        : 'Error deleting earning goal: $error';
  }

  static String expenseAddedShort(BuildContext context) {
    return isTurkish(context) ? 'Harcama eklendi!' : 'Expense added!';
  }

  static String expenseLimitSetShort(BuildContext context) {
    return isTurkish(context) ? 'Limit belirlendi!' : 'Limit set!';
  }

  static String updatedShort(BuildContext context) {
    return isTurkish(context) ? 'Guncellendi!' : 'Updated!';
  }

  static String deletedShort(BuildContext context) {
    return isTurkish(context) ? 'Silindi!' : 'Deleted!';
  }

  static String restorePurchases(BuildContext context) {
    return isTurkish(context)
        ? 'Satin Alimlari Geri Yukle'
        : 'Restore Purchases';
  }

  static String redeemOfferCode(BuildContext context) {
    return isTurkish(context)
        ? 'App Store Kodunu Kullan'
        : 'Redeem App Store Code';
  }

  static String redeemOfferCodeHint(BuildContext context) {
    return isTurkish(context)
        ? 'App Store Connect offer code veya promo kodunu buradan girebilirsin.'
        : 'Enter an App Store Connect offer code or promo code here.';
  }

  static String premiumActive(BuildContext context) {
    return isTurkish(context) ? 'Premium Aktif' : 'Premium Active';
  }

  static String buyPremium(BuildContext context, {String? localizedPrice}) {
    if (localizedPrice != null && localizedPrice.trim().isNotEmpty) {
      return isTurkish(context)
          ? 'Premium Satin Al - $localizedPrice'
          : 'Buy Premium - $localizedPrice';
    }
    return isTurkish(context) ? 'Premium Satin Al' : 'Buy Premium';
  }

  static String premiumOffer(BuildContext context, String localizedPrice) {
    return isTurkish(context)
        ? 'Premium Fiyati: $localizedPrice'
        : 'Premium Offer: $localizedPrice';
  }

  static String storePrice(BuildContext context, String localizedPrice) {
    return isTurkish(context)
        ? 'Magaza fiyati: $localizedPrice'
        : 'Store price: $localizedPrice';
  }

  static String storePricePending(BuildContext context) {
    return isTurkish(context)
        ? 'Fiyat odeme ekraninda gosterilecek.'
        : 'Store price appears in checkout.';
  }

  static String restorePurchasesHint(BuildContext context) {
    return isTurkish(context)
        ? 'Daha once satin aldiysan geri yukle.'
        : 'Already purchased? Restore your purchase.';
  }

  static String retry(BuildContext context) {
    return isTurkish(context) ? 'Tekrar Dene' : 'Try Again';
  }

  static String storeUnavailableShort(BuildContext context) {
    return isTurkish(context)
        ? 'Magaza baglantisi kurulamazsa tekrar dene.'
        : 'If store is unavailable, try again.';
  }

  static String hourlyRateHint(BuildContext context) {
    return isTurkish(context) ? '\$/saat' : '\$/hour';
  }

  static String forgotPassword(BuildContext context) {
    return isTurkish(context) ? 'Sifremi unuttum' : 'Forgot password?';
  }

  static String resetPassword(BuildContext context) {
    return isTurkish(context) ? 'Sifreyi sifirla' : 'Reset password';
  }

  static String resetPasswordSubtitle(BuildContext context) {
    return isTurkish(context)
        ? 'Sifre yenileme baglantisi almak icin e-posta adresini gir.'
        : 'Enter your email address to receive a password reset link.';
  }

  static String resetPasswordEmailSent(BuildContext context, String email) {
    return isTurkish(context)
        ? '$email adresine sifre yenileme baglantisi gonderildi.'
        : 'A password reset link was sent to $email.';
  }

  static String passwordResetFailed(BuildContext context) {
    return isTurkish(context)
        ? 'Sifre yenileme e-postasi gonderilemedi.'
        : 'The password reset email could not be sent.';
  }

  static String deleteAccount(BuildContext context) {
    return isTurkish(context) ? 'Hesabimi sil' : 'Delete account';
  }

  static String deleteAccountSubtitle(BuildContext context) {
    return isTurkish(context)
        ? 'Hesabini ve verilerini kalici olarak sil'
        : 'Permanently delete your account and data';
  }

  static String deleteAccountTitle(BuildContext context) {
    return isTurkish(context) ? 'Hesabi sil' : 'Delete account';
  }

  static String deleteAccountWarning(BuildContext context) {
    return isTurkish(context)
        ? 'Bu islem hesabini, profilini, vardiyalarini, giderlerini, hedeflerini ve diger verilerini kalici olarak silecek. Bu islem geri alinamaz.'
        : 'This will permanently delete your account, profile, shifts, expenses, goals, and other data. This action cannot be undone.';
  }

  static String currentPasswordLabel(BuildContext context) {
    return isTurkish(context) ? 'Mevcut sifre' : 'Current password';
  }

  static String enterCurrentPassword(BuildContext context) {
    return isTurkish(context)
        ? 'Devam etmek icin mevcut sifreni gir.'
        : 'Enter your current password to continue.';
  }

  static String confirmDeleteAccount(BuildContext context) {
    return isTurkish(context) ? 'Hesabi sil' : 'Delete account';
  }

  static String accountDeleted(BuildContext context) {
    return isTurkish(context)
        ? 'Hesabin kalici olarak silindi.'
        : 'Your account was permanently deleted.';
  }

  static String accountDeletionFailed(BuildContext context) {
    return isTurkish(context)
        ? 'Hesap silinemedi.'
        : 'The account could not be deleted.';
  }

  /// Title of the subscription, shown in the disclosure block.
  static String subscriptionTitle(BuildContext context) {
    return isTurkish(context) ? 'EarnTab Premium' : 'EarnTab Premium';
  }

  /// Subscription duration descriptor (e.g. monthly).
  static String subscriptionDuration(BuildContext context) {
    return isTurkish(context) ? '6 aylik abonelik' : '6-month subscription';
  }

  /// Auto-renewing subscription disclosure required by Apple
  /// (App Store Review Guideline 3.1.2(a)).
  static String subscriptionAutoRenewDisclosure(
    BuildContext context, {
    String? localizedPrice,
  }) {
    final price = (localizedPrice != null && localizedPrice.trim().isNotEmpty)
        ? localizedPrice
        : '';
    if (isTurkish(context)) {
      return price.isNotEmpty
          ? 'EarnTab Premium 6 ayda bir $price tutarinda otomatik yenilenen bir aboneliktir. '
                'Mevcut donem bitmeden 24 saat oncesine kadar iptal edilmezse otomatik olarak yenilenir. '
                'Aboneligini istediginde Apple ID ayarlarindan yonetebilir veya iptal edebilirsin. '
                'Aboneligin satin alindiginda Apple ID hesabindan ucret tahsil edilir.'
          : 'EarnTab Premium otomatik yenilenen 6 aylik bir aboneliktir. '
                'Mevcut donem bitmeden 24 saat oncesine kadar iptal edilmezse otomatik olarak yenilenir. '
                'Aboneligini istediginde Apple ID ayarlarindan yonetebilir veya iptal edebilirsin. '
                'Aboneligin satin alindiginda Apple ID hesabindan ucret tahsil edilir.';
    }
    return price.isNotEmpty
        ? 'EarnTab Premium is an auto-renewing subscription billed at $price every 6 months. '
              'It renews automatically unless canceled at least 24 hours before the end of the current period. '
              'You can manage or cancel your subscription at any time in your Apple ID settings. '
              'Your Apple ID account will be charged when the purchase is confirmed.'
        : 'EarnTab Premium is an auto-renewing 6-month subscription. '
              'It renews automatically unless canceled at least 24 hours before the end of the current period. '
              'You can manage or cancel your subscription at any time in your Apple ID settings. '
              'Your Apple ID account will be charged when the purchase is confirmed.';
  }

  static String termsOfUse(BuildContext context) {
    return isTurkish(context) ? 'Kullanim Kosullari' : 'Terms of Use';
  }

  static String privacyPolicy(BuildContext context) {
    return isTurkish(context) ? 'Gizlilik Politikasi' : 'Privacy Policy';
  }
}
