import 'dart:io';

// TODO: Replace all IDs below with your live AdMob unit IDs before going live.
// Current values are Google's official test IDs — safe for development only.
class AdIds {
  static String get banner =>
      Platform.isAndroid ? _androidBanner : _iosBanner;
  static String get interstitial =>
      Platform.isAndroid ? _androidInterstitial : _iosInterstitial;
  static String get rewarded =>
      Platform.isAndroid ? _androidRewarded : _iosRewarded;

  // Android test IDs
  static const _androidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _androidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _androidRewarded = 'ca-app-pub-3940256099942544/5224354917';

  // iOS test IDs
  static const _iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const _iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const _iosRewarded = 'ca-app-pub-3940256099942544/1712485313';

  // TODO: Replace AdMob App ID in AndroidManifest.xml (ca-app-pub-XXXXXX~XXXXXXXXXX)
  // and ios/Runner/Info.plist (GADApplicationIdentifier) before going live.
}
