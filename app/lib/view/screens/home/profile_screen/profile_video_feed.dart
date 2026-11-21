import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/utils/app_images/app_images.dart';
import 'package:hide_and_squeaks/view/components/custom_image/custom_image.dart';
import 'package:hide_and_squeaks/view/components/custom_text/custom_text.dart';
import 'package:hide_and_squeaks/view/screens/home/profile_screen/controller/my_video_feed_controller.dart';
import 'package:hide_and_squeaks/view/screens/home/profile_screen/widget/custom_card_myFeed.dart';
import 'package:hide_and_squeaks/view/screens/navbar/navbar.dart';

class MyVideoFeedScreen extends StatefulWidget {
  const MyVideoFeedScreen({super.key});

  @override
  State<MyVideoFeedScreen> createState() => _MyVideoFeedScreenState();
}

class _MyVideoFeedScreenState extends State<MyVideoFeedScreen> {
  final MyVideoFeedController controller = Get.put(MyVideoFeedController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.getMyVideos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background Image
          Positioned.fill(
            child: CustomImage(
              imageSrc: AppImages.backgroundImage,
              boxFit: BoxFit.cover,
              height: MediaQuery.sizeOf(context).height,
              width: MediaQuery.sizeOf(context).width,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Page Header
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Get.back(),
                        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                      ),
                      SizedBox(width: 80.w),
                      CustomText(
                        text: "My Videos",
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),

                // Video Feed List
                Expanded(
                  child: Obx(() {
                    if (controller.isFeedLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.redAccent),
                      );
                    }

                    final videos = controller.myVideos;
                    if (videos.isEmpty) {
                      return const Center(
                        child: Text(
                          "No videos found",
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                      );
                    }

                    return ListView.builder(
                      key: const PageStorageKey('myVideosListView'),
                      physics: const BouncingScrollPhysics(),
                      itemCount: videos.length,
                      itemBuilder: (context, index) {
                        final video = videos[index];
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 12.w),
                          child: CustomMyFeedCard(video: video),
                        );
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const Navbar(currentIndex: 3),
    );
  }
}
