import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/helper/images_handle/image_handle.dart';
import 'package:hide_and_squeaks/utils/app_colors/app_colors.dart';
import 'package:hide_and_squeaks/utils/app_icons/app_icons.dart';
import 'package:hide_and_squeaks/view/components/custom_image/custom_image.dart';
import 'package:hide_and_squeaks/view/components/custom_text/custom_text.dart';
import 'package:hide_and_squeaks/view/screens/home/social_screen/controller/social_controller.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:visibility_detector/visibility_detector.dart';

class CustomSocialCard extends StatefulWidget {
  const CustomSocialCard({
    super.key,
    required this.videoUrl,
    required this.id,
    required this.profileImage,
    required this.userName,
    required this.timeAgo,
    required this.caption,
    required this.likeCount,
    required this.dislikeCount,
    required this.shareCount,
    required this.onProfileTap,
    required this.onLikeTap,
    required this.onDislikeTap,
    required this.onShareTap,
  });

  final String videoUrl;
  final String id;
  final String profileImage;
  final String userName;
  final String timeAgo;
  final String caption;
  final int likeCount;
  final int dislikeCount;
  final int shareCount;

  final VoidCallback onProfileTap;
  final VoidCallback onLikeTap;
  final VoidCallback onDislikeTap;
  final VoidCallback onShareTap;

  @override
  State<CustomSocialCard> createState() => _CustomSocialCardState();
}

class _CustomSocialCardState extends State<CustomSocialCard> {
  VideoPlayerController? _videoController;
  bool isPlaying = false;
  bool isVideoLoading = true;
  bool _showPlayPauseIcon = false;

  // ✅ Get controller instance
  late final SocialFeedController controller;

  @override
  void initState() {
    super.initState();

    // ✅ Initialize controller
    controller = Get.find<SocialFeedController>();

    _videoController = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    )..initialize().then((_) {
      if (!mounted) return;
      setState(() {
        isVideoLoading = false;
      });
    }).catchError((error) {
      debugPrint("❌ Video initialization error: $error");
      if (mounted) {
        setState(() {
          isVideoLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  void _playVideo() {
    if (_videoController == null ||
        !_videoController!.value.isInitialized ||
        isPlaying) return;
    _videoController!.play();
    _videoController!.setLooping(true);
    if (mounted) {
      setState(() {
        isPlaying = true;
      });
    }
  }

  void _pauseVideo() {
    if (_videoController == null ||
        !_videoController!.value.isInitialized ||
        !isPlaying) return;
    _videoController!.pause();
    if (mounted) {
      setState(() {
        isPlaying = false;
      });
    }
  }

  void _togglePlayPause() {
    if (_videoController == null || !_videoController!.value.isInitialized) {
      return;
    }

    setState(() {
      _showPlayPauseIcon = true;
      if (isPlaying) {
        _pauseVideo();
      } else {
        _playVideo();
      }
    });

    // Hide the icon after a short delay
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _showPlayPauseIcon = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key(widget.id),
      onVisibilityChanged: (visibilityInfo) {
        if (!mounted || isVideoLoading) return;

        var visiblePercentage = visibilityInfo.visibleFraction * 100;
        if (visiblePercentage > 70) {
          _playVideo();
        } else {
          _pauseVideo();
        }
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
              /// 🎬 Background Video
              SizedBox(
                height: MediaQuery.sizeOf(context).height / 1.8,
                width: double.infinity,
                child: isVideoLoading
                    ? const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
                )
                    : _videoController!.value.isInitialized
                    ? FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _videoController!.value.size.width,
                    height: _videoController!.value.size.height,
                    child: VideoPlayer(_videoController!),
                  ),
                )
                    : Center(
                  child: Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),

              /// 🌈 Dark gradient overlay (bottom fade)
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

              /// ⏯️ Play/Pause Icon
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

              /// 👤 Bottom info (Profile, caption)
              Positioned(
                left: 12.w,
                right: 80.w,
                bottom: 18.h,
                child: GestureDetector(
                  onTap: widget.onProfileTap,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipOval(
                        child: Image.network(
                          ImageHandler.imagesHandle(widget.profileImage),
                          height: 45.h,
                          width: 45.w,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 45.h,
                              width: 45.w,
                              color: Colors.grey,
                              child: Icon(Icons.person, color: Colors.white),
                            );
                          },
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomText(
                              text: widget.userName,
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 2.h),
                            CustomText(
                              text: widget.caption,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w400,
                              color: Colors.white70,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.left,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              /// 💙 Right side: like, dislike, share (with Obx for reactive updates)
              Positioned(
                right: 12.w,
                bottom: 40.h,
                child: Obx(() {
                  // ✅ Get reactive states from controller
                  final isLiked = controller.isPostLiked(widget.id);
                  final isDisliked = controller.isPostDisliked(widget.id);
                  final isShared = controller.isPostShared(widget.id);

                  // ✅ Get dynamic counts
                  final likeCount = controller.postLikeCounts[widget.id] ?? widget.likeCount;
                  final dislikeCount = controller.postDislikeCounts[widget.id] ?? widget.dislikeCount;

                  return Column(
                    children: [
                      // 👍 Like Button
                      _buildActionButton(
                        onTap: () => controller.likePost(widget.id),
                        iconSrc: AppIcons.like,
                        count: likeCount,
                        color: isLiked
                            ? AppColors.red.withOpacity(0.8)
                            : Colors.black.withOpacity(0.4),
                        isActive: isLiked,
                      ),

                      SizedBox(height: 12.h),

                      // 👎 Dislike Button
                      _buildActionButton(
                        onTap: () => controller.dislikePost(widget.id),
                        iconSrc: AppIcons.unlike,
                        count: dislikeCount,
                        color: isDisliked
                            ? Colors.blue.withOpacity(0.8)
                            : Colors.black.withOpacity(0.4),
                        isActive: isDisliked,
                      ),

                      SizedBox(height: 12.h),

                      // 🔗 Share Button
                      _buildActionButton(
                        onTap: () {
                          controller.shareVideo(widget.id, widget.videoUrl);
                        },
                        iconSrc: AppIcons.share,
                        count: widget.shareCount,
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

  /// ✨ Build Action Button Widget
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
                ),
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
          text: count > 999
              ? '${(count / 1000).toStringAsFixed(1)}k'
              : count.toString(),
          fontSize: 13.sp,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ],
    );
  }
}