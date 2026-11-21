import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/view/screens/home/profile_screen/controller/profile_controller.dart';
import 'package:hide_and_squeaks/service/api_client.dart';
import 'package:hide_and_squeaks/service/api_url.dart';
import 'package:hide_and_squeaks/utils/ToastMsg/toast_message.dart';
import 'package:hide_and_squeaks/view/screens/home/profile_screen/model/my_feed_video_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyVideoFeedController extends GetxController {
  final ProfileController profileController = Get.find<ProfileController>();

  /// ================= SHARED PREF KEYS =================
  static const String _likedPostsKey = 'my_liked_posts';
  static const String _dislikedPostsKey = 'my_disliked_posts';
  static const String _sharedPostsKey = 'my_shared_posts';

  /// ================= STATES =================
  RxBool isFeedLoading = false.obs;
  Rx<MyVideoFeedModel?> myVideoFeedModel = Rx<MyVideoFeedModel?>(null);
  var myVideos = <MyVideoFeed>[].obs;

  var likedPosts = <String, bool>{}.obs;
  var dislikedPosts = <String, bool>{}.obs;
  var sharedPosts = <String, bool>{}.obs;

  var postLikeCounts = <String, int>{}.obs;
  var postDislikeCounts = <String, int>{}.obs;

  /// ================= INIT =================
  @override
  void onInit() {
    super.onInit();
    loadSavedReactions();
  }

  /// ================= LOAD SAVED REACTIONS =================
  Future<void> loadSavedReactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final likedPostsJson = prefs.getString(_likedPostsKey);
      if (likedPostsJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(likedPostsJson);
        likedPosts.value = decoded.map((key, value) => MapEntry(key, value as bool));
      }

      final dislikedPostsJson = prefs.getString(_dislikedPostsKey);
      if (dislikedPostsJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(dislikedPostsJson);
        dislikedPosts.value = decoded.map((key, value) => MapEntry(key, value as bool));
      }

      final sharedPostsJson = prefs.getString(_sharedPostsKey);
      if (sharedPostsJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(sharedPostsJson);
        sharedPosts.value = decoded.map((key, value) => MapEntry(key, value as bool));
      }

      debugPrint(
          "✅ [MY VIDEOS LOADED] Liked: ${likedPosts.length}, Disliked: ${dislikedPosts.length}, Shared: ${sharedPosts.length}");
    } catch (e) {
      debugPrint("❌ Failed to load saved reactions: $e");
    }
  }

  /// ================= SAVE REACTIONS =================
  Future<void> saveReactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_likedPostsKey, jsonEncode(likedPosts));
      await prefs.setString(_dislikedPostsKey, jsonEncode(dislikedPosts));
      await prefs.setString(_sharedPostsKey, jsonEncode(sharedPosts));
      debugPrint("💾 Reactions saved to SharedPreferences");
    } catch (e) {
      debugPrint("❌ Failed to save reactions: $e");
    }
  }

  /// ================= CHECK POST STATUS =================
  bool isPostLiked(String postId) => likedPosts[postId] ?? false;
  bool isPostDisliked(String postId) => dislikedPosts[postId] ?? false;
  bool isPostShared(String postId) => sharedPosts[postId] ?? false;

  /// ================= GET MY VIDEOS =================
  Future<void> getMyVideos() async {
    try {
      isFeedLoading.value = true;
      debugPrint("📡 Fetching my videos...");

      final response = await ApiClient.getData(ApiUrl.getAllMyVideos);

      if (response.body is Map<String, dynamic>) {
        myVideoFeedModel.value = MyVideoFeedModel.fromJson(response.body);
      } else if (response.body is String) {
        myVideoFeedModel.value = MyVideoFeedModel.fromJson(json.decode(response.body));
      } else {
        debugPrint("❌ Unknown response type: ${response.runtimeType}");
      }

      // Fill myVideos list from API (already has full videoUrl in model)
      myVideos.value = myVideoFeedModel.value?.data?.myVideoFeeds ?? [];

      // Initialize like counts
      for (var video in myVideos) {
        postLikeCounts[video.id ?? ""] = video.like ?? 0;
      }

      debugPrint("✅ Loaded ${myVideos.length} videos");
    } catch (e) {
      debugPrint("💥 Error loading videos: $e");
      showCustomSnackBar("Something went wrong while loading videos!");
      myVideos.clear();
    } finally {
      isFeedLoading.value = false;
    }
  }

  /// ================= LIKE VIDEO =================
  Future<void> likeVideo(String videoId) async {
    final wasLiked = likedPosts[videoId] ?? false;
    final wasDisliked = dislikedPosts[videoId] ?? false;

    likedPosts[videoId] = !wasLiked;

    if (likedPosts[videoId]! && wasDisliked) {
      dislikedPosts[videoId] = false;
      postDislikeCounts[videoId] = (postDislikeCounts[videoId] ?? 1) - 1;
    }

    postLikeCounts[videoId] = likedPosts[videoId]!
        ? (postLikeCounts[videoId] ?? 0) + 1
        : (postLikeCounts[videoId] ?? 1) - 1;

    await saveReactions();
    update();

    final body = {"videofileId": videoId, "isLiked": likedPosts[videoId]!};
    try {
      final response = await ApiClient.postData(ApiUrl.isLikeReact, jsonEncode(body));
      if (response.statusCode != 200 && response.statusCode != 201) {
        likedPosts[videoId] = wasLiked;
        postLikeCounts[videoId] = wasLiked
            ? (postLikeCounts[videoId] ?? 0) + 1
            : (postLikeCounts[videoId] ?? 1) - 1;
        await saveReactions();
        update();
        showCustomSnackBar("Failed to update like", isError: true);
      }
    } catch (e) {
      likedPosts[videoId] = wasLiked;
      postLikeCounts[videoId] = wasLiked
          ? (postLikeCounts[videoId] ?? 0) + 1
          : (postLikeCounts[videoId] ?? 1) - 1;
      await saveReactions();
      update();
      debugPrint("❌ Like API failed: $e");
    }
  }

  /// ================= DISLIKE VIDEO =================
  Future<void> dislikeVideo(String videoId) async {
    final wasLiked = likedPosts[videoId] ?? false;
    final wasDisliked = dislikedPosts[videoId] ?? false;

    dislikedPosts[videoId] = !wasDisliked;

    if (dislikedPosts[videoId]! && wasLiked) {
      likedPosts[videoId] = false;
      postLikeCounts[videoId] = (postLikeCounts[videoId] ?? 1) - 1;
    }

    postDislikeCounts[videoId] = dislikedPosts[videoId]!
        ? (postDislikeCounts[videoId] ?? 0) + 1
        : (postDislikeCounts[videoId] ?? 1) - 1;

    await saveReactions();
    update();

    final body = {"videofileId": videoId, "isDisliked": dislikedPosts[videoId]!};
    try {
      final response = await ApiClient.postData(ApiUrl.isDislikeReact, jsonEncode(body));
      if (response.statusCode != 200 && response.statusCode != 201) {
        dislikedPosts[videoId] = wasDisliked;
        postDislikeCounts[videoId] = wasDisliked
            ? (postDislikeCounts[videoId] ?? 0) + 1
            : (postDislikeCounts[videoId] ?? 1) - 1;
        await saveReactions();
        update();
        showCustomSnackBar("Failed to update dislike", isError: true);
      }
    } catch (e) {
      dislikedPosts[videoId] = wasDisliked;
      postDislikeCounts[videoId] = wasDisliked
          ? (postDislikeCounts[videoId] ?? 0) + 1
          : (postDislikeCounts[videoId] ?? 1) - 1;
      await saveReactions();
      update();
      debugPrint("❌ Dislike API failed: $e");
    }
  }

  /// ================= SHARE VIDEO =================
  Future<void> shareVideo(String videoId, String videoUrl) async {
    try {
      showCustomSnackBar("Preparing video to share...", isError: false);

      final tempDir = await getTemporaryDirectory();
      final videoPath =
          '${tempDir.path}/shared_video_${DateTime.now().millisecondsSinceEpoch}.mp4';
      await Dio().download(videoUrl, videoPath);

      final XFile videoFile = XFile(videoPath);
      await Share.shareXFiles([videoFile], text: "Check out this awesome video!");

      sharedPosts[videoId] = true;
      await saveReactions();
      update();

      await sharePost(videoId);
    } catch (e) {
      debugPrint("❌ Share failed: $e");
      showCustomSnackBar("Failed to share video", isError: true);
    }
  }

  Future<void> sharePost(String videoId) async {
    final body = {"videofileId": videoId};
    try {
      final response = await ApiClient.postData(ApiUrl.isShare, jsonEncode(body));
      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint("✅ Video shared successfully");
      }
    } catch (e) {
      debugPrint("❌ Share API failed: $e");
    }
  }

  /// ================= VIDEO THUMBNAIL =================
  Future<String?> generateThumbnail(String videoUrl) async {
    try {
      final tempDir = await getTemporaryDirectory();
      return await VideoThumbnail.thumbnailFile(
        video: videoUrl,
        thumbnailPath: tempDir.path,
        imageFormat: ImageFormat.PNG,
        maxHeight: 200,
        quality: 75,
      );
    } catch (e) {
      debugPrint("❌ Thumbnail generation failed: $e");
      return null;
    }
  }

  /// ================= RESET REACTIONS =================
  Future<void> resetReactions() async {
    likedPosts.clear();
    dislikedPosts.clear();
    sharedPosts.clear();
    postLikeCounts.clear();
    postDislikeCounts.clear();
    myVideos.clear();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_likedPostsKey);
    await prefs.remove(_dislikedPostsKey);
    await prefs.remove(_sharedPostsKey);

    debugPrint("🗑️ All reactions reset");
  }
}
