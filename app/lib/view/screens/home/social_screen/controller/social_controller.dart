import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hide_and_squeaks/service/api_client.dart';
import 'package:hide_and_squeaks/service/api_url.dart';
import 'package:hide_and_squeaks/utils/ToastMsg/toast_message.dart';
import 'package:hide_and_squeaks/view/screens/home/social_screen/model/social_model.dart';
import 'package:hide_and_squeaks/view/screens/home/social_screen/model/social_profile_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:dio/dio.dart';

class SocialFeedController extends GetxController {
  /// ===============================
  /// SHARED PREFERENCES KEYS
  /// ===============================
  static const String _likedPostsKey = 'liked_posts';
  static const String _dislikedPostsKey = 'disliked_posts';
  static const String _sharedPostsKey = 'shared_posts';

  /// ===============================
  /// STATES
  /// ===============================
  RxBool isFeedLoading = false.obs;
  Rx<SocialFeedModel?> socialFeedModel = Rx<SocialFeedModel?>(null);

  var likedPosts = <String, bool>{}.obs;
  var dislikedPosts = <String, bool>{}.obs;
  var sharedPosts = <String, bool>{}.obs;

  var postLikeCounts = <String, int>{}.obs;
  var postDislikeCounts = <String, int>{}.obs;

  /// ===============================
  /// INIT - Load saved reactions
  /// ===============================
  @override
  void onInit() {
    super.onInit();
    loadSavedReactions();
    getSocialFeeds(); // Auto-fetch feeds on startup
  }

  /// ===============================
  /// LOAD SAVED REACTIONS FROM SHARED PREFERENCES
  /// ===============================
  Future<void> loadSavedReactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load liked posts
      final likedPostsJson = prefs.getString(_likedPostsKey);
      if (likedPostsJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(likedPostsJson);
        likedPosts.value =
            decoded.map((key, value) => MapEntry(key, value as bool));
      }

      // Load disliked posts
      final dislikedPostsJson = prefs.getString(_dislikedPostsKey);
      if (dislikedPostsJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(dislikedPostsJson);
        dislikedPosts.value =
            decoded.map((key, value) => MapEntry(key, value as bool));
      }

      // Load shared posts
      final sharedPostsJson = prefs.getString(_sharedPostsKey);
      if (sharedPostsJson != null) {
        final Map<String, dynamic> decoded = jsonDecode(sharedPostsJson);
        sharedPosts.value =
            decoded.map((key, value) => MapEntry(key, value as bool));
      }

