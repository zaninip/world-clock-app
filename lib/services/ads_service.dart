import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Handles user consent (Google UMP) and AdMob initialization.
///
/// No ad is requested until the consent status allows it.
class AdsService {
  // Real Ad Unit ID, used in release builds only.
  static const String _bannerAdUnitId =
      'ca-app-pub-3666162696980111/9995285685';

  // Google's official TEST ID for Android adaptive banners. Never use real ads
  // during development: clicking them can get the AdMob account suspended.
  static const String _testBannerAdUnitId =
      'ca-app-pub-3940256099942544/9214589741';

  static String get bannerAdUnitId =>
      kReleaseMode ? _bannerAdUnitId : _testBannerAdUnitId;

  // Hashed ID of a test device, printed in logcat by UserMessagingPlatform.
  // Simulates a device in the EEA, to test the consent form in debug builds:
  // flutter run --dart-define=UMP_TEST_DEVICE=<hashed id>
  static const String _consentTestDevice =
      String.fromEnvironment('UMP_TEST_DEVICE');

  /// Ads are configured on Android only.
  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// True once consent allows ads and AdMob is initialized.
  static final ValueNotifier<bool> adsReady = ValueNotifier(false);

  /// True when users must be able to change their consent choice.
  static final ValueNotifier<bool> privacyOptionsRequired =
      ValueNotifier(false);

  static bool _initializationStarted = false;

  /// Asks for consent if required, then initializes AdMob if ads are allowed.
  static Future<void> start() async {
    if (!isSupported) return;
    try {
      await _updateConsentInfo();
      await ConsentForm.loadAndShowConsentFormIfRequired(_logFormError);
    } catch (e) {
      debugPrint('Consent flow failed: $e');
    }
    // Even after an error, a choice saved in a previous session may allow ads.
    await _refresh();
  }

  /// Lets users review or change their consent choice.
  static Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm(_logFormError);
    } catch (e) {
      debugPrint('Privacy options failed: $e');
    }
    await _refresh();
  }

  static Future<void> _updateConsentInfo() {
    final completer = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(
        consentDebugSettings: kDebugMode && _consentTestDevice.isNotEmpty
            ? ConsentDebugSettings(
                debugGeography: DebugGeography.debugGeographyEea,
                testIdentifiers: [_consentTestDevice],
              )
            : null,
      ),
      completer.complete,
      (error) {
        _logFormError(error);
        completer.complete();
      },
    );
    return completer.future;
  }

  static Future<void> _refresh() async {
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      privacyOptionsRequired.value =
          status == PrivacyOptionsRequirementStatus.required;

      final canRequestAds = await ConsentInformation.instance.canRequestAds();
      if (canRequestAds && !_initializationStarted) {
        _initializationStarted = true;
        await MobileAds.instance.initialize();
      }
      adsReady.value = canRequestAds;
    } catch (e) {
      debugPrint('Ads initialization failed: $e');
    }
  }

  static void _logFormError(FormError? error) {
    if (error != null) {
      debugPrint('Consent form error ${error.errorCode}: ${error.message}');
    }
  }
}
