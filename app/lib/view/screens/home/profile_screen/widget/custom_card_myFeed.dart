import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/utils/app_colors/app_colors.dart';
import 'package:hide_and_squeaks/utils/app_icons/app_icons.dart';
import 'package:hide_and_squeaks/view/components/custom_image/custom_image.dart';
import 'package:hide_and_squeaks/view/components/custom_text/custom_text.dart';
import 'package:hide_and_squeaks/view/screens/home/profile_screen/controller/my_video_feed_controller.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../model/my_feed_video_model.dart';

class CustomMyFeedCard extends StatefulWidget {
  const CustomMyFeedCard({
    super.key,
    required this.video,
  });

  final MyVideoFeed video;

  @override
  State<CustomMyFeedCard> createState() => _CustomMyFeedCardState();
}

class _CustomMyFeedCardState extends State<CustomMyFeedCard> {
  VideoPlayerController? _videoController;
  bool isPlaying = false;
  bool isVideoLoading = true;
  bool _showPlayPauseIcon = false;

  late final MyVideoFeedController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<MyVideoFeedController>();

    _videoController =
    VideoPlayerController.network(widget.video.videoUrl ?? '')
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => isVideoLoading = false);
      }).catchError((error) {
        debugPrint("❌ Video initialization error: $error");
        if (mounted) setState(() => isVideoLoading = false);
      });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  void _playVideo() {
    if (_videoController?.value.isInitialized != true || isPlaying) return;
    _videoController!.play();
    _videoController!.setLooping(true);
    setState(() => isPlaying = true);
  }

  void _pauseVideo() {
    if (_videoController?.value.isInitialized != true || !isPlaying) return;
    _videoController!.pause();
    setState(() => isPlaying = false);
  }

  void _togglePlayPause() {
    if (_videoController?.value.isInitialized != true) return;
    setState(() => _showPlayPauseIcon = true);

    if (isPlaying) _pauseVideo();
    else _playVideo();

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _showPlayPauseIcon = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key(widget.video.id ?? ''),
      onVisibilityChanged: (info) {
        if (!mounted || isVideoLoading) return;
        final visible = info.visibleFraction * 100 > 70;
        if (visible) _playVideo();
        else _pauseVideo();
      },
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Video
              SizedBox(
                height: MediaQuery.sizeOf(context).height / 1.8,
                width: double.infinity,
                child: isVideoLoading
                    ? const Center(
                    child: CircularProgressIndicator(color: Colors.white))
                    : (_videoController?.value.isInitialized == true)
                    ? FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _videoController!.value.size.width,
                    height: _videoController!.value.size.height,
                    child: VideoPlayer(_videoController!),
                  ),
                )
                    : const Center(
                    child: Icon(
                      Icons.error_outline,
                      color: Colors.white,
                      size: 40,
                    )),
              ),

              // Gradient overlay
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black54, Colors.transparent],
                      stops: [0.0, 0.4],
                    ),
                  ),
                ),
              ),

              // Play/Pause icon
              Positioned.fill(
                child: GestureDetector(
                  onTap: _togglePlayPause,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _showPlayPauseIcon ? 1.0 : 0.0,
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 50,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom info (user + caption)
              Positioned(
                left: 12.w,
                right: 80.w,
                bottom: 18.h,
                child: GestureDetector(
                  onTap: () {},
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomText(
                        text: "",
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2.h),
                      CustomText(
                        text: widget.video.title ?? "",
                        fontSize: 24.sp,
                        fontWeight: FontWeight.w400,
                        color: Colors.white70,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),

              // Right action buttons
              Positioned(
                right: 12.w,
                bottom: 40.h,
                child: Obx(() {
                  final isLiked = controller.isPostLiked(widget.video.id ?? '');
                  final isDisliked =
                  controller.isPostDisliked(widget.video.id ?? '');
                  final isShared =
                  controller.isPostShared(widget.video.id ?? '');
                  final likeCount =
                      controller.postLikeCounts[widget.video.id ?? ''] ??
                          widget.video.like ??
                          0;

                  return Column(
                    children: [
                      _buildActionButton(
                        onTap: () =>
                            controller.likeVideo(widget.video.id ?? ''),
                        iconSrc: AppIcons.like,
                        count: likeCount,
                        color: isLiked
                            ? AppColors.red.withOpacity(0.8)
                            : Colors.black.withOpacity(0.4),
                        isActive: isLiked,
                      ),
                      SizedBox(height: 12.h),
                      _buildActionButton(
                        onTap: () =>
                            controller.dislikeVideo(widget.video.id ?? ''),
                        iconSrc: AppIcons.unlike,
                        count: controller
                            .postDislikeCounts[widget.video.id ?? ''] ??
                            0,
                        color: isDisliked
                            ? Colors.blue.withOpacity(0.8)
                            : Colors.black.withOpacity(0.4),
                        isActive: isDisliked,
                      ),
                      SizedBox(height: 12.h),
                      _buildActionButton(
                        onTap: () => controller.shareVideo(
                            widget.video.id ?? '', widget.video.videoUrl ?? ''),
                        iconSrc: AppIcons.share,
                        count: 0, // API share count if available
                        color: isShared
                            ? Colors.green.withOpacity(0.8)
                            : Colors.black.withOpacity(0.4),
                        isActive: isShared,
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback onTap,
    required String iconSrc,
    required int count,
    required Color color,
    bool isActive = false,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.all(isActive ? 10.w : 8.w),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: isActive
                  ? [
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 10,
                  spreadRadius: 2,
                )
              ]
                  : [],
            ),
            child: CustomImage(
              imageSrc: iconSrc,
              height: 24.h,
              width: 24.w,
              imageColor: Colors.white,
            ),
          ),
        ),
        SizedBox(height: 4.h),
        CustomText(
          text: count > 999 ? '${(count / 1000).toStringAsFixed(1)}k' : '$count',
          fontSize: 13.sp,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ],
    );
  }
}