      debugPrint(
          "✅ [LOADED] Liked: ${likedPosts.length}, Disliked: ${dislikedPosts.length}, Shared: ${sharedPosts.length}");
    } catch (e) {
      debugPrint("❌ [ERROR] Failed to load saved reactions: $e");
    }
  }

  /// ===============================
  /// SAVE REACTIONS TO SHARED PREFERENCES
  /// ===============================
  Future<void> saveReactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save liked posts
      await prefs.setString(_likedPostsKey, jsonEncode(likedPosts));

      // Save disliked posts
      await prefs.setString(_dislikedPostsKey, jsonEncode(dislikedPosts));

      // Save shared posts
      await prefs.setString(_sharedPostsKey, jsonEncode(sharedPosts));

      debugPrint("💾 [SAVED] Reactions saved to SharedPreferences");
    } catch (e) {
      debugPrint("❌ [ERROR] Failed to save reactions: $e");
    }
  }

  /// ===============================
  /// CHECK IF POST IS LIKED
  /// ===============================
  bool isPostLiked(String postId) {
    return likedPosts[postId] ?? false;
  }

  /// ===============================
  /// CHECK IF POST IS DISLIKED
  /// ===============================
  bool isPostDisliked(String postId) {
    return dislikedPosts[postId] ?? false;
  }

  /// ===============================
  /// CHECK IF POST IS SHARED
  /// ===============================
  bool isPostShared(String postId) {
    return sharedPosts[postId] ?? false;
  }

  /// ===============================
  /// GET ALL SOCIAL FEEDS API
  /// ===============================
  Future<void> getSocialFeeds() async {
    try {
      isFeedLoading.value = true;
      debugPrint("📡 [GET FEEDS] Fetching social feed data...");

      final response = await ApiClient.getData(ApiUrl.getAllSocialFeeds);

      // Different response formats handled safely
      if (response.body is Map<String, dynamic>) {
        socialFeedModel.value =
            SocialFeedModel.fromJson(response.body as Map<String, dynamic>);
      } else if (response.body is String) {
        socialFeedModel.value =
            socialFeedModelFromJson(response.body as String);
      } else {
        debugPrint("❌ [ERROR] Unknown response type: ${response.runtimeType}");
      }

      // Initialize counts from API response
      if (socialFeedModel.value != null &&
          socialFeedModel.value?.data?.socialFeeds?.isNotEmpty == true) {
        for (var feed in socialFeedModel.value!.data!.socialFeeds!) {
          postLikeCounts[feed.id ?? ""] = feed.like ?? 0;
          postDislikeCounts[feed.id ?? ""] = feed.dislike ?? 0;
        }

        debugPrint(
            "✅ [SUCCESS] Feeds: ${socialFeedModel.value!.data!.socialFeeds!.length}");
      } else {
        debugPrint("⚠️ [INFO] No feeds found.");
      }
    } catch (e) {
      debugPrint("💥 [EXCEPTION] Social feed load error: $e");
      showCustomSnackBar("Something went wrong while loading feeds!");
    } finally {
      isFeedLoading.value = false;
    }
  }

  /// ===============================
  /// LIKE A POST
  /// ===============================
  Future<void> likePost(String postId) async {
    bool wasLiked = likedPosts[postId] ?? false;
    bool wasDisliked = dislikedPosts[postId] ?? false;

    // Toggle like
    likedPosts[postId] = !wasLiked;

    // Undo dislike if liked
    if (likedPosts[postId]! && wasDisliked) {
      dislikedPosts[postId] = false;
      // Decrease dislike count
      postDislikeCounts[postId] = (postDislikeCounts[postId] ?? 1) - 1;
    }

    // Update like count
    if (likedPosts[postId]!) {
      postLikeCounts[postId] = (postLikeCounts[postId] ?? 0) + 1;
    } else {
      postLikeCounts[postId] = (postLikeCounts[postId] ?? 1) - 1;
    }

    // Save to SharedPreferences
    await saveReactions();
    update();

    // API Call
    final body = {
      "videofileId": postId,
      "isLiked": likedPosts[postId]! // true = like, false = unlike
    };

    try {
      final response =
          await ApiClient.postData(ApiUrl.isLikeReact, jsonEncode(body));

      if (response.statusCode != 200 && response.statusCode != 201) {
        // Rollback on API failure
        likedPosts[postId] = wasLiked;
        if (wasLiked) {
          postLikeCounts[postId] = (postLikeCounts[postId] ?? 0) + 1;
        } else {
          postLikeCounts[postId] = (postLikeCounts[postId] ?? 1) - 1;
        }
        await saveReactions();
        update();
        showCustomSnackBar("Failed to update like status", isError: true);
      } else {
        debugPrint(
            "✅ [LIKE] Post ${likedPosts[postId]! ? 'liked' : 'unliked'}");
      }
    } catch (e) {
      // Rollback on error
      likedPosts[postId] = wasLiked;
      if (wasLiked) {
        postLikeCounts[postId] = (postLikeCounts[postId] ?? 0) + 1;
      } else {
        postLikeCounts[postId] = (postLikeCounts[postId] ?? 1) - 1;
      }
      await saveReactions();
      update();
      debugPrint("❌ [ERROR] Like API failed: $e");
    }
  }

  /// ===============================
  /// DISLIKE A POST
  /// ===============================
  Future<void> dislikePost(String postId) async {
    bool wasLiked = likedPosts[postId] ?? false;
    bool wasDisliked = dislikedPosts[postId] ?? false;

    // Toggle dislike
    dislikedPosts[postId] = !wasDisliked;

    // Undo like if disliked
    if (dislikedPosts[postId]! && wasLiked) {
      likedPosts[postId] = false;
      // Decrease like count
      postLikeCounts[postId] = (postLikeCounts[postId] ?? 1) - 1;
    }

    // Update dislike count
    if (dislikedPosts[postId]!) {
      postDislikeCounts[postId] = (postDislikeCounts[postId] ?? 0) + 1;
    } else {
      postDislikeCounts[postId] = (postDislikeCounts[postId] ?? 1) - 1;
    }

    // Save to SharedPreferences
    await saveReactions();
    update();

    // API Call
    final body = {
      "videofileId": postId,
      "isDisliked":
          dislikedPosts[postId]! // true = dislike, false = undo dislike
    };

    try {
      final response =
          await ApiClient.postData(ApiUrl.isDislikeReact, jsonEncode(body));

      if (response.statusCode != 200 && response.statusCode != 201) {
        // Rollback on API failure
        dislikedPosts[postId] = wasDisliked;
        if (wasDisliked) {
          postDislikeCounts[postId] = (postDislikeCounts[postId] ?? 0) + 1;
        } else {
          postDislikeCounts[postId] = (postDislikeCounts[postId] ?? 1) - 1;
        }
        await saveReactions();
        update();
        showCustomSnackBar("Failed to update dislike status", isError: true);
      } else {
        debugPrint(
            "✅ [DISLIKE] Post ${dislikedPosts[postId]! ? 'disliked' : 'undone'}");
      }
    } catch (e) {
      // Rollback on error
      dislikedPosts[postId] = wasDisliked;
      if (wasDisliked) {
        postDislikeCounts[postId] = (postDislikeCounts[postId] ?? 0) + 1;
      } else {
        postDislikeCounts[postId] = (postDislikeCounts[postId] ?? 1) - 1;
      }
      await saveReactions();
      update();
      debugPrint("❌ [ERROR] Dislike API failed: $e");
    }
  }

  /// ===============================
  /// SHARE VIDEO (Local Share + API)
  /// ===============================
  // Future<void> shareVideo(String postId, String videoUrl) async {
  //   try {
  //     final shareText = "🎬 Check out this video:\n$videoUrl";
  //     await Share.share(shareText, subject: "Watch this awesome video!");
  //
  //     // Mark as shared
  //     sharedPosts[postId] = true;
  //     await saveReactions();
  //     update();
  //
  //     // API call for share count
  //     await sharePost(postId);
  //   } catch (e) {
  //     debugPrint("❌ Share failed: $e");
  //   }
  // }

  // ===============================
  // /// SHARE VIDEO (Local Share + API)
  // /// ===============================
  // Future<void> shareVideo(String postId, String videoUrl) async {
  //   try {
  //     // Simply share the video URL without subject
  //     await Share.share(videoUrl);
  //
  //     // Mark as shared
  //     sharedPosts[postId] = true;
  //     await saveReactions();
  //     update();
  //
  //     // API call for share count
  //     await sharePost(postId);
  //   } catch (e) {
  //     debugPrint("❌ Share failed: $e");
  //   }
  // }

  /// ===============================
  /// SHARE VIDEO (Download + Share with Preview)
  /// ===============================
  Future<void> shareVideo(String postId, String videoUrl) async {
    try {
      // Show loading indicator
      showCustomSnackBar("Preparing video to share...", isError: false);

      // Download video temporarily
      final tempDir = await getTemporaryDirectory();
      final videoPath =
          '${tempDir.path}/shared_video_${DateTime.now().millisecondsSinceEpoch}.mp4';

      // Download video
      await Dio().download(videoUrl, videoPath);

      // Share the video file
      final XFile videoFile = XFile(videoPath);
      await Share.shareXFiles(
        [videoFile],
        text: "Check out this awesome video!",
      );

      // Mark as shared
      sharedPosts[postId] = true;
      await saveReactions();
      update();

      // API call for share count
      await sharePost(postId);

      // Optional: Delete temp file after sharing
      // await File(videoPath).delete();
    } catch (e) {
      debugPrint("❌ Share failed: $e");
      showCustomSnackBar("Failed to share video", isError: true);
    }
  }

  /// ===============================
  /// SHARE POST API
  /// ===============================
  Future<void> sharePost(String postId) async {
    final body = {"videofileId": postId};
    try {
      final response =
          await ApiClient.postData(ApiUrl.isShare, jsonEncode(body));

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint("✅ [SHARE] Post shared successfully");
      }
    } catch (e) {
      debugPrint("❌ [ERROR] Share API failed: $e");
    }
  }

  /// ===============================
  /// GET USER PROFILE BY ID
  /// ===============================
  RxBool isUserProfileLoading = false.obs;
  RxList<UserVideo> userProfileVideos = <UserVideo>[].obs;
  Rx<UserProfile?> userInfo = Rx<UserProfile?>(null);

  Future<void> getUserProfile(String userId) async {
    try {
      isUserProfileLoading.value = true;
      debugPrint("📡 [GET USER PROFILE] Fetching data for user ID: $userId");

      final response =
          await ApiClient.getData(ApiUrl.getSocialProfilebyId(id: userId));

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData =
            response.body is String ? jsonDecode(response.body) : response.body;

        final profileModel = SocialProfileModel.fromJson(jsonData);

        if (profileModel.success && profileModel.data != null) {
          userProfileVideos.assignAll(profileModel.data!.allVideos);
          if (profileModel.data!.allVideos.isNotEmpty) {
            userInfo.value = profileModel.data!.allVideos.first.userId;
          }
          debugPrint(
              "✅ [SUCCESS] ${profileModel.data!.allVideos.length} videos fetched");
        } else {
          userProfileVideos.clear();
          debugPrint("⚠️ [INFO] No videos found for this user.");
        }
      } else {
        debugPrint(
            "❌ [ERROR] Failed to fetch user profile. Status: ${response.statusCode}");
        showCustomSnackBar("Failed to fetch user profile.");
      }
    } catch (e) {
      debugPrint("💥 [EXCEPTION] User profile fetch error: $e");
      showCustomSnackBar("Something went wrong while fetching profile.");
    } finally {
      isUserProfileLoading.value = false;
    }
  }

  /// Generate a video thumbnail from a video URL
  Future<String?> generateThumbnail(String videoUrl) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final thumbnailPath = await VideoThumbnail.thumbnailFile(
        video: videoUrl,
        thumbnailPath: tempDir.path,
        imageFormat: ImageFormat.PNG,
        maxHeight: 200,
        quality: 75,
      );
      return thumbnailPath;
    } catch (e) {
      debugPrint("❌ Thumbnail generation failed: $e");
      return null;
    }
  }

  /// ===============================
  /// RESET REACTIONS (Logout)
  /// ===============================
  Future<void> resetReactions() async {
    likedPosts.clear();
    dislikedPosts.clear();
    sharedPosts.clear();
    postLikeCounts.clear();
    postDislikeCounts.clear();

    // Clear SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_likedPostsKey);
    await prefs.remove(_dislikedPostsKey);
    await prefs.remove(_sharedPostsKey);

    debugPrint("🗑️ [CLEARED] All reactions reset");
  }
}
