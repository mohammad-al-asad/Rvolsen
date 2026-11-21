import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/utils/app_colors/app_colors.dart';
import 'package:hide_and_squeaks/view/components/custom_text/custom_text.dart';
import 'package:hide_and_squeaks/view/screens/setting/controller/misc_controller.dart';
import '../../../../utils/app_images/app_images.dart';
import '../../../components/custom_image/custom_image.dart';
import '../../../components/custom_royel_appbar/custom_royel_appbar.dart';

// ignore: must_be_immutable
class TermsConditionScreen extends StatefulWidget {
  TermsConditionScreen({super.key});

  @override
  State<TermsConditionScreen> createState() => _TermsConditionScreenState();
}

class _TermsConditionScreenState extends State<TermsConditionScreen> {
  PolicyController controller = Get.put(PolicyController());

  bool _containsHtml(String text) {
    final htmlPattern =
        RegExp(r"<[^>]*>", multiLine: true, caseSensitive: false);
    return htmlPattern.hasMatch(text);
  }

  @override
  void initState() {
    super.initState();
    controller.fetchTermsAndConditions();
  }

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
              CustomRoyelAppbar(
                titleName: "Terms & Condition",
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Container(
                  padding: EdgeInsets.all(15),
                  width: MediaQuery.sizeOf(context).width,
                  height: MediaQuery.sizeOf(context).height / 1.3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.red.withValues(alpha: .9),
                        AppColors.red2.withOpacity(0.9),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(25),
                  ),

                  /// 👇 Only change starts here
                  child: Obx(() {
                    if (controller.isTermsLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                        ),
                      );
                    }

                    final termsText = controller.termsText.toString();

                    if (termsText.isEmpty) {
                      return const Center(
                        child: Text(
                          "No Terms & Conditions available.",
                          style: TextStyle(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    return SingleChildScrollView(
                      child: _containsHtml(termsText)
                          ? Html(
                              data: termsText,
                              style: {
                                "body": Style(
                                  backgroundColor: Colors.transparent,
                                  color: Colors.white,
                                  fontSize: FontSize(14.w),
                                  fontWeight: FontWeight.w400,
                                ),
                                "p": Style(
                                    backgroundColor: Colors.transparent,
                                    color: Colors.white),
                                "div": Style(
                                    backgroundColor: Colors.transparent,
                                    color: Colors.white),
                                "span": Style(
                                    backgroundColor: Colors.transparent,
                                    color: Colors.white),
                                "list": Style(
                                    backgroundColor: Colors.transparent,
                                    color: Colors.white),
                                "a": Style(
                                    backgroundColor: Colors.transparent,
                                    color: Colors.white),
                                "ol": Style(
                                    backgroundColor: Colors.transparent,
                                    color: Colors.white),
                                "li": Style(
                                    backgroundColor: Colors.transparent,
                                    color: Colors.white),
                              },
                            )
                          : CustomText(
                              text: termsText,
                              fontSize: 14.w,
                              fontWeight: FontWeight.w400,
                              textAlign: TextAlign.start,
                            ),
                    );
                  }),
                  /// 👆 Only logic changed — UI same
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
