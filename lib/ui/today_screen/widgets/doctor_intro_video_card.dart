import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Remotely configurable Doctor Introduction video card on the Today screen.
/// Displays a static thumbnail and duration badge and strictly never autoplays;
/// playback starts only when the parent explicitly taps the card.
class DoctorIntroVideoCard extends StatelessWidget {
  const DoctorIntroVideoCard({super.key, this.configOverride});

  final MembershipConfig? configOverride;

  @override
  Widget build(BuildContext context) {
    final MembershipConfig config =
        configOverride ?? PilotConfigRepo.instance.activeConfig;
    if (!config.doctorIntroEnabled) {
      return const SizedBox.shrink();
    }

    final String rawTitle = config.doctorIntroTitle.trim();
    final String title =
        rawTitle.isNotEmpty && rawTitle != 'A welcome from our doctor'
        ? rawTitle
        : AppLocale.tr(
            context,
            LocaleKeys.welcomeFromDoctorTitle,
            'A welcome from our doctor',
          );
    final String rawSubtitle = config.doctorIntroSubtitle.trim();
    final String subtitle =
        rawSubtitle.isNotEmpty &&
            rawSubtitle != 'Get to know LovingBrain in 60 seconds.' &&
            rawSubtitle != 'Get to know LovingBrain in 10 seconds.'
        ? rawSubtitle
        : AppLocale.tr(
            context,
            LocaleKeys.getToKnowLovingBrain60s,
            'Get to know LovingBrain in 10 seconds.',
          );
    final String duration = config.doctorIntroDurationLabel.trim().isNotEmpty
        ? config.doctorIntroDurationLabel.trim()
        : '0:10';
    final String thumbnailUrl = config.doctorIntroThumbnailUrl.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22.r),
        onTap: () => _openDoctorIntroPlayerSheet(context, config),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: const Color(0xFFF0E9E2)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              title.appText(
                fraunces: true,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
                height: 1.18,
              ),
              4.spaceH,
              subtitle.appText(
                fontSize: 13,
                color: greyColor6,
                fontWeight: FontWeight.w500,
                textAlign: TextAlign.start,
              ),
              12.spaceH,
              ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      _buildThumbnailImage(thumbnailUrl),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Colors.black.withValues(alpha: 0.05),
                              Colors.black.withValues(alpha: 0.24),
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          width: 54.w,
                          height: 54.w,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            shape: BoxShape.circle,
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.16),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: primaryColor,
                            size: 32.sp,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10.w,
                        bottom: 10.h,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: duration.appText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (config.doctorIntroDoctorName.trim().isNotEmpty) ...<Widget>[
                8.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.withDoctorName,
                  'with ${config.doctorIntroDoctorName.trim()}',
                  namedArgs: <String, String>{
                    'doctorName': config.doctorIntroDoctorName.trim(),
                  },
                ).appText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: secondaryColor,
                  textAlign: TextAlign.start,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnailImage(String thumbnailUrl) {
    final Image fallback = Image.asset(
      Assets.v2.images.imgDoctorIntroThumb.path,
      fit: BoxFit.cover,
    );
    if (thumbnailUrl.isEmpty ||
        (!thumbnailUrl.startsWith('https://') &&
            !thumbnailUrl.startsWith('http://'))) {
      return fallback;
    }
    return CachedNetworkImage(
      imageUrl: thumbnailUrl,
      fit: BoxFit.cover,
      placeholder: (BuildContext context, String url) => fallback,
      errorWidget: (BuildContext context, String url, Object error) => fallback,
    );
  }

  Future<void> _openDoctorIntroPlayerSheet(
    BuildContext context,
    MembershipConfig config,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return _DoctorIntroPlayerSheet(config: config);
      },
    );
  }
}

class _DoctorIntroPlayerSheet extends StatefulWidget {
  const _DoctorIntroPlayerSheet({required this.config});

  final MembershipConfig config;

  @override
  State<_DoctorIntroPlayerSheet> createState() =>
      _DoctorIntroPlayerSheetState();
}

class _DoctorIntroPlayerSheetState extends State<_DoctorIntroPlayerSheet> {
  VideoPlayerController? _videoController;
  WebViewController? _webViewController;
  bool _isInitializing = false;
  bool _hasError = false;
  bool _useWebView = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  bool _isWebEmbedUrl(String url) {
    final String lower = url.toLowerCase();
    if (lower.contains('.mp4') ||
        lower.contains('.m3u8') ||
        lower.contains('.mov') ||
        lower.contains('.webm')) {
      return false;
    }
    return lower.contains('youtube.com') ||
        lower.contains('youtu.be') ||
        lower.contains('vimeo.com') ||
        lower.contains('loom.com');
  }

  Uri? _buildEmbedUri(String rawUrl) {
    final Uri? parsed = Uri.tryParse(rawUrl);
    if (parsed == null) {
      return null;
    }
    final String host = parsed.host.toLowerCase();
    if (host.contains('youtu.be') && parsed.pathSegments.isNotEmpty) {
      final String id = parsed.pathSegments.first;
      return Uri.parse('https://www.youtube.com/embed/$id?autoplay=1&rel=0');
    }
    if (host.contains('youtube.com')) {
      final String? v = parsed.queryParameters['v'];
      if (v != null && v.isNotEmpty) {
        return Uri.parse('https://www.youtube.com/embed/$v?autoplay=1&rel=0');
      }
      if (parsed.path.startsWith('/shorts/') &&
          parsed.pathSegments.length >= 2) {
        return Uri.parse(
          'https://www.youtube.com/embed/${parsed.pathSegments[1]}?autoplay=1&rel=0',
        );
      }
    }
    if (host.contains('vimeo.com') &&
        !host.contains('player.vimeo.com') &&
        parsed.pathSegments.isNotEmpty) {
      final String id = parsed.pathSegments.first;
      return Uri.parse('https://player.vimeo.com/video/$id?autoplay=1');
    }
    return parsed;
  }

