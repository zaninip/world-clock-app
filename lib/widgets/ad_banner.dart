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

  // Google's official TEST ID for Android adaptive banners.
  // TODO: replace with the real Ad Unit ID before publishing.
  static const String _androidTestAdUnitId =
      'ca-app-pub-3940256099942544/9214589741';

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
  int _loadedWidth = 0;
  int _requestedWidth = 0;

  /// Requests a new banner when the available width changes (e.g. on rotation).
  void _updateWidth(int width) {
    // The width can be 0 during the first frames: wait for a real value.
    if (width <= 0 || width == _requestedWidth) return;
    _requestedWidth = width;
    _loadAd(width);
  }

  Future<void> _loadAd(int width) async {
    final size =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);

    // Stop if the size is unknown or the width has changed in the meantime.
    if (size == null || !mounted || width != _requestedWidth) return;

    final banner = BannerAd(
      adUnitId: AdBanner.adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted || width != _requestedWidth) {
            ad.dispose();
            return;
          }
          final previousAd = _bannerAd;
          setState(() {
            _bannerAd = ad as BannerAd;
            _loadedWidth = width;
          });
          previousAd?.dispose();
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Ad banner failed to load: $error');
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
    // Show the banner on Android only (the only configured platform).
    if (!Platform.isAndroid) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.truncate();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _updateWidth(width);
        });

        final ad = _bannerAd;
        if (ad == null || _loadedWidth != width) {
          // Reserve no space until a banner for this width is ready.
          return const SizedBox.shrink();
        }

        return SizedBox(
          width: ad.size.width.toDouble(),
          height: ad.size.height.toDouble(),
          child: AdWidget(key: ObjectKey(ad), ad: ad),
        );
      },
    );
  }
}
