import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:hide_and_squeaks/service/api_client.dart';
import 'package:hide_and_squeaks/service/api_url.dart';
import 'package:hide_and_squeaks/utils/ToastMsg/toast_message.dart';
import 'package:hide_and_squeaks/view/screens/home/home_screen/model/my_record_model.dart';
import 'package:hide_and_squeaks/view/screens/home/home_screen/model/sound_library_model.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';

import 'home_controller.dart';

class AudioController extends GetxController with GetTickerProviderStateMixin {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  final RxBool isRecording = false.obs;
  final RxBool isUploading = false.obs;
  final RxDouble decibelLevel = 0.0.obs;
  final RxBool isFetchingRecordings = false.obs;
  final RxBool isFetchingSoundLibrary = false.obs;
  final AudioPlayer player = AudioPlayer();
  final RxInt currentPlayingIndex = (-1).obs;
  final RxBool isAudioLoading = false.obs;

  late AnimationController waveformController;
  bool _isRecorderReady = false;
  File? recordedFile;

  // 🎧 My recordings list from API
  final RxList<MyRecordItem> myRecordings = <MyRecordItem>[].obs;

  // 🎵 Sound Library list from API
  final RxList<LiveEventItem> soundLibrary = <LiveEventItem>[].obs;

  // ===============================
  // 🎵 SOUND LIBRARY PAGINATION
  // ===============================
  final RxInt soundLibraryCurrentPage = 1.obs;
  final RxInt soundLibraryTotalPages = 1.obs;
  final int soundLibraryLimit = 10;

  // ===============================
  // 🎧 RECORD LIBRARY PAGINATION
  // ===============================
  final RxInt recordLibraryCurrentPage = 1.obs;
  final RxInt recordLibraryTotalPages = 1.obs;
  final int recordLibraryLimit = 10;

  // ===============================
  // 🎵 PLAYBACK CONTROLS
  // ===============================
  RxBool isPlaying = false.obs;
  RxBool isShuffleEnabled = false.obs;
  RxBool isRepeatEnabled = false.obs;
  RxString currentPlaylist = 'soundLibrary'.obs;

  // ✅ Debouncing & Cancellation
  Timer? _playDebounceTimer;
  bool _isLoadingAudio = false;

  @override
  void onInit() {
    super.onInit();
    waveformController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    initRecorder().then((_) {
      debugPrint("🔍 Recorder Ready Status: $_isRecorderReady");
    });

    fetchMyRecordingsPage(1);
    fetchSoundLibraryPage(1);
    _setupAudioPlayerListeners();
  }

  /// ===============================
  /// 🎧 SETUP AUDIO PLAYER LISTENERS
  /// ===============================
  void _setupAudioPlayerListeners() {
    player.playerStateStream.listen((state) {
      isPlaying.value = state.playing;

      if (state.processingState == ProcessingState.completed) {
        if (isRepeatEnabled.value) {
          _playCurrentAudio();
        } else {
          playNext();
        }
      }
    });
  }

  /// ===============================
  /// 🎙 INITIALIZE RECORDER
  /// ===============================
  Future<void> initRecorder() async {
    try {
      debugPrint("🔄 Initializing recorder...");

      final micStatus = await Permission.microphone.request();
      if (micStatus != PermissionStatus.granted) {
        debugPrint("❌ Microphone permission denied");
        Get.snackbar(
          "Permission Required",
          "Microphone permission is required to record audio",
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 3),
        );
        return;
      }
      debugPrint("✅ Microphone permission granted");

      final storageStatus = await Permission.storage.request();
      if (storageStatus != PermissionStatus.granted) {
        debugPrint("⚠️ Storage permission denied, trying media permissions...");

        final audioStatus = await Permission.audio.request();
        if (audioStatus != PermissionStatus.granted) {
          debugPrint("❌ Storage/Media permission denied");
          Get.snackbar(
            "Permission Required",
            "Storage permission is required to save recordings",
            backgroundColor: Colors.red.withOpacity(0.8),
            colorText: Colors.white,
            duration: Duration(seconds: 3),
          );
          return;
        }
      }
      debugPrint("✅ Storage permission granted");

      await _recorder.openRecorder();
      debugPrint("✅ Recorder opened");

      await _recorder.setSubscriptionDuration(const Duration(milliseconds: 200));
      debugPrint("✅ Subscription duration set");

      _isRecorderReady = true;
      debugPrint("✅✅✅ Recorder initialized successfully!");

    } catch (e) {
      debugPrint("❌ Recorder initialization error: $e");
      _isRecorderReady = false;
      Get.snackbar(
        "Error",
        "Failed to initialize recorder. Please restart the app.",
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
    }
  }

