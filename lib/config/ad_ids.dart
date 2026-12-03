class AdIds {
  // Keep false while testing on your phone. Change to true before Play Store release.
  static const bool isReleaseMode = false;

  // Real Production IDs
  static const String _realBannerId = 'ca-app-pub-4897335695205517/9168727122';
  static const String _realInterstitialId = 'ca-app-pub-4897335695205517/2958094881';

  // Official Google Android Test IDs (Safe for development)
  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';

  static String get bannerAdUnitId =>
      isReleaseMode ? _realBannerId : _testBannerId;

  static String get interstitialAdUnitId =>
      isReleaseMode ? _realInterstitialId : _testInterstitialId;
}
