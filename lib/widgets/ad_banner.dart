import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob banner anchored to the bottom of the screen.
///
/// Uses an adaptive banner that fits the screen width.
/// It is currently configured with Google's official **test IDs**.
/// Before publishing to the store, replace [_androidTestAdUnitId]
/// with the real Ad Unit ID from AdMob.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  // Google's official TEST ID for Android banners.
  // TODO: replace with the real Ad Unit ID before publishing.
  static const String _androidTestAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  static String get adUnitId {
    if (Platform.isAndroid) {
      return _androidTestAdUnitId;
    }
    // Fallback (no ads configured on other platforms).
    return _androidTestAdUnitId;
  }

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    // Load the banner on Android only (the only configured platform).
    // Wait for the first frame so that MediaQuery is valid.
    if (Platform.isAndroid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadAd();
      });
    }
  }

  Future<void> _loadAd() async {
    // Compute the adaptive size from the screen width.
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
      MediaQuery.of(context).size.width.truncate(),
    );

    if (size == null) {
      // Size could not be determined: show nothing.
      return;
    }

    final banner = BannerAd(
      adUnitId: AdBanner.adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    );

    await banner.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      // Reserve no space until the banner is ready.
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