  /// ===============================
  /// 🎚 TOGGLE RECORDING
  /// ===============================
  Future<void> toggleRecording() async {
    debugPrint("🔘 Toggle Recording called. Current state: ${isRecording.value}");
    debugPrint("🔍 Recorder ready: $_isRecorderReady");

    if (!_isRecorderReady) {
      debugPrint("⚠️ Recorder not ready, attempting to initialize...");
      await initRecorder();

      if (!_isRecorderReady) {
        Get.snackbar(
          "Error",
          "Recorder could not be initialized. Please check permissions.",
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 3),
        );
        return;
      }
    }

    if (isRecording.value) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  /// ===============================
  /// ▶️ START RECORDING
  /// ===============================
  Future<void> _startRecording() async {
    if (!_isRecorderReady) {
      debugPrint("❌ Cannot start: Recorder not ready");
      return;
    }

    try {
      debugPrint("🎙 Starting recording...");

      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.aac';
      debugPrint("📁 Recording path: $path");

      await _recorder.startRecorder(
        toFile: path,
        codec: Codec.aacADTS,
      );

      recordedFile = File(path);
      isRecording.value = true;
      debugPrint("✅ Recording started successfully!");

      _recorder.onProgress?.listen((event) {
        decibelLevel.value = event.decibels ?? 0.0;
      });

    } catch (e) {
      debugPrint("❌ Start recording error: $e");
      isRecording.value = false;
      Get.snackbar(
        "Error",
        "Failed to start recording: $e",
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
    }
  }

  /// ===============================
  /// ⏹ STOP RECORDING
  /// ===============================
  Future<void> _stopRecording() async {
    if (!_isRecorderReady || !isRecording.value) {
      debugPrint("⚠️ Cannot stop: Recorder not ready or not recording.");
      if (isRecording.value) isRecording.value = false;
      if (isUploading.value) isUploading.value = false;
      return;
    }

    try {
      debugPrint("🛑 Stopping recording...");

      final String? path = await _recorder.stopRecorder();
      isRecording.value = false;
      decibelLevel.value = 0.0;

      if (path != null) {
        recordedFile = File(path);
        debugPrint("✅ Recording stopped: ${recordedFile?.path}");

        if (await recordedFile!.exists()) {
          debugPrint("📤 Uploading recording...");
          isUploading.value = true;

          var response = await ApiClient.uploadAudioFile(recordedFile!);
          isUploading.value = false;

          if (response.statusCode == 200 || response.statusCode == 201) {
            showCustomSnackBar("Recording uploaded!", isError: false);
            await fetchMyRecordingsPage(1);
          } else {
            showCustomSnackBar("Upload failed: ${response.statusText}", isError: true);
            debugPrint("❌ Upload failed with status: ${response.statusCode}");
          }
        } else {
          debugPrint("❌ Error: Recorded file doesn't exist at path: $path");
          showCustomSnackBar("Error saving recording file.", isError: true);
        }
      } else {
        debugPrint("❌ Error: stopRecorder() returned a null path.");
        showCustomSnackBar("Failed to finalize recording.", isError: true);
      }
    } catch (e) {
      isRecording.value = false;
      isUploading.value = false;
      decibelLevel.value = 0.0;
      debugPrint("❌ Error stopping recorder or uploading: $e");
      showCustomSnackBar("Failed to stop/upload recording.", isError: true);
    }
  }

  /// ===============================
  /// ⏯️ PLAY BUTTON (Main Control)
  /// ===============================
  Future<void> playFromMainButton() async {
    final HomeController homeController = Get.find<HomeController>();
    bool playFromSoundLibrary = homeController.currentIndex.value == 0;

    final listToPlay = playFromSoundLibrary ? soundLibrary : myRecordings;
    final listName = playFromSoundLibrary ? "Sound library" : "Recordings";

    if (listToPlay.isEmpty) {
      Get.snackbar(
        "No Music",
        "$listName is empty",
        backgroundColor: Colors.orange.withOpacity(0.8),
        colorText: Colors.white,
        duration: Duration(seconds: 2),
      );
      return;
    }

    if (isPlaying.value) {
      await pauseAudio();
    } else {
      currentPlaylist.value = playFromSoundLibrary ? 'soundLibrary' : 'recordings';
      if (currentPlayingIndex.value == -1 || currentPlaylist.value != (playFromSoundLibrary ? 'soundLibrary' : 'recordings')) {
        await playAtIndex(0);
      } else {
        await resumeAudio();
      }
    }
  }

  /// ===============================
  /// 🎵 PLAY AUDIO AT SPECIFIC INDEX (FIXED WITH DEBOUNCING)
  /// ===============================
  Future<void> playAtIndex(int index) async {
    // Cancel any pending play operations
    _playDebounceTimer?.cancel();

    // If already loading, wait
    if (_isLoadingAudio) {
      debugPrint("⚠️ Already loading audio, skipping...");
      return;
    }

    try {
      _isLoadingAudio = true;

      String? audioUrl;
      int playlistLength;
      List<dynamic> currentList;

      if (currentPlaylist.value == 'soundLibrary') {
        currentList = soundLibrary;
        playlistLength = soundLibrary.length;
        if (index < 0 || index >= playlistLength) {
          debugPrint("❌ Invalid index for Sound Library: $index");
          currentPlayingIndex.value = -1;
          _isLoadingAudio = false;
          return;
        }
        audioUrl = (currentList[index] as LiveEventItem).audioUrl;
      } else {
        currentList = myRecordings;
        playlistLength = myRecordings.length;
        if (index < 0 || index >= playlistLength) {
          debugPrint("❌ Invalid index for Recordings: $index");
          currentPlayingIndex.value = -1;
          _isLoadingAudio = false;
          return;
        }
        audioUrl = (currentList[index] as MyRecordItem).audioUrl;
      }

      // ✅ Enhanced URL validation
      if (audioUrl == null || audioUrl.isEmpty || audioUrl == 'null' || audioUrl == 'undefined') {
        debugPrint("❌ Invalid audio URL: $audioUrl");
        Get.snackbar("Error", "Audio file not available",
            backgroundColor: Colors.red.withOpacity(0.8),
            colorText: Colors.white,
            duration: Duration(seconds: 2));
        currentPlayingIndex.value = -1;
        _isLoadingAudio = false;
        return;
      }

      isAudioLoading.value = true;
      currentPlayingIndex.value = index;

      // ✅ Better URL construction
      String url;
      if (audioUrl.startsWith('http://') || audioUrl.startsWith('https://')) {
        url = audioUrl;
      } else {
        // Remove leading slash if present
        String cleanPath = audioUrl.startsWith('/') ? audioUrl.substring(1) : audioUrl;
        url = '${ApiUrl.baseUrl}/$cleanPath';
      }

      debugPrint("🎵 Loading audio from: $url");
      debugPrint("📍 Raw audio URL: $audioUrl");
      debugPrint("📍 Base URL: ${ApiUrl.baseUrl}");

      // ✅ Stop current playback completely
      try {
        if (player.playing) {
          await player.stop();
        }
        await Future.delayed(Duration(milliseconds: 150));
      } catch (e) {
        debugPrint("⚠️ Error stopping player: $e");
      }

      // ✅ Load and play new audio
      try {
        debugPrint("📥 Calling setUrl...");
        final duration = await player.setUrl(url).timeout(
          Duration(seconds: 10),
          onTimeout: () {
            debugPrint("⏱️ Audio loading timeout");
            return null;
          },
        );

        if (duration != null) {
          debugPrint("✅ Audio loaded successfully. Duration: ${duration.inSeconds}s");

          await Future.delayed(Duration(milliseconds: 100));

          await player.play();
          debugPrint("✅ Now playing: Track ${index + 1} from ${currentPlaylist.value}");
        } else {
          throw Exception("Failed to load audio - timeout or invalid source");
        }

        isAudioLoading.value = false;

      } on PlayerException catch (e) {
        debugPrint("❌ PlayerException: ${e.message}");
        debugPrint("❌ Error code: ${e.code}");
        isAudioLoading.value = false;
        isPlaying.value = false;
        currentPlayingIndex.value = -1;

        String errorMsg = "Could not play audio";
        if (e.message?.contains('404') ?? false) {
          errorMsg = "Audio file not found on server";
        } else if (e.message?.contains('network') ?? false) {
          errorMsg = "Network error. Check your connection";
        } else if (e.message?.contains('format') ?? false) {
          errorMsg = "Audio format not supported";
        }

        Get.snackbar(
          "Playback Error",
          errorMsg,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 3),
        );
      } on PlayerInterruptedException catch (e) {
        debugPrint("⚠️ PlayerInterruptedException: $e");
        isAudioLoading.value = false;
      } on TimeoutException catch (e) {
        debugPrint("❌ Timeout: $e");
        isAudioLoading.value = false;
        isPlaying.value = false;
        currentPlayingIndex.value = -1;

        Get.snackbar(
          "Timeout",
          "Audio loading took too long",
          backgroundColor: Colors.orange.withOpacity(0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 2),
        );
      } catch (e) {
        debugPrint("❌ Unexpected error: $e");
        isAudioLoading.value = false;
        isPlaying.value = false;
        currentPlayingIndex.value = -1;

        Get.snackbar(
          "Error",
          "Could not play audio",
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 2),
        );
      }

    } catch (e) {
      debugPrint("❌ Play error at index $index: $e");
      isAudioLoading.value = false;
      isPlaying.value = false;
      currentPlayingIndex.value = -1;
    } finally {
      _isLoadingAudio = false;
    }
  }

  /// ===============================
  /// 🔁 PLAY CURRENT AUDIO
  /// ===============================
  Future<void> _playCurrentAudio() async {
    if (currentPlayingIndex.value != -1) {
      debugPrint("🔁 Repeating track: ${currentPlayingIndex.value}");
      await playAtIndex(currentPlayingIndex.value);
    }
  }

  /// ===============================
  /// ⏸️ PAUSE AUDIO
  /// ===============================
  Future<void> pauseAudio() async {
    try {
      if (player.playing) {
        await player.pause();
        debugPrint("⏸️ Audio paused");
      }
    } catch (e) {
      debugPrint("❌ Error pausing audio: $e");
    }
  }

  /// ===============================
  /// ▶️ RESUME AUDIO
  /// ===============================
  Future<void> resumeAudio() async {
    try {
      if (!player.playing && player.processingState != ProcessingState.idle) {
        await player.play();
        debugPrint("▶️ Audio resumed");
      }
    } catch (e) {
      debugPrint("❌ Error resuming audio: $e");
    }
  }

  /// ===============================
  /// ⏭️ PLAY NEXT
  /// ===============================
  Future<void> playNext() async {
    final listToPlay = currentPlaylist.value == 'soundLibrary' ? soundLibrary : myRecordings;
    final listName = currentPlaylist.value == 'soundLibrary' ? "Sound library" : "Recordings";

    if (listToPlay.isEmpty) {
      Get.snackbar("No Music", "$listName is empty",
          backgroundColor: Colors.orange.withOpacity(0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 2));
      return;
    }

    int nextIndex;
    int currentIndex = currentPlayingIndex.value;

    if (isShuffleEnabled.value) {
      if (listToPlay.length > 1) {
        do {
          nextIndex = Random().nextInt(listToPlay.length);
        } while (nextIndex == currentIndex);
      } else {
        nextIndex = 0;
      }
      debugPrint("🔀 Shuffle: Playing random track $nextIndex");
    } else {
      if (currentIndex < 0) {
        nextIndex = 0;
      } else {
        nextIndex = (currentIndex + 1) % listToPlay.length;
      }
      debugPrint("⏭️ Playing next: Track $nextIndex");
    }

    await playAtIndex(nextIndex);
  }

  /// ===============================
  /// ⏮️ PLAY PREVIOUS
  /// ===============================
  Future<void> playPrevious() async {
    final listToPlay = currentPlaylist.value == 'soundLibrary' ? soundLibrary : myRecordings;
    final listName = currentPlaylist.value == 'soundLibrary' ? "Sound library" : "Recordings";

    if (listToPlay.isEmpty) {
      Get.snackbar("No Music", "$listName is empty",
          backgroundColor: Colors.orange.withOpacity(0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 2));
      return;
    }

    int prevIndex;
    int currentIndex = currentPlayingIndex.value;

    if (isShuffleEnabled.value) {
      if (listToPlay.length > 1) {
        do {
          prevIndex = Random().nextInt(listToPlay.length);
        } while (prevIndex == currentIndex);
      } else {
        prevIndex = 0;
      }
      debugPrint("🔀 Shuffle: Playing random track $prevIndex");
    } else {
      if (currentIndex <= 0) {
        prevIndex = listToPlay.length - 1;
      } else {
        prevIndex = (currentIndex - 1);
      }
      debugPrint("⏮️ Playing previous: Track $prevIndex");
    }

    await playAtIndex(prevIndex);
  }

  /// ===============================
  /// 🔀 TOGGLE SHUFFLE
  /// ===============================
  void toggleShuffle() {
    isShuffleEnabled.value = !isShuffleEnabled.value;
    if (isShuffleEnabled.value) {
      isRepeatEnabled.value = false;
    }

    Get.snackbar(
      isShuffleEnabled.value ? "Shuffle On" : "Shuffle Off",
      isShuffleEnabled.value ? "Playing tracks randomly" : "Playing tracks in order",
      backgroundColor: isShuffleEnabled.value ? Colors.blue.withOpacity(0.8) : Colors.grey.withOpacity(0.8),
      colorText: Colors.white,
      duration: Duration(seconds: 1),
    );
    debugPrint("🔀 Shuffle: ${isShuffleEnabled.value}");
  }

  /// ===============================
  /// 🔁 TOGGLE REPEAT
  /// ===============================
  void toggleRepeat() {
    isRepeatEnabled.value = !isRepeatEnabled.value;
    if (isRepeatEnabled.value) {
      isShuffleEnabled.value = false;
    }

    Get.snackbar(
      isRepeatEnabled.value ? "Repeat On" : "Repeat Off",
      isRepeatEnabled.value ? "Current track will loop" : "Tracks will play once",
      backgroundColor: isRepeatEnabled.value ? Colors.green.withOpacity(0.8) : Colors.grey.withOpacity(0.8),
      colorText: Colors.white,
      duration: Duration(seconds: 1),
    );
    debugPrint("🔁 Repeat: ${isRepeatEnabled.value}");
  }

  /// ===============================
  /// 🎵 PLAY OR PAUSE SOUND LIBRARY (WITH DEBOUNCING)
  /// ===============================
  Future<void> playOrPauseSoundLibraryAudio(int index, String? audioUrl) async {
    if (audioUrl == null || audioUrl.isEmpty) {
      Get.snackbar("Error", "Audio URL not found",
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white);
      return;
    }

    // Debounce rapid taps
    _playDebounceTimer?.cancel();
    _playDebounceTimer = Timer(Duration(milliseconds: 300), () async {
      if (currentPlaylist.value != 'soundLibrary') {
        currentPlaylist.value = 'soundLibrary';
        currentPlayingIndex.value = -1;
      }

      if (currentPlayingIndex.value == index && isPlaying.value) {
        await pauseAudio();
      } else if (currentPlayingIndex.value == index && !isPlaying.value) {
        await resumeAudio();
      } else {
        await playAtIndex(index);
      }
    });
  }

  /// ===============================
  /// 🎧 PLAY OR PAUSE RECORDING (WITH DEBOUNCING)
  /// ===============================
  Future<void> playOrPauseRecordingAudio(int index, String? audioUrl) async {
    if (audioUrl == null || audioUrl.isEmpty) {
      Get.snackbar("Error", "Audio URL not found",
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white);
      return;
    }

    // Debounce rapid taps
    _playDebounceTimer?.cancel();
    _playDebounceTimer = Timer(Duration(milliseconds: 300), () async {
      if (currentPlaylist.value != 'recordings') {
        currentPlaylist.value = 'recordings';
        currentPlayingIndex.value = -1;
      }

      if (currentPlayingIndex.value == index && isPlaying.value) {
        await pauseAudio();
      } else if (currentPlayingIndex.value == index && !isPlaying.value) {
        await resumeAudio();
      } else {
        await playAtIndex(index);
      }
    });
  }

  /// ===============================
  /// 📡 FETCH MY RECORDINGS PAGE
  /// ===============================
  Future<void> fetchMyRecordingsPage(int page) async {
    if (currentPlaylist.value == 'recordings' && page != recordLibraryCurrentPage.value) {
      await player.stop();
      currentPlayingIndex.value = -1;
      isPlaying.value = false;
    }

    try {
      debugPrint("📥 Fetching My Recordings Page: $page");
      isFetchingRecordings.value = true;

      final response = await ApiClient.getData(
        "${ApiUrl.findMyRecordSound}?page=$page&limit=$recordLibraryLimit",
      );

      if (response.statusCode == 200) {
        Map<String, dynamic> jsonResponse;
        if (response.body is String) {
          jsonResponse = jsonDecode(response.body);
        } else if (response.body is Map<String, dynamic>) {
          jsonResponse = response.body;
        } else {
          throw Exception("Unexpected response body type");
        }

        final myRecordModel = MyRecordModel.fromJson(jsonResponse);

        if (myRecordModel.success && myRecordModel.data != null) {
          myRecordings.assignAll(myRecordModel.data!.myRecordLibrary);
          recordLibraryTotalPages.value = myRecordModel.data!.meta?.totalPage ?? 1;
          recordLibraryCurrentPage.value = page;

          debugPrint("✅ Recordings Page $page fetched (${myRecordings.length} items)");
        } else {
          myRecordings.clear();
          recordLibraryTotalPages.value = 1;
          recordLibraryCurrentPage.value = 1;
        }
      }
    } catch (e) {
      debugPrint("❌ Error fetching recordings: $e");
      myRecordings.clear();
    } finally {
      isFetchingRecordings.value = false;
    }
  }

  /// ===============================
  /// 📡 FETCH SOUND LIBRARY PAGE
  /// ===============================
  Future<void> fetchSoundLibraryPage(int page) async {
    if (currentPlaylist.value == 'soundLibrary' && page != soundLibraryCurrentPage.value) {
      await player.stop();
      currentPlayingIndex.value = -1;
      isPlaying.value = false;
    }

    try {
      debugPrint("📥 Fetching Sound Library Page: $page");
      isFetchingSoundLibrary.value = true;

      final response = await ApiClient.getData(
        "${ApiUrl.soundLibrary}?page=$page&limit=$soundLibraryLimit",
      );

      if (response.statusCode == 200) {
        Map<String, dynamic> jsonResponse;
        if (response.body is String) {
          jsonResponse = jsonDecode(response.body);
        } else if (response.body is Map<String, dynamic>) {
          jsonResponse = response.body;
        } else {
          throw Exception("Unexpected response body type");
        }

        final soundLibraryModel = SoundLibraryModel.fromJson(jsonResponse);

        if (soundLibraryModel.success && soundLibraryModel.data != null) {
          soundLibrary.assignAll(soundLibraryModel.data!.liveEvent);
          soundLibraryTotalPages.value = soundLibraryModel.data!.meta?.totalPage ?? 1;
          soundLibraryCurrentPage.value = page;

          debugPrint("✅ Sound Library Page $page fetched (${soundLibrary.length} items)");
        } else {
          soundLibrary.clear();
          soundLibraryTotalPages.value = 1;
          soundLibraryCurrentPage.value = 1;
        }
      }
    } catch (e) {
      debugPrint("❌ Error fetching sound library: $e");
      soundLibrary.clear();
    } finally {
      isFetchingSoundLibrary.value = false;
    }
  }

  /// ===============================
  /// 🗑 DELETE MY RECORDING
  /// ===============================
  Future<void> deleteAudioAt(int index) async {
    if (index < 0 || index >= myRecordings.length) {
      debugPrint("❌ Delete error: Invalid index $index");
      return;
    }

    try {
      if (currentPlaylist.value == 'recordings' && currentPlayingIndex.value == index) {
        await player.stop();
        currentPlayingIndex.value = -1;
        isPlaying.value = false;
      }

      final itemToDelete = myRecordings[index];
      final idToDelete = itemToDelete.id;

      final response = await ApiClient.deleteData(ApiUrl.audiodelete(id: idToDelete));

      if (response.statusCode == 200) {
        debugPrint("✅ Recording deleted: $idToDelete");
        await fetchMyRecordingsPage(recordLibraryCurrentPage.value);
        showCustomSnackBar("Recording deleted successfully!", isError: false);
      } else {
        showCustomSnackBar("Failed to delete recording", isError: true);
      }
    } catch (e) {
      debugPrint("❌ Delete exception: $e");
      showCustomSnackBar("An error occurred while deleting.", isError: true);
    }
  }

  /// ===============================
  /// 🔄 REFRESH ALL
  /// ===============================
  Future<void> refreshAll() async {
    await Future.wait([
      fetchMyRecordingsPage(1),
      fetchSoundLibraryPage(1),
    ]);
  }

  @override
  void onClose() { 
    _playDebounceTimer?.cancel();
    waveformController.dispose();
    _recorder.closeRecorder();
    player.dispose();
    super.onClose();
  }
}