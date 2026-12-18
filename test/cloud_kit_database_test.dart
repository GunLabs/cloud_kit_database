import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_kit_database/cloud_kit_database.dart';
import 'package:cloud_kit_database/cloud_kit_database_platform_interface.dart';
import 'package:cloud_kit_database/cloud_kit_database_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockCloudKitDatabasePlatform
    with MockPlatformInterfaceMixin
    implements CloudKitDatabasePlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');

  @override
  Future<void> setContainerId(String containerId) async {}

  @override
  Future<void> deleteRecord(String recordName) async {}

  @override
  Future<CloudKitRecordSnapshot?> fetchRecord(
    String recordType,
    String recordName,
  ) async => null;

  @override
  Future<bool> saveRecordConditionally(
    String recordType,
    String recordName,
    Map<String, dynamic> data,
    String? expectedChangeTag, {
    Map<String, String> assetPaths = const {},
  }) async => true;

  @override
  Future<List<Map<Object?, Object?>>> queryRecords(String recordType) async =>
      [];

  @override
  Future<void> saveRecord(
    String recordType,
    String recordName,
    Map<String, dynamic> data, {
    Map<String, String> assetPaths = const {},
  }) async {}

  @override
  Future<void> downloadAsset(
    String recordType,
    String recordName,
    String field,
    String destinationPath,
  ) async {}

  @override
  Future<Map<String, dynamic>> diagnose({String? containerId}) async => {};
}

void main() {
  final CloudKitDatabasePlatform initialPlatform =
      CloudKitDatabasePlatform.instance;

  test('Windows 新条件能力 fail closed，旧 no-op 接口保持', () async {
    final platform = CloudKitDatabaseWindows();
    expect(
      () => platform.fetchRecord('EncryptedData', 'id'),
      throwsUnsupportedError,
    );
    expect(
      () => platform.saveRecordConditionally('EncryptedData', 'id', {}, null),
      throwsUnsupportedError,
    );
    await platform.saveRecord('EncryptedData', 'id', {});
    expect(await platform.queryRecords('EncryptedData'), isEmpty);
  });

  test('$MethodChannelCloudKitDatabase is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelCloudKitDatabase>());
  });

  test('getPlatformVersion', () async {
    CloudKitDatabase cloudKitDatabasePlugin = CloudKitDatabase();
    MockCloudKitDatabasePlatform fakePlatform = MockCloudKitDatabasePlatform();
    CloudKitDatabasePlatform.instance = fakePlatform;

    expect(await cloudKitDatabasePlugin.getPlatformVersion(), '42');
  });
}
