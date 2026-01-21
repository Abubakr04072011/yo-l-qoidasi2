import 'dart:io';
import 'dart:ui';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'dart:developer' as developer;

class AdMobService {
  static final AdMobService _instance = AdMobService._internal();
  factory AdMobService() => _instance;
  AdMobService._internal();

  // Test ID'lar - Production'da real ID'lar bilan almashtiring
  static String get bannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-2806724235178711/4642623365'; // Test banner ID
      // return 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY'; // Real ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/2934735716'; // Test banner ID
      // return 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY'; // Real ID
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-2806724235178711/5959574461'; // Test interstitial ID
      // return 'ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ'; // Real ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910'; // Test interstitial ID
      // return 'ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ'; // Real ID
    }
    throw UnsupportedError('Unsupported platform');
  }

  static String get appOpenAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-2806724235178711/5959574461'; // Test app open ID
      // return 'ca-app-pub-XXXXXXXXXXXXXXXX/AAAAAAAAAA'; // Real ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/5575463023'; // Test app open ID
      // return 'ca-app-pub-XXXXXXXXXXXXXXXX/AAAAAAAAAA'; // Real ID
    }
    throw UnsupportedError('Unsupported platform');
  }

  // AdMobni ishga tushirish
  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
    developer.log('✅ AdMob initialized');
  }

  // Banner reklama yaratish
  static BannerAd createBannerAd({
    required Function(Ad ad) onAdLoaded,
    required Function(Ad ad, LoadAdError error) onAdFailedToLoad,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: onAdFailedToLoad,
        onAdOpened: (ad) => developer.log('Banner ad opened'),
        onAdClosed: (ad) => developer.log('Banner ad closed'),
      ),
    );
  }

  // Interstitial reklama yuklash
  static Future<InterstitialAd?> loadInterstitialAd() async {
    InterstitialAd? interstitialAd;

    await InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          interstitialAd = ad;
          developer.log('✅ Interstitial ad loaded');
        },
        onAdFailedToLoad: (error) {
          developer.log('❌ Interstitial ad failed to load: $error');
        },
      ),
    );

    return interstitialAd;
  }

  // App Open reklama yuklash
  static Future<AppOpenAd?> loadAppOpenAd() async {
    AppOpenAd? appOpenAd;

    await AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          appOpenAd = ad;
          developer.log('✅ App Open ad loaded');
        },
        onAdFailedToLoad: (error) {
          developer.log('❌ App Open ad failed to load: $error');
        },
      ),
    );

    return appOpenAd;
  }

  // Interstitial reklamani ko'rsatish
  static void showInterstitialAd(
    InterstitialAd? ad, {
    VoidCallback? onAdDismissed,
  }) {
    if (ad == null) {
      developer.log('⚠️ Interstitial ad is not ready yet');
      onAdDismissed?.call();
      return;
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        developer.log('📺 Interstitial ad showed');
      },
      onAdDismissedFullScreenContent: (ad) {
        developer.log('✅ Interstitial ad dismissed');
        ad.dispose();
        onAdDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        developer.log('❌ Interstitial ad failed to show: $error');
        ad.dispose();
        onAdDismissed?.call();
      },
    );

    ad.show();
  }

  // App Open reklamani ko'rsatish
  static void showAppOpenAd(AppOpenAd? ad, {VoidCallback? onAdDismissed}) {
    if (ad == null) {
      developer.log('⚠️ App Open ad is not ready yet');
      onAdDismissed?.call();
      return;
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        developer.log('📺 App Open ad showed');
      },
      onAdDismissedFullScreenContent: (ad) {
        developer.log('✅ App Open ad dismissed');
        ad.dispose();
        onAdDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        developer.log('❌ App Open ad failed to show: $error');
        ad.dispose();
        onAdDismissed?.call();
      },
    );

    ad.show();
  }
}
