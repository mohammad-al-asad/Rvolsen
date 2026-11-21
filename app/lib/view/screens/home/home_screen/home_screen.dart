import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:flutter_svg/flutter_svg.dart'; // Not used directly
import 'package:get/get.dart';
import 'package:hide_and_squeaks/utils/app_colors/app_colors.dart';
import 'package:hide_and_squeaks/utils/app_icons/app_icons.dart';
import 'package:hide_and_squeaks/utils/app_images/app_images.dart';
import 'package:hide_and_squeaks/view/screens/home/home_screen/controller/audio_controller.dart';
import 'package:hide_and_squeaks/view/screens/home/home_screen/controller/home_controller.dart';
import 'package:hide_and_squeaks/view/screens/home/home_screen/widget/show_delete_dialog.dart';
import 'package:hide_and_squeaks/view/screens/navbar/navbar.dart';
import '../../../components/custom_image/custom_image.dart';
import '../../../components/custom_text/custom_text.dart';
import 'widget/custom_record_list.dart';
import 'widget/custom_sound_list.dart';

class HomeScreen extends StatefulWidget {
  HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final homeController = Get.put(HomeController());
  // Ensure AudioController is permanent or re-created correctly if needed elsewhere
  final audioController = Get.put(AudioController(), permanent: true);

