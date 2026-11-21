import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/service/api_client.dart';
import 'package:hide_and_squeaks/service/api_url.dart';

class PolicyController extends GetxController {
  // Text controllers for 3 fields
  final TextEditingController aboutUsController = TextEditingController();
  final TextEditingController termsController = TextEditingController();
  final TextEditingController privacyController = TextEditingController();

  // Reactive text variables
  var aboutUsText = ''.obs;
  var termsText = ''.obs;
  var privacyText = ''.obs;

  // Loading states
  final isAboutUsLoading = false.obs;
  final isTermsLoading = false.obs;
  final isPrivacyLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchAboutUs();
    fetchTermsAndConditions();
    fetchPrivacyPolicy();
  }

  /// ===============================
  /// 📄 Fetch About Us
  /// ===============================
  Future<void> fetchAboutUs() async {
    try {
      isAboutUsLoading.value = true;

      final response = await ApiClient.getData(ApiUrl.aboutUs);
      debugPrint("📄 About Us Response: ${response.statusCode}");
      debugPrint("📄 About Us Body: ${response.body}");

      if (response.statusCode == 200 && response.body != null) {
        aboutUsText.value = response.body['data']['aboutUs'] ?? '';
        aboutUsController.text = aboutUsText.value;
        debugPrint("✅ About Us loaded: ${aboutUsText.value.length} chars");
      } else {
        debugPrint("❌ About Us failed: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("❌ Error fetching About Us: $e");
      Get.snackbar(
        "Error",
        "Failed to load About Us",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isAboutUsLoading.value = false;
    }
  }

  /// ===============================
  /// 📄 Fetch Terms & Conditions
  /// ===============================
  Future<void> fetchTermsAndConditions() async {
    try {
      isTermsLoading.value = true;

      final response = await ApiClient.getData(ApiUrl.termsAndConditions);
      debugPrint("📄 Terms Response: ${response.statusCode}");
      debugPrint("📄 Terms Body: ${response.body}");

      if (response.statusCode == 200 && response.body != null) {
        termsText.value = response.body['data']['TermsConditions'] ?? '';
        termsController.text = termsText.value;
        debugPrint("✅ Terms loaded: ${termsText.value.length} chars");
      } else {
        debugPrint("❌ Terms failed: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("❌ Error fetching Terms: $e");
      Get.snackbar(
        "Error",
        "Failed to load Terms & Conditions",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isTermsLoading.value = false;
    }
  }

  /// ===============================
  /// 📄 Fetch Privacy Policy
  /// ===============================
  Future<void> fetchPrivacyPolicy() async {
    try {
      isPrivacyLoading.value = true;

      final response = await ApiClient.getData(ApiUrl.privacyPolicy);
      debugPrint("📄 Privacy Response: ${response.statusCode}");
      debugPrint("📄 Privacy Body: ${response.body}");

      if (response.statusCode == 200 && response.body != null) {
        privacyText.value = response.body['data']['PrivacyPolicy'] ?? '';
        privacyController.text = privacyText.value;
        debugPrint("✅ Privacy loaded: ${privacyText.value.length} chars");
      } else {
        debugPrint("❌ Privacy failed: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("❌ Error fetching Privacy Policy: $e");
      Get.snackbar(
        "Error",
        "Failed to load Privacy Policy",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isPrivacyLoading.value = false;
    }
  }

  /// ===============================
  /// 🔄 Refresh All Policies
  /// ===============================
  Future<void> refreshAllPolicies() async {
    await Future.wait([
      fetchAboutUs(),
      fetchTermsAndConditions(),
      fetchPrivacyPolicy(),
    ]);
  }

  /// ===============================
  /// 🚀 Update Policy
  /// ===============================
  Future<void> updatePolicy(String type) async {
    try {
      String uri = "";
      String description = "";

      if (type == "about") {
        isAboutUsLoading.value = true;
        uri = ApiUrl.aboutUs;
        description = aboutUsController.text;
      } else if (type == "terms") {
        isTermsLoading.value = true;
        uri = ApiUrl.termsAndConditions;
        description = termsController.text;
      } else if (type == "privacy") {
        isPrivacyLoading.value = true;
        uri = ApiUrl.privacyPolicy;
        description = privacyController.text;
      }

      final body = {"description": description};
      debugPrint("🚀 Updating $type with body: $body");

      final response = await ApiClient.patchData(uri, body);
      debugPrint("📥 Update Response: ${response.statusCode}");
      debugPrint("📥 Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        Get.snackbar(
          "Success",
          "$type updated successfully",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );

        // Refresh specific policy
        if (type == "about") await fetchAboutUs();
        if (type == "terms") await fetchTermsAndConditions();
        if (type == "privacy") await fetchPrivacyPolicy();
      } else {
        Get.snackbar(
          "Error",
          response.statusText ?? "Update failed",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      debugPrint("❌ Error updating policy: $e");
      Get.snackbar(
        "Error",
        "Failed to update: $e",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      if (type == "about") isAboutUsLoading.value = false;
      if (type == "terms") isTermsLoading.value = false;
      if (type == "privacy") isPrivacyLoading.value = false;
    }
  }

  @override
  void onClose() {
    aboutUsController.dispose();
    termsController.dispose();
    privacyController.dispose();
    super.onClose();
  }
}
