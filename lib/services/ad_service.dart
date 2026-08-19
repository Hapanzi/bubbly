import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../constants/ad_ids.dart';

class AdService extends ChangeNotifier {
  static final AdService _instance = AdService._();
  factory AdService() => _instance;
  AdService._();

  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  bool _bannerLoaded = false;
  DateTime? _pauseUntil;
  int _shareCount = 0;

  int sharesBeforeRewarded = 4;
  int pauseMinutes = 20;

  bool get adsArePaused =>
      _pauseUntil != null && DateTime.now().isBefore(_pauseUntil!);

  bool get isBannerReady =>
      !adsArePaused && _bannerLoaded && _bannerAd != null;

  BannerAd? get bannerAd => isBannerReady ? _bannerAd : null;

  int get shareCount => _shareCount;

  Future<void> initialize({
    required int sharesBeforeRewarded,
    required int pauseMinutes,
  }) async {
    this.sharesBeforeRewarded = sharesBeforeRewarded;
    this.pauseMinutes = pauseMinutes;
    await MobileAds.instance.initialize();
    _loadBanner();
    _loadInterstitial();
    _loadRewarded();
  }

  // ── Banner ───────────────────────────────────────────────────────────────

  void _loadBanner() {
    _bannerAd = BannerAd(
      adUnitId: AdIds.banner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          _bannerLoaded = true;
          notifyListeners();
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _bannerLoaded = false;
        },
      ),
    )..load();
  }

  // ── Interstitial ──────────────────────────────────────────────────────────

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AdIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (a) {
              a.dispose();
              _interstitialAd = null;
              _loadInterstitial();
            },
          );
        },
        onAdFailedToLoad: (_) {},
      ),
    );
  }

  Future<void> _showInterstitial() async {
    if (!adsArePaused && _interstitialAd != null) {
      await _interstitialAd!.show();
    }
  }

  // ── Rewarded ──────────────────────────────────────────────────────────────

  void _loadRewarded() {
    RewardedAd.load(
      adUnitId: AdIds.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (_) {},
      ),
    );
  }

  Future<void> showRewarded({required VoidCallback onRewarded}) async {
    if (_rewardedAd == null) return;
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewarded();
      },
    );
    await _rewardedAd!.show(
      onUserEarnedReward: (_, reward) {
        _pauseUntil = DateTime.now().add(Duration(minutes: pauseMinutes));
        notifyListeners();
        onRewarded();
      },
    );
  }

  bool get isRewardedReady => _rewardedAd != null;

  // ── Share hook ────────────────────────────────────────────────────────────

  // Returns true when the caller should prompt the user to watch a rewarded ad.
  Future<bool> onShare() async {
    _shareCount++;
    if (!adsArePaused) await _showInterstitial();
    final shouldPromptRewarded =
        !adsArePaused && (_shareCount % sharesBeforeRewarded == 0);
    return shouldPromptRewarded;
  }

  String get pauseRemainingLabel {
    if (!adsArePaused) return '';
    final remaining = _pauseUntil!.difference(DateTime.now());
    final m = remaining.inMinutes;
    final s = remaining.inSeconds % 60;
    return '${m}m ${s}s';
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }
}