  @override
  Widget build(BuildContext context) {
    debugPrint("Decibel level: ${audioController.decibelLevel.value}");
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          CustomImage(
            imageSrc: AppImages.backgroundImage,
            boxFit: BoxFit.fill,
            height: MediaQuery.sizeOf(context).height,
            width: MediaQuery.sizeOf(context).width,
            fit: BoxFit.cover,
          ),
          // Main Content Area
          SafeArea(
            // Ensures content is below status bar
            child: SingleChildScrollView(
              // Makes the entire screen scrollable if needed
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.w)
                    .copyWith(top: 20.h), // Adjusted top padding
                child: Column(
                  // Use Column for vertical layout
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo
                    Center(
                      child: CustomImage(
                        imageSrc: AppIcons.logo,
                        height: 100,
                        width: 100,
                      ),
                    ),
                    SizedBox(height: 10.h),

                    // Recording UI Section
                    Obx(() {
                      final isRec = audioController.isRecording.value;
                      final isUploading = audioController.isUploading.value;
                      final decibel = audioController.decibelLevel.value;

                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Animated waveform or SizedBox
                          Container(
                            // Wrap in container for consistent height
                            height: 80.h, // Fixed height
                            width: double.infinity,
                            child: isRec
                                ? AnimatedBuilder(
                                    animation:
                                        audioController.waveformController,
                                    builder: (context, _) {
                                      return CustomPaint(
                                        painter: _WaveformPainter(
                                          decibel,
                                          audioController
                                                  .waveformController.value *
                                              2 *
                                              3.1416,
                                        ),
                                      );
                                    },
                                  )
                                : SizedBox(), // Show SizedBox when not recording
                          ),

                          SizedBox(height: 20.h),

                          // Mic button
                          GestureDetector(
                            onTap: isUploading
                                ? null
                                : () => audioController.toggleRecording(),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Animated background circle
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  height: 100,
                                  width: 100,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isRec ? Colors.green : Colors.red,
                                    boxShadow: [
                                      BoxShadow(
                                        color: isRec
                                            ? Colors.greenAccent
                                                .withOpacity(0.4)
                                            : Colors.redAccent.withOpacity(0.4),
                                        blurRadius: 20,
                                        spreadRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                                // Icon (Mic/Stop)
                                Icon(
                                  isRec ? Icons.stop : Icons.mic,
                                  color: Colors.white,
                                  size: 50,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 10.h),

                          // Uploading Indicator or SizedBox
                          Container(
                            // Wrap in container for consistent height
                            height: 50.h, // Approx height of indicator
                            child: isUploading
                                ? const Center(
                                    child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ))
                                : SizedBox(),
                          ),
                        ],
                      );
                    }),
                    SizedBox(height: 10.h), // Space before divider

                    // Divider
                    Divider(thickness: .6, color: AppColors.white),
                    SizedBox(height: 20.h),

                    // Playback Controls
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(2.0),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center, // Better spacing
                          children: [
                            // Shuffle Button
                            Expanded(
                              child: Obx(() => AnimatedMusicIcon(
                                    icon: AppIcons
                                        .play, // Assuming this is shuffle
                                    onTap: () =>
                                        audioController.toggleShuffle(),
                                    isActive:
                                        audioController.isShuffleEnabled.value,
                                  )),
                            ),
                            // Previous Button
                            Expanded(
                                child: AnimatedMusicIcon(
                              icon: AppIcons.play2,
                              onTap: () => audioController.playPrevious(),
                            )),

                            // Play/Pause Button
                            Expanded(
                              flex: 1,
                              child: Obx(() => AnimatedMusicIcon(
                                    icon: audioController.isPlaying.value
                                        ? AppIcons.play0
                                        : AppIcons
                                            .play1, // Assuming play0=Pause, play1=Play
                                    onTap: () =>
                                        audioController.playFromMainButton(),
                                    isActive: audioController.isPlaying
                                        .value, // Highlight if playing
                                  )),
                            ),
                            // Next Button
                            Expanded(
                                child: AnimatedMusicIcon(
                              icon: AppIcons.play3,
                              onTap: () => audioController.playNext(),
                            )),
                            // Repeat Button
                            Expanded(
                              child: Obx(() => AnimatedMusicIcon(
                                    icon: AppIcons
                                        .play4, // Assuming this is repeat
                                    onTap: () => audioController.toggleRepeat(),
                                    isActive:
                                        audioController.isRepeatEnabled.value,
                                  )),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 10.h), // Space after controls

                    // Tab Bar Section
                    Container(
                      height: 40.h,
                      width: screenWidth, // Use full width
                      decoration: BoxDecoration(
                          color: AppColors.navbar2,
                          borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(10.r),
                              topRight:
                                  Radius.circular(10.r)) // Use .r for radius
                          ),
                      child: Obx(() => Row(
                            // Use Obx here to rebuild Row on index change
                            mainAxisAlignment: MainAxisAlignment
                                .spaceAround, // Distribute space
                            children: List.generate(
                              homeController.livrayTypeList.length,
                              (index) => Expanded(
                                // Ensure tabs take equal space
                                child: GestureDetector(
                                  onTap: () {
                                    homeController.currentIndex.value = index;
                                    // No need for homeController.update(); with Obx
                                  },
                                  child: Container(
                                    alignment: Alignment.center,
                                    height: 40.h, // Match parent height
                                    decoration: BoxDecoration(
                                      // Optional: Add indicator for selected tab later if needed
                                      borderRadius: BorderRadius.all(
                                          Radius.circular(10.r)), // Use .r
                                      color: Colors
                                          .transparent, // Keep background consistent
                                    ),
                                    child: CustomText(
                                      text:
                                          homeController.livrayTypeList[index],
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w500,
                                      color:
                                          homeController.currentIndex.value ==
                                                  index
                                              ? AppColors.red // Selected color
                                              : AppColors
                                                  .white_50, // Unselected color
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )),
                    ),

                    // Conditional List Views Section
                    Obx(() {
                      // Determine which list to show based on the current index
                      bool showSoundLibrary =
                          homeController.currentIndex.value == 0;

                      return Container(
                        height: 450.h, // Fixed height for list + pagination
                        width: screenWidth, // Use full width
                        decoration: BoxDecoration(
                          color: AppColors.navbar2,
                          // Optional: Add bottom radius if needed
                          // borderRadius: BorderRadius.only(bottomLeft: Radius.circular(10.r), bottomRight: Radius.circular(10.r))
                        ),
                        child: showSoundLibrary
                            ? _buildSoundLibraryList(
                                audioController) // Build Sound Library UI
                            : _buildRecordLibraryList(
                                audioController), // Build Record Library UI
                      );
                    }),
                    SizedBox(
                        height:
                            20.h), // Add some bottom padding within scroll view
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      // Keep bottom navigation bar outside the scroll view
      bottomNavigationBar:
          Navbar(currentIndex: 0), // Home is 0
    );
  }

// ===================================
// ⭐️ NEW: Helper Widget for Sound Library List + Pagination
// ===================================
  Widget _buildSoundLibraryList(AudioController controller) {
    return Obx(() => RefreshIndicator(
          color: AppColors.red,
          backgroundColor: AppColors.white,
          onRefresh: () async => await controller.fetchSoundLibraryPage(1),
          child: Column(
            children: [
              // Top Bar (Title + Refresh)
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: 20.w, vertical: 5.h), // Adjusted padding
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CustomText(
                      text: "Sound Library",
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                    IconButton(
                      icon: Icon(Icons.refresh,
                          color: AppColors.red,
                          size: 26.sp), // Use .sp for font/icon size
                      onPressed: () async =>
                          await controller.fetchSoundLibraryPage(1),
                    ),
                  ],
                ),
              ),

              // List or Loading/Empty State
              Expanded(
                // Make the list take available space
                child: controller.isFetchingSoundLibrary.value
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.red),
                      )
                    : controller.soundLibrary.isEmpty
                        ? Center(
                            child: CustomText(
                              text: "No Music found",
                              fontSize: 14.sp,
                              color: AppColors.white_50,
                            ),
                          )
                        : ListView.builder(
                            // physics: const NeverScrollableScrollPhysics(), // Allow scrolling if needed, but pagination is primary
                            shrinkWrap:
                                true, // Important if inside another scroll view
                            itemCount: controller.soundLibrary.length,
                            itemBuilder: (context, index) {
                              final data = controller.soundLibrary[index];
                              return CustomSoundList(
                                soundName:
                                    "Sound ${(controller.soundLibraryCurrentPage.value - 1) * controller.soundLibraryLimit + index + 1}", // Display global index
                                onPlay: () async => await controller
                                    .playOrPauseSoundLibraryAudio(
                                        index, data.audioUrl),
                                index: index,
                                audioController: controller,
                              );
                            },
                          ),
              ),

              // Pagination Controls
              if (!controller.isFetchingSoundLibrary.value &&
                  controller.soundLibraryTotalPages.value > 1)
                _buildPaginationControls(
                  currentPage: controller.soundLibraryCurrentPage.value,
                  totalPages: controller.soundLibraryTotalPages.value,
                  onPageChanged: (page) =>
                      controller.fetchSoundLibraryPage(page),
                ),
              if (controller.isFetchingSoundLibrary.value &&
                  controller.soundLibraryTotalPages.value <= 1)
                SizedBox(
                    height: 50
                        .h), // Placeholder height when loading and no pagination needed
            ],
          ),
        ));
  }

// ===================================
// ⭐️ NEW: Helper Widget for Record Library List + Pagination
// ===================================
  Widget _buildRecordLibraryList(AudioController controller) {
    return Obx(() => RefreshIndicator(
          color: AppColors.red,
          backgroundColor: AppColors.white,
          onRefresh: () async => await controller.fetchMyRecordingsPage(1),
          child: Column(
            children: [
              // Top Bar (Title + Refresh)
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: 20.w, vertical: 5.h), // Adjusted padding
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CustomText(
                      text: "My Record Library",
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                    IconButton(
                      icon: Icon(Icons.refresh,
                          color: AppColors.red, size: 26.sp), // Use .sp
                      onPressed: () async =>
                          await controller.fetchMyRecordingsPage(1),
                    ),
                  ],
                ),
              ),

              // List or Loading/Empty State
              Expanded(
                // Make the list take available space
                child: controller
                        .isFetchingRecordings.value // Use correct loading state
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.red),
                      )
                    : controller.myRecordings.isEmpty
                        ? Center(
                            child: CustomText(
                              text: "No recordings found 😔",
                              fontSize: 14.sp,
                              color: AppColors.white_50,
                            ),
                          )
                        : ListView.builder(
                            // physics: const BouncingScrollPhysics(), // Allow scrolling
                            shrinkWrap: true,
                            itemCount: controller.myRecordings.length,
                            itemBuilder: (context, index) {
                              final data = controller.myRecordings[index];
                              final formattedDate = data.createdAt != null
                                  ? "${data.createdAt!.day.toString().padLeft(2, '0')}.${data.createdAt!.month.toString().padLeft(2, '0')}.${data.createdAt!.year} - "
                                      "${data.createdAt!.hour.toString().padLeft(2, '0')}:${data.createdAt!.minute.toString().padLeft(2, '0')} pm"
                                  : "Unknown date";

                              return CustomRecordList(
                                index: index,
                                audioController: controller,
                                recordName:
                                    "Recording ${(controller.recordLibraryCurrentPage.value - 1) * controller.recordLibraryLimit + index + 1}", // Display global index
                                createdAt: formattedDate,
                                onPlay: () async =>
                                    await controller.playOrPauseRecordingAudio(
                                        index,
                                        data.audioUrl), // Use correct play function
                                onDelete: () {
                                  Get.dialog(
                                    DeleteDialogWidget(
                                      title: "Delete Recording?",
                                      description:
                                          "Do you really want to delete this recording?",
                                      onConfirm: () async {
                                        await controller.deleteAudioAt(index);
                                        // Snackbar is shown in the controller after successful delete
                                      },
                                    ),
                                    barrierDismissible: true,
                                    barrierColor: Colors.black54,
                                  );
                                },
                              );
                            },
                          ),
              ),

              // Pagination Controls (similar to Sound Library)
              if (!controller.isFetchingRecordings.value &&
                  controller.recordLibraryTotalPages.value > 1)
                _buildPaginationControls(
                  currentPage: controller.recordLibraryCurrentPage.value,
                  totalPages: controller.recordLibraryTotalPages.value,
                  onPageChanged: (page) =>
                      controller.fetchMyRecordingsPage(page),
                ),
              if (controller.isFetchingRecordings.value &&
                  controller.recordLibraryTotalPages.value <= 1)
                SizedBox(height: 50.h), // Placeholder height
            ],
          ),
        ));
  }

