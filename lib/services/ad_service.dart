import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/ad_ids.dart';

class AdService {
  AdService._();
  static final AdService instance = AdService._();

  InterstitialAd? _interstitialAd;
  bool _isLoading = false;
  int _jobOpenCount = 0;
  DateTime? _lastInterstitialShownAt;

  void loadInterstitial() {
    if (_isLoading || _interstitialAd != null) return;
    _isLoading = true;

    InterstitialAd.load(
      adUnitId: AdIds.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoading = false;
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isLoading = false;
        },
      ),
    );
  }

  void onJobOpened({required void Function() onProceed}) {
    _jobOpenCount++;

    final now = DateTime.now();
    final cooldownPassed = _lastInterstitialShownAt == null ||
        now.difference(_lastInterstitialShownAt!).inSeconds >= 90;

    if (_jobOpenCount % 3 == 0 && cooldownPassed && _interstitialAd != null) {
      final adToShow = _interstitialAd!;
      _interstitialAd = null;

      adToShow.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _lastInterstitialShownAt = DateTime.now();
          loadInterstitial();
          onProceed();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          loadInterstitial();
          onProceed();
        },
      );

      adToShow.show();
    } else {
      if (_interstitialAd == null) {
        loadInterstitial();
      }
      onProceed();
    }
  }
}
