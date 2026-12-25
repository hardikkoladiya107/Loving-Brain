import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/legal_urls.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _hasFallbackLoaded = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = true;
                _hasError = false;
              });
            }
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            final bool isMainFrame = error.isForMainFrame ?? true;
            if (isMainFrame) {
              if (!_hasFallbackLoaded) {
                _hasFallbackLoaded = true;
                _controller.loadFlutterAsset(
                  AppLocale.legalHtmlAssetPath(
                    'privacy_policy',
                    context: context,
                  ),
                );
              } else {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasError = true;
                  });
                }
              }
            }
          },
        ),
      );

    _loadContent();
  }

  void _loadContent() {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasError = false;
        _hasFallbackLoaded = false;
      });
    }

    final Uri? uri = Uri.tryParse(privacyPolicyUrl);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      _controller.loadRequest(uri);
    } else {
      _hasFallbackLoaded = true;
      _controller.loadFlutterAsset(
        AppLocale.legalHtmlAssetPath('privacy_policy', context: context),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF8F4),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _appBar().appPadding(
              top: 8.h,
              left: 20.w,
              right: 20.w,
              bottom: 8.h,
            ),
            Expanded(
              child: Stack(
                children: <Widget>[
                  WebViewWidget(controller: _controller),
                  if (_isLoading) const AppLoadingIndicator(),
                  if (_hasError)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32.w),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              LucideIcons.wifiOff,
                              size: 48.sp,
                              color: greyColor,
                            ),
                            16.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.unableToLoadPrivacyPolicyTitle,
                              "Unable to load Privacy Policy",
                            ).appText(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: darkBlue,
                            ),
                            8.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.checkConnectionTryAgainSub,
                              "Please check your connection and try again.",
                            ).appText(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: greyColor,
                              textAlign: TextAlign.center,
                            ),
                            24.spaceH,
                            AppButton(
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.retryBtn,
                                "Retry",
                              ),
                              onTap: _loadContent,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        BaseButton(
          onTap: () => AppBackButton.popOrHome(context),
          child: Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: greyColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: Icon(LucideIcons.chevronLeft, color: darkBlue, size: 20.sp),
          ),
        ),
      ],
    );
  }
}