// ===================================
// ⭐️ NEW: Reusable Pagination Widget
// ===================================
  Widget _buildPaginationControls({
    required int currentPage,
    required int totalPages,
    required ValueChanged<int> onPageChanged,
  }) {
    int displayPage = currentPage -
        0; // Show 0-based index if desired, otherwise use currentPage directly
    int displayTotalPages = totalPages - 0;

    // Determine start and end page numbers to display
    int startPage = max(0, displayPage - 1);
    int endPage = min(displayTotalPages - 1, displayPage + 1);

    // Adjust if near the beginning or end
    if (displayPage == 0) {
      endPage = min(displayTotalPages - 1, 2);
    }
    if (displayPage == displayTotalPages - 1) {
      startPage = max(0, displayTotalPages - 3);
    }

    return Container(
      height: 50.h, // Fixed height for pagination controls
      padding:
          EdgeInsets.symmetric(horizontal: 10.w), // Reduced horizontal padding
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center, // Center the controls
        children: [
          // Previous Button
          IconButton(
            icon: Icon(Icons.arrow_back_ios,
                color: currentPage > 1 ? AppColors.white : Colors.grey,
                size: 18.sp),
            onPressed:
                currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
            padding: EdgeInsets.zero, // Remove default padding
            constraints: BoxConstraints(), // Remove default constraints
          ),

          // Page Numbers (e.g., 0, 1, 2, ...)
          // Show '...' if far from beginning
          if (startPage > 0) ...[
            _buildPageNumber(0, currentPage, onPageChanged),
            if (startPage > 1)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: CustomText(
                    text: "...", color: Colors.grey, fontSize: 14.sp),
              ),
          ],

          for (int i = startPage; i <= endPage; i++)
            _buildPageNumber(i, currentPage, onPageChanged),

          // Show '...' if far from end
          if (endPage < displayTotalPages - 1) ...[
            if (endPage < displayTotalPages - 2)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: CustomText(
                    text: "...", color: Colors.grey, fontSize: 14.sp),
              ),
            _buildPageNumber(displayTotalPages - 1, currentPage, onPageChanged),
          ],

          // Next Button
          IconButton(
            icon: Icon(Icons.arrow_forward_ios,
                color: currentPage < totalPages ? AppColors.white : Colors.grey,
                size: 18.sp),
            onPressed: currentPage < totalPages
                ? () => onPageChanged(currentPage + 1)
                : null,
            padding: EdgeInsets.zero, // Remove default padding
            constraints: BoxConstraints(), // Remove default constraints
          ),
        ],
      ),
    );
  }

