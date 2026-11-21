import 'dart:io';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:hide_and_squeaks/service/api_client.dart';
import 'package:hide_and_squeaks/utils/ToastMsg/toast_message.dart';
import 'package:hide_and_squeaks/service/api_url.dart';
import 'package:hide_and_squeaks/view/screens/home/profile_screen/profile_screen.dart';

class VideoController extends GetxController {
  RxBool isVideoPicking = false.obs;
  Rx<File?> selectedVideo = Rx<File?>(null);
  RxBool videoUploadLoading = false.obs;
  RxBool isLoadingPreview = false.obs; // ✅ Preview loading state

  VideoPlayerController? videoPlayerController;
  ChewieController? chewieController;

  /// ===============================
  /// 📂 Pick video from gallery
  /// ===============================
  Future<void> pickVideoFile() async {
    try {
      isVideoPicking.value = true;

      final result = await FilePicker.platform.pickFiles(type: FileType.video);

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);

        // 🗑️ পুরানো controller dispose করুন BEFORE নতুন video set করার
        await disposeVideoPlayer();

        // 🎬 নতুন video set করুন
        selectedVideo.value = file;

        // ✅ Show loading state
        isLoadingPreview.value = true;

        // ⏳ 5 second delay
        await Future.delayed(const Duration(seconds: 5));

        // 🎥 Initialize video preview
        await initializeVideoPlayer(file);

        // ✅ Hide loading state
        isLoadingPreview.value = false;
      } else {
        showCustomSnackBar("❌ No video selected", isError: true);
      }
    } catch (e) {
      debugPrint("Video pick error: $e");
      showCustomSnackBar("⚠️ Failed to pick video", isError: true);
      isLoadingPreview.value = false;
    } finally {
      isVideoPicking.value = false;
    }
  }

  /// ===============================
  /// 🎥 Initialize video preview
  /// ===============================
  Future<void> initializeVideoPlayer(File file) async {
    try {
      // Video player controller initialize
      videoPlayerController = VideoPlayerController.file(file);
      await videoPlayerController!.initialize();

      // Chewie controller initialize
      chewieController = ChewieController(
        videoPlayerController: videoPlayerController!,
        autoPlay: false,
        looping: false,
        aspectRatio: videoPlayerController!.value.aspectRatio,
        errorBuilder: (context, errorMessage) {
          return Center(
            child: Text(
              errorMessage,
              style: const TextStyle(color: Colors.white),
            ),
          );
        },
      );

      // ✅ Force UI update for Obx
      selectedVideo.refresh();
    } catch (e) {
      debugPrint("Video player init error: $e");
      showCustomSnackBar("⚠️ Failed to load video preview", isError: true);
    }
  }

  /// ===============================
  /// 🗑️ Dispose Video Player
  /// ===============================
  Future<void> disposeVideoPlayer() async {
    try {
      // Chewie dispose first
      chewieController?.dispose();
      chewieController = null;

      // Then video player
      await videoPlayerController?.dispose();
      videoPlayerController = null;
    } catch (e) {
      debugPrint("Dispose error: $e");
    }
  }

  /// ===============================
  /// 🚀 Upload selected video + title
  /// ===============================
  Future<void> uploadVideoWithTitle({required String title}) async {
    if (selectedVideo.value == null) {
      showCustomSnackBar("⚠️ Please select a video first", isError: true);
      return;
    }

    if (title.trim().isEmpty) {
      showCustomSnackBar("⚠️ Please enter video title", isError: true);
      return;
    }

    try {
      videoUploadLoading.value = true;

      Map<String, String> body = {"data": '{"title":"$title"}'};

      var response = await ApiClient.postMultipartData(
        ApiUrl.videoUpload,
        body,
        multipartBody: [MultipartBody('files', selectedVideo.value!)],
      );

      debugPrint("🎬 Upload Response: ${response.statusCode}");
      debugPrint("Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        showCustomSnackBar("✅ Video uploaded successfully", isError: false);

        // Clear করার আগে dispose করুন
        await clearSelectedVideo();

        Get.to(() => ProfileScreen());
      } else {
        showCustomSnackBar("❌ Failed to upload video", isError: true);
      }
    } catch (e) {
      debugPrint("🚨 Upload error: $e");
      showCustomSnackBar("⚠️ Error uploading video", isError: true);
    } finally {
      videoUploadLoading.value = false;
    }
  }

  
  /// ===============================
  /// 🗑️ Clear Selected Video
  /// ===============================
  Future<void> clearSelectedVideo() async {
    await disposeVideoPlayer();
    selectedVideo.value = null;
    isLoadingPreview.value = false;
  }

  /// ===============================
  /// 🔴 Controller dispose on screen close
  /// ===============================
  @override
  void onClose() {
    disposeVideoPlayer();
    super.onClose();
  }
}
