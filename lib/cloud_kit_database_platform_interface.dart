import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'cloud_kit_database_method_channel.dart';
import 'cloud_kit_record_snapshot.dart';

abstract class CloudKitDatabasePlatform extends PlatformInterface {
  Future<CloudKitRecordSnapshot?> fetchRecord(
    String recordType,
    String recordName,
  ) {
    throw UnsupportedError('平台不支持 CloudKit 系统版本读取');
  }

  Future<bool> saveRecordConditionally(
    String recordType,
    String recordName,
    Map<String, dynamic> data,
    String? expectedChangeTag, {
    Map<String, String> assetPaths = const {},
  }) {
    throw UnsupportedError('平台不支持 CloudKit 条件写入');
  }

  /// Constructs a CloudKitDatabasePlatform.
  CloudKitDatabasePlatform() : super(token: _token);

  static final Object _token = Object();

  static CloudKitDatabasePlatform _instance = MethodChannelCloudKitDatabase();

  /// The default instance of [CloudKitDatabasePlatform] to use.
  ///
  /// Defaults to [MethodChannelCloudKitDatabase].
  static CloudKitDatabasePlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [CloudKitDatabasePlatform] when
  /// they register themselves.
  static set instance(CloudKitDatabasePlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }

  /// 设置 CloudKit 容器 ID。
  /// 调用后，后续所有操作将使用指定容器而非默认容器。
  Future<void> setContainerId(String containerId) {
    throw UnimplementedError('setContainerId() has not been implemented.');
  }

  /// Saves a record to the private CloudKit database.
  /// [recordType] is the name of the record type (e.g. "EncryptedPayload").
  /// [recordName] is the unique ID of the record.
  /// [data] is the key-value pairs to save.
  Future<void> saveRecord(
    String recordType,
    String recordName,
    Map<String, dynamic> data, {
    Map<String, String> assetPaths = const {},
  }) {
    throw UnimplementedError('saveRecord() has not been implemented.');
  }

  /// 下载记录指定字段的 CKAsset 到本地路径。
  Future<void> downloadAsset(
    String recordType,
    String recordName,
    String field,
    String destinationPath,
  ) {
    throw UnimplementedError('downloadAsset() has not been implemented.');
  }

  /// Queries all records of a specific type.
  Future<List<Map<Object?, Object?>>> queryRecords(String recordType) {
    throw UnimplementedError('queryRecords() has not been implemented.');
  }

  /// Deletes a record by name.
  Future<void> deleteRecord(String recordName) {
    throw UnimplementedError('deleteRecord() has not been implemented.');
  }

  /// 诊断 CloudKit 连接状态
  Future<Map<String, dynamic>> diagnose({String? containerId}) {
    throw UnimplementedError('diagnose() has not been implemented.');
  }
}
