import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../engine/game_engine.dart';
import 'prefs.dart';

/// Google AdMob test unit IDs only (§9). Production IDs are never committed.
abstract final class AdUnits {
  static const String banner = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitial = 'ca-app-pub-3940256099942544/1033173712';
}

/// Manages UMP consent, anchored adaptive banner, and frequency-capped
/// idle-only interstitials (§9).
class AdsService extends ChangeNotifier {
  AdsService({required this.prefs});

  static const int minRoundsBetweenInterstitials = 3;
  static const int minMsBetweenInterstitials = 90000;

  final PrefsService prefs;

  bool _initialized = false;
  bool _canRequestAds = false;
  bool _privacyOptionsRequired = false;
  BannerAd? _bannerAd;
  bool _bannerLoaded = false;
  int? _loadedBannerWidth;
  InterstitialAd? _interstitialAd;
  bool _loadingInterstitial = false;
  bool _disposed = false;

  bool get canRequestAds => _canRequestAds;
  bool get privacyOptionsRequired => _privacyOptionsRequired;
  BannerAd? get bannerAd => _bannerLoaded ? _bannerAd : null;
  bool get isBannerLoaded => _bannerLoaded && _bannerAd != null;

  /// Pure rule check for interstitial eligibility (§9).
  static bool isInterstitialEligible({
    required Phase phase,
    required int roundsSinceAd,
    required int lastInterstitialMs,
    required int nowEpochMs,
  }) {
    if (phase != Phase.idle) return false;
    if (roundsSinceAd < minRoundsBetweenInterstitials) return false;
    if (lastInterstitialMs > 0 &&
        (nowEpochMs - lastInterstitialMs) < minMsBetweenInterstitials) {
      return false;
    }
    return true;
  }

  /// Runs UMP consent update/form if required, then initializes MobileAds.
  Future<void> initialize({int? bannerWidthDp}) async {
    if (_initialized || _disposed) return;
    _initialized = true;
    try {
      final completer = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((error) {
              if (error != null) {
                debugPrint('UMP form error: ${error.message}');
              }
            });
          } catch (e) {
            debugPrint('UMP form skipped: $e');
          }
          if (!completer.isCompleted) completer.complete();
        },
        (FormError error) {
          debugPrint('UMP update failed: ${error.message}');
          if (!completer.isCompleted) completer.complete();
        },
      );
      await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );

      _canRequestAds = await ConsentInformation.instance.canRequestAds();
      final privacyStatus = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      _privacyOptionsRequired =
          privacyStatus == PrivacyOptionsRequirementStatus.required;

      if (_canRequestAds && !_disposed) {
        await MobileAds.instance.initialize();
        if (bannerWidthDp != null && bannerWidthDp > 0) {
          await loadBanner(bannerWidthDp);
        }
        _preloadInterstitial();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Ads initialization skipped: $e');
    }
  }

  Future<void> loadBanner(int widthDp) async {
    if (!_canRequestAds || _disposed || widthDp <= 0) return;
    if (_loadedBannerWidth == widthDp && _bannerAd != null) return;
    _loadedBannerWidth = widthDp;
    await _bannerAd?.dispose();
    _bannerAd = null;
    _bannerLoaded = false;

    try {
      final adaptiveSize =
          await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
            widthDp,
          );
      if (_disposed) return;
      final size = adaptiveSize ?? AdSize.banner;
      final ad = BannerAd(
        size: size,
        adUnitId: AdUnits.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (loadedAd) {
            if (_disposed) {
              loadedAd.dispose();
              return;
            }
            _bannerLoaded = true;
            notifyListeners();
          },
          onAdFailedToLoad: (failedAd, err) {
            failedAd.dispose();
            if (identical(_bannerAd, failedAd)) {
              _bannerAd = null;
              _bannerLoaded = false;
            }
            debugPrint('Banner failed to load: ${err.message}');
            notifyListeners();
          },
        ),
      );
      _bannerAd = ad;
      await ad.load();
    } catch (e) {
      debugPrint('Banner load skipped: $e');
    }
  }

  void _preloadInterstitial() {
    if (!_canRequestAds ||
        _disposed ||
        _interstitialAd != null ||
        _loadingInterstitial) {
      return;
    }
    _loadingInterstitial = true;
    try {
      InterstitialAd.load(
        adUnitId: AdUnits.interstitial,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingInterstitial = false;
            if (_disposed) {
              ad.dispose();
              return;
            }
            _interstitialAd = ad;
          },
          onAdFailedToLoad: (err) {
            _loadingInterstitial = false;
            debugPrint('Interstitial load failed: ${err.message}');
          },
        ),
      );
    } catch (e) {
      _loadingInterstitial = false;
      debugPrint('Interstitial preload skipped: $e');
    }
  }

  /// Shows a preloaded interstitial ONLY when idle and frequency caps allow (§9).
  Future<bool> maybeShowInterstitial({
    required Phase phase,
    int? nowEpochMs,
  }) async {
    if (!_canRequestAds || _disposed) return false;
    final now = nowEpochMs ?? DateTime.now().millisecondsSinceEpoch;
    if (!isInterstitialEligible(
      phase: phase,
      roundsSinceAd: prefs.roundsSinceAd,
      lastInterstitialMs: prefs.lastInterstitialMs,
      nowEpochMs: now,
    )) {
      return false;
    }
    final ad = _interstitialAd;
    if (ad == null) {
      _preloadInterstitial();
      return false;
    }
    _interstitialAd = null;
    final completer = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (shownAd) {
        shownAd.dispose();
        _preloadInterstitial();
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (shownAd, err) {
        shownAd.dispose();
        _preloadInterstitial();
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    await prefs.recordInterstitialShown(now);
    await ad.show();
    return completer.future;
  }

  Future<void> showPrivacyOptionsForm() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) {
          debugPrint('Privacy options error: ${error.message}');
        }
      });
    } catch (e) {
      debugPrint('Privacy options skipped: $e');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }
}