  Future<void> _initPlayer() async {
    final String videoUrl = widget.config.doctorIntroVideoUrl.trim();
    if (videoUrl.isEmpty ||
        (!videoUrl.startsWith('https://') && !videoUrl.startsWith('http://'))) {
      return;
    }

    setState(() {
      _isInitializing = true;
      _hasError = false;
    });

    if (_isWebEmbedUrl(videoUrl)) {
      final Uri? embedUri = _buildEmbedUri(videoUrl);
      if (embedUri == null) {
        setState(() {
          _isInitializing = false;
          _hasError = true;
        });
        return;
      }
      final WebViewController controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(embedUri);
      setState(() {
        _useWebView = true;
        _webViewController = controller;
        _isInitializing = false;
      });
      return;
    }

    try {
      final VideoPlayerController controller = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
      );
      await controller.initialize();
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(() {
        if (mounted) {
          setState(() {});
        }
      });
      setState(() {
        _videoController = controller;
        _isInitializing = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    final VideoPlayerController? controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }
    if (controller.value.isPlaying) {
      await controller.pause();
      return;
    }
    final Duration duration = controller.value.duration;
    final Duration position = controller.value.position;
    if (duration > Duration.zero && position >= duration) {
      await controller.seekTo(Duration.zero);
    }
    await controller.play();
  }

  @override
  Widget build(BuildContext context) {
    final String title = widget.config.doctorIntroTitle.trim().isNotEmpty
        ? widget.config.doctorIntroTitle.trim()
        : AppLocale.tr(
            context,
            LocaleKeys.welcomeFromDoctorTitle,
            'A welcome from our doctor',
          );
    final String doctorName = widget.config.doctorIntroDoctorName.trim();
    final String videoUrl = widget.config.doctorIntroVideoUrl.trim();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 44.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: greyColor5,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            ),
            16.spaceH,
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      title.appText(
                        fraunces: true,
                        fontSize: 22,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                      if (doctorName.isNotEmpty) ...<Widget>[
                        3.spaceH,
                        doctorName.appText(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: secondaryColor,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: darkBlue),
                ),
              ],
            ),
            14.spaceH,
            ClipRRect(
              borderRadius: BorderRadius.circular(18.r),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  color: const Color(0xFF1E2235),
                  child: _buildVideoContent(videoUrl),
                ),
              ),
            ),
            if (_videoController != null &&
                _videoController!.value.isInitialized) ...<Widget>[
              12.spaceH,
              Row(
                children: <Widget>[
                  IconButton(
                    onPressed: _togglePlayPause,
                    icon: Icon(
                      _videoController!.value.isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_filled_rounded,
                      color: primaryColor,
                      size: 36.sp,
                    ),
                  ),
                  Expanded(
                    child: VideoProgressIndicator(
                      _videoController!,
                      allowScrubbing: true,
                      colors: const VideoProgressColors(
                        playedColor: primaryColor,
                        bufferedColor: Color(0xFFE0D9D2),
                        backgroundColor: Color(0xFFF3EFEA),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            14.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.doctorIntroAlongsidePediatricianDesc,
              'LovingBrain works alongside your pediatrician with practical daily tracking, sleep forecasts, and calm parent guidance.',
            ).appText(
              fontSize: 13,
              color: greyColor6,
              height: 1.4,
              textAlign: TextAlign.start,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoContent(String videoUrl) {
    if (_isInitializing) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    if (_useWebView && _webViewController != null) {
      return WebViewWidget(controller: _webViewController!);
    }
    if (_videoController != null && _videoController!.value.isInitialized) {
      final VideoPlayerValue value = _videoController!.value;
      final bool isEnded =
          value.duration > Duration.zero && value.position >= value.duration;
      return GestureDetector(
        onTap: _togglePlayPause,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            VideoPlayer(_videoController!),
            if (!value.isPlaying)
              Container(
                color: Colors.black.withValues(alpha: 0.28),
                alignment: Alignment.center,
                child: Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isEnded ? Icons.replay_rounded : Icons.play_arrow_rounded,
                    color: primaryColor,
                    size: 32.sp,
                  ),
                ),
              ),
          ],
        ),
      );
    }
    if (videoUrl.isEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            Assets.v2.images.imgDoctorIntroThumb.path,
            fit: BoxFit.cover,
          ),
          Container(
            color: Colors.black.withValues(alpha: 0.48),
            alignment: Alignment.center,
            padding: EdgeInsets.all(16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.play_circle_outline_rounded,
                  color: Colors.white,
                  size: 40.sp,
                ),
                8.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.doctorVideoRemoteConfigPlaceholder,
                  'Doctor welcome video will play here as soon as the video link is published in remote config.',
                ).appText(
                  fontSize: 12.5,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  textAlign: TextAlign.center,
                  height: 1.35,
                ),
              ],
            ),
          ),
        ],
      );
    }
    if (_hasError) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppLocale.tr(
                context,
                LocaleKeys.couldNotLoadVideoInApp,
                'Could not load the video inside the app right now.',
              ).appText(
                fontSize: 13,
                color: Colors.white,
                textAlign: TextAlign.center,
              ),
              10.spaceH,
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                ),
                onPressed: () {
                  final Uri? uri = Uri.tryParse(videoUrl);
                  if (uri != null) {
                    launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.openVideoLinkAction,
                      'Open video link',
                    ).appText(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
