import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'cloud_kit_database_platform_interface.dart';
import 'cloud_kit_record_snapshot.dart';

/// An implementation of [CloudKitDatabasePlatform] that uses method channels.
class MethodChannelCloudKitDatabase extends CloudKitDatabasePlatform {
  @override
  Future<CloudKitRecordSnapshot?> fetchRecord(
    String recordType,
    String recordName,
  ) async {
    final value = await methodChannel.invokeMapMethod<Object?, Object?>(
      'fetchRecord',
      {'recordType': recordType, 'recordName': recordName},
    );
    return value == null ? null : CloudKitRecordSnapshot.fromMap(value);
  }

  @override
  Future<bool> saveRecordConditionally(
    String recordType,
    String recordName,
    Map<String, dynamic> data,
    String? expectedChangeTag, {
    Map<String, String> assetPaths = const {},
  }) async {
    if (expectedChangeTag != null && expectedChangeTag.isEmpty) {
      throw ArgumentError('expectedChangeTag 不能为空');
    }
    final saved = await methodChannel
        .invokeMethod<bool>('saveRecordConditionally', {
          'recordType': recordType,
          'recordName': recordName,
          'data': data,
          'expectedChangeTag': expectedChangeTag,
          'assetPaths': assetPaths,
        });
    if (saved == null) throw const FormatException('CloudKit 条件写入缺少结果');
    return saved;
  }

  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('cloud_kit_database');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }

  @override
  Future<void> setContainerId(String containerId) async {
    await methodChannel.invokeMethod('setContainerId', {
      'containerId': containerId,
    });
  }

  @override
  Future<void> saveRecord(
    String recordType,
    String recordName,
    Map<String, dynamic> data, {
    Map<String, String> assetPaths = const {},
  }) async {
    await methodChannel.invokeMethod('saveRecord', {
      'recordType': recordType,
      'recordName': recordName,
      'data': data,
      'assetPaths': assetPaths,
    });
  }

  @override
  Future<void> downloadAsset(
    String recordType,
    String recordName,
    String field,
    String destinationPath,
  ) async {
    await methodChannel.invokeMethod('downloadAsset', {
      'recordType': recordType,
      'recordName': recordName,
      'field': field,
      'destinationPath': destinationPath,
    });
  }

  @override
  Future<List<Map<Object?, Object?>>> queryRecords(String recordType) async {
    final result = await methodChannel.invokeMethod<List<dynamic>>(
      'queryRecords',
      {'recordType': recordType},
    );
    // Cast list elements to Map
    return result?.cast<Map<Object?, Object?>>() ?? [];
  }

  @override
  Future<void> deleteRecord(String recordName) async {
    await methodChannel.invokeMethod('deleteRecord', {
      'recordName': recordName,
    });
  }

  @override
  Future<Map<String, dynamic>> diagnose({String? containerId}) async {
    final args = <String, dynamic>{};
    if (containerId != null) {
      args['containerId'] = containerId;
    }
    final result = await methodChannel.invokeMethod<Map<Object?, Object?>>(
      'diagnose',
      args,
    );
    return result?.map((k, v) => MapEntry(k.toString(), v)) ?? {};
  }
}
