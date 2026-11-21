import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/utils/app_colors/app_colors.dart';
import 'package:hide_and_squeaks/utils/app_icons/app_icons.dart';
import 'package:hide_and_squeaks/view/components/custom_button/custom_button.dart';
import 'package:hide_and_squeaks/view/components/custom_text/custom_text.dart';
import 'package:hide_and_squeaks/view/components/custom_text_field/custom_text_field.dart';
import 'package:hide_and_squeaks/view/screens/home/upload_screen/controller/video_controller.dart';

import '../../../../utils/app_images/app_images.dart';
import '../../../components/custom_image/custom_image.dart';
import '../../navbar/navbar.dart';

class UploadScreen extends StatelessWidget {
  UploadScreen({super.key});

  final controller = Get.put(VideoController());
  final TextEditingController titleController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          CustomImage(
            imageSrc: AppImages.backgroundImage,
            boxFit: BoxFit.fill,
            height: MediaQuery.sizeOf(context).height,
            width: MediaQuery.sizeOf(context).width,
            fit: BoxFit.cover,
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CustomText(
                top: 60.h,
                text: "Upload Video",
                fontSize: 24.w,
                fontWeight: FontWeight.w600,
              ),
              SizedBox(height: 50.h),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  children: [
                    GestureDetector(
  onTap: () {
    controller.pickVideoFile();
  },
  child: Obx(() {
    // ⏳ Show loading indicator
    if (controller.isLoadingPreview.value) {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white),
          color: Colors.black.withOpacity(0.3),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
              SizedBox(height: 15.h),
              CustomText(
                text: "Loading video preview...",
                fontSize: 14.w,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ],
          ),
        ),
      );
    }

    // 🎬 Show video preview with cancel button
    final file = controller.selectedVideo.value;
    if (file != null && controller.chewieController != null) {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white),
          color: Colors.black.withOpacity(0.3),
        ),
        child: Stack(
          children: [
            // Video Preview
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Chewie(controller: controller.chewieController!),
            ),
            
            // ❌ Cancel Button (Top Right)
            Positioned(
              top: 10,
              right: 10,
              child: GestureDetector(
                onTap: () async {
                  await controller.clearSelectedVideo();
                },
                child: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            
            // 🔄 Change Video Button (Bottom Right) - Optional
            Positioned(
              bottom: 10,
              right: 10,
              child: GestureDetector(
                onTap: () {
                  controller.pickVideoFile();
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.change_circle,
                        color: Colors.white,
                        size: 18,
                      ),
                      SizedBox(width: 5),
                      CustomText(
                        text: "Change",
                        fontSize: 12.w,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      // 🧩 Show default picker box
      return Container(
        padding: EdgeInsets.all(20),
        width: MediaQuery.sizeOf(context).width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white),
          color: Colors.black.withOpacity(0.3),
        ),
        child: Column(
          children: [
            Icon(Icons.video_library_rounded,
                color: Colors.white, size: 50),
            SizedBox(height: 10.h),
            CustomText(
              text: "Drag & Drop or choose file to upload",
              fontSize: 14.w,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            CustomText(
              text: "Select Video (Max Size 350 MB)",
              fontSize: 14.w,
              fontWeight: FontWeight.w400,
              color: Colors.white,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
  }),
),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: CustomText(
                        top: 20.h,
                        text: "Video Title",
                        fontSize: 16.w,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    CustomTextField(
                      maxLines: 6,
                      fillColor: Colors.transparent,
                      fieldBorderColor: AppColors.white,
                      fieldBorderRadius: 10,
                      hintText: "Enter Your Video Title",
                      textEditingController: titleController,
                    ),
                    SizedBox(height: 30.h),
                    Obx(
                      () => CustomButton(
                        onTap: () async {
                          await controller.uploadVideoWithTitle(
                            title: titleController.value.text,
                          );
                          titleController.clear();
                        },
                        title: controller.videoUploadLoading.value == false
                            ? "Upload"
                            : "Uploading...",
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Navbar(currentIndex: 2),
    );
  }
}
