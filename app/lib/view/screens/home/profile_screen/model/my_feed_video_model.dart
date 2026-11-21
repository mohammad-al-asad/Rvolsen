import 'dart:convert';

import '../../../../../service/api_url.dart';

MyVideoFeedModel myVideoFeedModelFromJson(String str) =>
    MyVideoFeedModel.fromJson(json.decode(str));

String myVideoFeedModelToJson(MyVideoFeedModel data) =>
    json.encode(data.toJson());

class MyVideoFeedModel {
  final bool? success;
  final String? message;
  final MyVideoFeedData? data;

  MyVideoFeedModel({
    this.success,
    this.message,
    this.data,
  });

  factory MyVideoFeedModel.fromJson(Map<String, dynamic> json) =>
      MyVideoFeedModel(
        success: json["success"] as bool?,
        message: json["message"] as String?,
        data: json["data"] == null
            ? null
            : MyVideoFeedData.fromJson(json["data"] as Map<String, dynamic>),
      );

  Map<String, dynamic> toJson() => {
    "success": success,
    "message": message,
    "data": data?.toJson(),
  };
}

class MyVideoFeedData {
  final Meta? meta;
  final List<MyVideoFeed>? myVideoFeeds;

  MyVideoFeedData({
    this.meta,
    this.myVideoFeeds,
  });

  factory MyVideoFeedData.fromJson(Map<String, dynamic> json) => MyVideoFeedData(
    meta: json["meta"] == null
        ? null
        : Meta.fromJson(json["meta"] as Map<String, dynamic>),
    myVideoFeeds: json["mysocialFeeds"] == null
        ? []
        : List<MyVideoFeed>.from(
      (json["mysocialFeeds"] as List)
          .map((x) => MyVideoFeed.fromJson(x)),
    ),
  );

  Map<String, dynamic> toJson() => {
    "meta": meta?.toJson(),
    "mysocialFeeds": myVideoFeeds == null
        ? []
        : List<dynamic>.from(myVideoFeeds!.map((x) => x.toJson())),
  };
}

class Meta {
  final int? page;
  final int? limit;
  final int? total;
  final int? totalPage;

  Meta({
    this.page,
    this.limit,
    this.total,
    this.totalPage,
  });

  factory Meta.fromJson(Map<String, dynamic> json) => Meta(
    page: json["page"] as int?,
    limit: json["limit"] as int?,
    total: json["total"] as int?,
    totalPage: json["totalPage"] as int?,
  );

  Map<String, dynamic> toJson() => {
    "page": page,
    "limit": limit,
    "total": total,
    "totalPage": totalPage,
  };
}

class MyVideoFeed {
  final String? id;
  final String? videoUrl; // final, can't be modified later
  final String? title;
  final int? like;
  final DateTime? createdAt;
  final String? thumbnail; // optional thumbnail path

  MyVideoFeed({
    this.id,
    required this.videoUrl,
    this.title,
    this.like,
    this.createdAt,
    this.thumbnail,
  });

  /// Factory constructor from JSON
  factory MyVideoFeed.fromJson(Map<String, dynamic> json) {
    String? rawUrl = json["videoUrl"] as String?;
    String? fullUrl;

    if (rawUrl != null && !rawUrl.startsWith("http")) {
      fullUrl = "${ApiUrl.baseUrl}/$rawUrl"; // compute full URL here
    } else {
      fullUrl = rawUrl;
    }

    return MyVideoFeed(
      id: json["_id"] as String?,
      videoUrl: fullUrl, // full URL assigned at creation
      title: json["title"] as String?,
      like: json["like"] as int?,
      createdAt: json["createdAt"] == null
          ? null
          : DateTime.parse(json["createdAt"] as String),
      thumbnail: json["thumbnail"] as String?,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    "_id": id,
    "videoUrl": videoUrl,
    "title": title,
    "like": like,
    "createdAt": createdAt?.toIso8601String(),
    "thumbnail": thumbnail,
  };
}
