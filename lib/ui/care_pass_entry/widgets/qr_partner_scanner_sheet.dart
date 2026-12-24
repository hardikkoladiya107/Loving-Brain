import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Live camera QR scanner sheet for Clinic Care Pass QR codes.
/// Extracts raw codes (e.g. `KOCHI-ARUN150`) or deep links containing `?code=`.
class QrPartnerScannerSheet extends StatefulWidget {
  const QrPartnerScannerSheet({super.key});

  @override
  State<QrPartnerScannerSheet> createState() => _QrPartnerScannerSheetState();
}

class _QrPartnerScannerSheetState extends State<QrPartnerScannerSheet> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) {
      return;
    }
    for (final Barcode barcode in capture.barcodes) {
      final String? raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop<String>(raw.trim());
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.72,
      decoration: BoxDecoration(
        color: const Color(0xFFFEF8F4),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 44.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: greyColor4,
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          ),
          16.spaceH,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.scanClinicCarePassQrTitle,
                      'Scan clinic Care Pass QR',
                    ).appText(
                      fontSize: 22,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    6.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.pointCameraAtClinicQr,
                      'Point your camera at the QR code shared by your pediatrician or clinic.',
                    ).appText(
                      fontSize: 13,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              12.spaceW,
              Semantics(
                button: true,
                label: AppLocale.tr(
                  context,
                  LocaleKeys.closeScannerLabel,
                  'Close scanner',
                ),
                child: BaseButton(
                  key: const ValueKey<String>('qr_scanner_close_button'),
                  onTap: () => Navigator.of(context).pop<String>(),
                  child: Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE6DFD8)),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: darkBlue,
                      size: 20.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),
          16.spaceH,
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22.r),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  MobileScanner(
                    controller: _controller,
                    onDetect: _onDetect,
                    errorBuilder: (BuildContext ctx, MobileScannerException err) {
                      return Container(
                        color: Colors.white,
                        padding: EdgeInsets.all(24.w),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 48.sp,
                              color: secondaryColor,
                            ),
                            12.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.cameraAccessUnavailableTitle,
                              'Camera access unavailable',
                            ).appText(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                            ),
                            8.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.enableCameraOrEnterManually,
                              'Please enable camera access in Settings or enter your partner code manually.',
                            ).appText(
                              fontSize: 13,
                              color: greyColor6,
                              height: 1.4,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  Center(
                    child: Container(
                      width: 220.w,
                      height: 220.w,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          16.spaceH,
          AppButton(
            title: AppLocale.tr(
              context,
              LocaleKeys.enterCodeManuallyInsteadBtn,
              'Enter code manually instead',
            ),
            backgroundColor: Colors.white,
            borderColor: const Color(0xFFE6DFD8),
            textColor: greyColor9,
            onTap: () => Navigator.of(context).pop<String>(),
          ),
        ],
      ),
    );
  }
}
