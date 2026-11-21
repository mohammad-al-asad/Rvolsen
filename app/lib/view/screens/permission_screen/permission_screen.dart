import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hide_and_squeaks/core/app_routes/app_routes.dart';
import 'package:hide_and_squeaks/utils/app_colors/app_colors.dart';
import 'package:hide_and_squeaks/view/components/custom_text/custom_text.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  // Permission statuses
  final List<Map<String, dynamic>> permissions = [
    {
      "icon": Icons.camera_alt,
      "name": "Camera",
      "subtitle": "To take photos and videos of your pets.",
      "permission": Permission.camera,
      "granted": false,
    },
    {
      "icon": Icons.mic,
      "name": "Microphone",
      "subtitle": "To record audio while capturing videos.",
      "permission": Permission.microphone,
      "granted": false,
    },
    {
      "icon": Icons.photo_library,
      "name": "Photos & Videos",
      "subtitle": "To select and save photos/videos.",
      "permission": [Permission.photos, Permission.videos, Permission.storage],
      "granted": false,
    },
    {
      "icon": Icons.location_on,
      "name": "Location",
      "subtitle": "To find nearby pet events/places.",
      "permission": Permission.locationWhenInUse,
      "granted": false,
    },
    {
      "icon": Icons.notifications,
      "name": "Notifications",
      "subtitle": "To get updates about your pet's activities.",
      "permission": Permission.notification,
      "granted": false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    for (var item in permissions) {
      if (item['permission'] is List<Permission>) {
        bool allGranted = true;
        for (Permission p in item['permission']) {
          if (!await p.isGranted) {
            allGranted = false;
            break;
          }
        }
        item['granted'] = allGranted;
      } else {
        item['granted'] = await (item['permission'] as Permission).isGranted;
      }
    }
    setState(() {});
  }

  Future<void> _requestPermission(int index) async {
    dynamic permission = permissions[index]['permission'];

    if (permission is List<Permission>) {
      await permission.request();
    } else {
      await (permission as Permission).request();
    }

    await _checkPermissions();
  }

  Future<void> _requestAllPermissions() async {
    List<Permission> allPermissions = [];
    for (var item in permissions) {
      if (item['permission'] is List<Permission>) {
        allPermissions.addAll(item['permission'] as List<Permission>);
      } else {
        allPermissions.add(item['permission'] as Permission);
      }
    }
    await allPermissions.request();
    await _checkPermissions();

    Get.offAllNamed(AppRoutes.loginScreen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const CustomText(
          text: "Permissions",
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.black,
        ),
        backgroundColor: AppColors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const CustomText(
              text:
                  "To give you the best experience, we need the following permissions:",
              fontSize: 16,
              maxLines: 2,
              textAlign: TextAlign.center,
              color: AppColors.black,
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.separated(
                itemCount: permissions.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) {
                  final item = permissions[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: Icon(item['icon'], color: AppColors.primary),
                    ),
                    title: CustomText(
                      text: item['name'],
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.black,
                    ),
                    subtitle: CustomText(
                      text: item['subtitle'],
                      fontSize: 12,
                      color: Colors.grey,
                      textAlign: TextAlign.start,
                    ),
                    trailing: Checkbox(
                      value: item['granted'],
                      activeColor: AppColors.primary,
                      onChanged: (value) async {
                        if (value == true) {
                          await _requestPermission(index);
                        }
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _requestAllPermissions,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const CustomText(
                text: "Continue",
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
