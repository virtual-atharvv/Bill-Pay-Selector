import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../core/palette.dart';
import '../services/ads.dart';

/// Fixed-height reserved banner ad container so arena geometry NEVER shifts
/// when an ad loads, fails, or is absent (O9, V-15).
class BannerSlot extends StatelessWidget {
  const BannerSlot({
    super.key,
    this.ads,
    this.showDebugBorder = false,
  });

  static const double slotHeight = 60.0;

  final AdsService? ads;
  final bool showDebugBorder;

  @override
  Widget build(BuildContext context) {
    if (ads == null) {
      return _frame(null);
    }
    return ListenableBuilder(
      listenable: ads!,
      builder: (context, _) {
        final banner = ads!.bannerAd;
        if (banner == null) {
          return _frame(null);
        }
        return _frame(
          SizedBox(
            width: banner.size.width.toDouble(),
            height: banner.size.height.toDouble().clamp(0, slotHeight),
            child: AdWidget(ad: banner),
          ),
        );
      },
    );
  }

  Widget _frame(Widget? child) {
    return Container(
      height: slotHeight,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: showDebugBorder
          ? BoxDecoration(
              border: Border.all(
                color: Palette.glassBorder,
                width: 1,
              ),
            )
          : null,
      child: child,
    );
  }
}
