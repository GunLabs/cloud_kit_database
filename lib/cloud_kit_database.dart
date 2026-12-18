import 'cloud_kit_database_platform_interface.dart';
import 'cloud_kit_record_snapshot.dart';

export 'cloud_kit_record_snapshot.dart';

export 'cloud_kit_database_android.dart';
export 'cloud_kit_database_windows.dart';

class CloudKitDatabase {
  Future<CloudKitRecordSnapshot?> fetchRecord({
    required String recordType,
    required String recordName,
  }) => CloudKitDatabasePlatform.instance.fetchRecord(recordType, recordName);

  /// null tag 只允许创建；false 表示条件冲突，异常不得降级为无条件写。
  Future<bool> saveRecordConditionally({
    required String recordType,
    required String recordName,
    required Map<String, dynamic> data,
    required String? expectedChangeTag,
    Map<String, String> assetPaths = const {},
  }) => CloudKitDatabasePlatform.instance.saveRecordConditionally(
    recordType,
    recordName,
    _withoutUnderscoreKeys(data),
    expectedChangeTag,
    assetPaths: assetPaths,
  );
  Future<String?> getPlatformVersion() {
    return CloudKitDatabasePlatform.instance.getPlatformVersion();
  }

  /// 设置 CloudKit 容器 ID（如 'iCloud.cn.gunlabs.gfocus'）。
  /// 必须在执行任何读写操作前调用。
  Future<void> setContainerId(String containerId) {
    return CloudKitDatabasePlatform.instance.setContainerId(containerId);
  }

  Future<void> saveRecord({
    required String recordType,
    required String recordName,
    required Map<String, dynamic> data,
    Map<String, String> assetPaths = const {},
  }) {
    return CloudKitDatabasePlatform.instance.saveRecord(
      recordType,
      recordName,
      _withoutUnderscoreKeys(data),
      assetPaths: assetPaths,
    );
  }

  /// 下划线前缀字段是系统元数据（如 _recordChangeTag），不写入 CloudKit。
  static Map<String, dynamic> _withoutUnderscoreKeys(Map<String, dynamic> data) {
    return {
      for (final e in data.entries)
        if (!e.key.startsWith('_')) e.key: e.value,
    };
  }

  /// 下载记录指定字段的 CKAsset 到本地路径。
  Future<void> downloadAsset({
    required String recordType,
    required String recordName,
    required String field,
    required String destinationPath,
  }) {
    return CloudKitDatabasePlatform.instance.downloadAsset(
      recordType,
      recordName,
      field,
      destinationPath,
    );
  }

  Future<List<Map<Object?, Object?>>> queryRecords({
    required String recordType,
  }) {
    return CloudKitDatabasePlatform.instance.queryRecords(recordType);
  }

  Future<void> deleteRecord({required String recordName}) {
    return CloudKitDatabasePlatform.instance.deleteRecord(recordName);
  }

  /// 诊断 CloudKit 连接状态
  Future<Map<String, dynamic>> diagnose({String? containerId}) {
    return CloudKitDatabasePlatform.instance.diagnose(containerId: containerId);
  }
}