// Helper for building individual page number buttons
  Widget _buildPageNumber(
      int pageIndex, int currentPage, ValueChanged<int> onPageChanged) {
    bool isCurrent = (pageIndex + 1) == currentPage;
    return InkWell(
      onTap: () => onPageChanged(pageIndex + 1), // API uses 1-based index
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 4.w),
        padding: EdgeInsets.symmetric(
            horizontal: 8.w, vertical: 4.h), // Adjust padding
        decoration: BoxDecoration(
            color:
                isCurrent ? AppColors.red.withOpacity(0.7) : Colors.transparent,
            borderRadius: BorderRadius.circular(4.r),
            border: isCurrent
                ? null
                : Border.all(
                    color: AppColors.white_50.withOpacity(0.5), width: 1)),
        child: CustomText(
          text: "$pageIndex", // Display 0-based index
          color: isCurrent ? AppColors.white : AppColors.white_50,
          fontSize: 14.sp,
          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
} // End of _HomeScreenState

// Keep _WaveformPainter and AnimatedMusicIcon classes as they were
//=========================WIDGETS================================
//==========================Animated WaveForms====================================
class _WaveformPainter extends CustomPainter {
  final double decibel;
  final double time;
  _WaveformPainter(this.decibel, this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.redAccent, Colors.red],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;

    final glowPaint = Paint()
      ..color = Colors.redAccent.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final barCount = 70; // number of bars across the width
    final midY = size.height / 2;

    // normalize sound
    final normalized = (decibel.abs() / 60).clamp(0.1, 1.0);
    final amplitude = normalized * 60;

    for (int i = 0; i < barCount; i++) {
      // wave motion + some random pulse
      final wave =
          sin((i / barCount * 3.14 * 2) + (time * 0.5)) * amplitude * 0.6 +
              amplitude * Random().nextDouble() * 0.2;

      final height = wave.abs();
      final x = i * (size.width / barCount);

      // draw glowing red bars
      canvas.drawLine(
          Offset(x, midY - height), Offset(x, midY + height), glowPaint);
      canvas.drawLine(
          Offset(x, midY - height), Offset(x, midY + height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.decibel != decibel || oldDelegate.time != time;
  }
}

class AnimatedMusicIcon extends StatefulWidget {
  final String icon;
  final VoidCallback? onTap;
  final bool isActive; // ✅ Add this

  const AnimatedMusicIcon({
    required this.icon,
    this.onTap,
    this.isActive = false, // ✅ Default false
    super.key,
  });

  @override
  State<AnimatedMusicIcon> createState() => _AnimatedMusicIconState();
}

class _AnimatedMusicIconState extends State<AnimatedMusicIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  void _onTapDown(_) => _controller.forward();
  void _onTapUp(_) => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // ✅ Active state highlight
            color: Colors.transparent,
            border: null,
          ),
          child: CustomImage(
            imageSrc: widget.icon,
            // ✅ Active state icon color
            imageColor: widget.isActive ? null : null,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
