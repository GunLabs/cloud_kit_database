import 'cloud_kit_database_platform_interface.dart';

// ponytail: no-op stub — CloudKit is Apple-only; Android sync is unsupported
class CloudKitDatabaseAndroid extends CloudKitDatabasePlatform {
  static void registerWith() {
    CloudKitDatabasePlatform.instance = CloudKitDatabaseAndroid();
  }

  @override
  Future<String?> getPlatformVersion() async => null;

  @override
  Future<void> setContainerId(String containerId) async {}

  @override
  Future<void> saveRecord(
    String recordType,
    String recordName,
    Map<String, dynamic> data, {
    Map<String, String> assetPaths = const {},
  }) async {}

  @override
  Future<List<Map<Object?, Object?>>> queryRecords(String recordType) async => [];

  @override
  Future<void> deleteRecord(String recordName) async {}

  @override
  Future<Map<String, dynamic>> diagnose({String? containerId}) async =>
      {'platform': 'android', 'supported': false};
}
