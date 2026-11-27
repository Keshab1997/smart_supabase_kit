class SupabaseStrings {
  final String signInTitle;
  final String signUpTitle;
  final String emailLabel;
  final String passwordLabel;
  final String signInButton;
  final String createAccountButton;
  final String continueOfflineGuestButton;
  final String switchToSignUpLabel;
  final String switchToSignInLabel;
  final String guestBadgeLabel;
  final String offlineSafeModeNote;
  final String signOutButton;
  final String deleteAccountButton;
  final String deleteAccountDialogTitle;
  final String deleteAccountDialogBody;
  final String confirmDeleteButton;
  final String cancelLabel;
  final String accountDeletedToast;

  const SupabaseStrings({
    this.signInTitle = 'Sign in to Cloud Backup',
    this.signUpTitle = 'Create Cloud Account',
    this.emailLabel = 'Email address',
    this.passwordLabel = 'Password (min 6 chars)',
    this.signInButton = 'Sign In',
    this.createAccountButton = 'Create Account',
    this.continueOfflineGuestButton = 'Continue Offline as Guest',
    this.switchToSignUpLabel = 'New here? Create an account',
    this.switchToSignInLabel = 'Already have an account? Sign in',
    this.guestBadgeLabel = 'Guest / Offline Mode',
    this.offlineSafeModeNote =
        'Cloud credentials are not configured yet — running safely in local offline mode.',
    this.signOutButton = 'Sign Out',
    this.deleteAccountButton = 'Delete Account & Cloud Data',
    this.deleteAccountDialogTitle = 'Permanently delete your account?',
    this.deleteAccountDialogBody =
        'This permanently deletes your cloud account, synced records, and local session. This cannot be undone.',
    this.confirmDeleteButton = 'Delete Permanently',
    this.cancelLabel = 'Cancel',
    this.accountDeletedToast = 'Account and cloud data deleted.',
  });

  const SupabaseStrings.bn({
    this.signInTitle = 'ক্লাউড ব্যাকআপে সাইন ইন করুন',
    this.signUpTitle = 'নতুন ক্লাউড অ্যাকাউন্ট খুলুন',
    this.emailLabel = 'ইমেইল ঠিকানা',
    this.passwordLabel = 'পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)',
    this.signInButton = 'সাইন ইন',
    this.createAccountButton = 'অ্যাকাউন্ট তৈরি করুন',
    this.continueOfflineGuestButton = 'গেস্ট হিসেবে অফলাইনে চালান',
    this.switchToSignUpLabel = 'নতুন ইউজার? অ্যাকাউন্ট খুলুন',
    this.switchToSignInLabel = 'আগে থেকেই অ্যাকাউন্ট আছে? সাইন ইন করুন',
    this.guestBadgeLabel = 'গেস্ট / অফলাইন মোড',
    this.offlineSafeModeNote =
        'ক্লাউড কী এখনো সেট করা নেই — অ্যাপটি নিরাপদে অফলাইন মোডে চলছে।',
    this.signOutButton = 'সাইন আউট',
    this.deleteAccountButton = 'অ্যাকাউন্ট ও ক্লাউড ডেটা মুছে ফেলুন',
    this.deleteAccountDialogTitle = 'অ্যাকাউন্ট চিরতরে মুছে ফেলবেন?',
    this.deleteAccountDialogBody =
        'এতে আপনার ক্লাউড অ্যাকাউন্ট, সিঙ্ক করা সব ডেটা ও লগইন সেশন চিরতরে মুছে যাবে।',
    this.confirmDeleteButton = 'চিরতরে মুছুন',
    this.cancelLabel = 'বাতিল',
    this.accountDeletedToast = 'অ্যাকাউন্ট ও ক্লাউড ডেটা মুছে ফেলা হয়েছে।',
  });
}
