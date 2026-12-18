import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_kit_database/cloud_kit_database.dart';
import 'package:cloud_kit_database/cloud_kit_database_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannelCloudKitDatabase platform = MethodChannelCloudKitDatabase();
  const MethodChannel channel = MethodChannel('cloud_kit_database');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          return '42';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('getPlatformVersion', () async {
    expect(await platform.getPlatformVersion(), '42');
  });

  void reply(Future<Object?> Function(MethodCall) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  test('fetch 信封分离系统 tag 与业务 data', () async {
    reply((call) async {
      expect(call.method, 'fetchRecord');
      expect(call.arguments, {
        'recordType': 'EncryptedData',
        'recordName': 'id',
      });
      return {
        'recordType': 'EncryptedData',
        'recordName': 'id',
        'recordChangeTag': 'system-tag',
        'data': {'payload': 'cipher'},
      };
    });
    final value = (await platform.fetchRecord('EncryptedData', 'id'))!;
    expect(value.recordChangeTag, 'system-tag');
    expect(value.data, {'payload': 'cipher'});
  });

  test('null 才表示不存在；缺 tag 是损坏响应', () async {
    reply((_) async => null);
    expect(await platform.fetchRecord('EncryptedData', 'id'), isNull);
    reply(
      (_) async => {
        'recordType': 'EncryptedData',
        'recordName': 'id',
        'data': {},
      },
    );
    await expectLater(
      platform.fetchRecord('EncryptedData', 'id'),
      throwsFormatException,
    );
  });

  test('conditional 空响应与平台错误均不能成功', () async {
    reply((_) async => null);
    await expectLater(
      platform.saveRecordConditionally('EncryptedData', 'id', {}, null),
      throwsFormatException,
    );
    reply((_) async => throw PlatformException(code: 'CLOUDKIT_ERROR'));
    await expectLater(
      platform.fetchRecord('EncryptedData', 'id'),
      throwsA(isA<PlatformException>()),
    );
    await expectLater(
      platform.saveRecordConditionally('EncryptedData', 'id', {}, 'tag'),
      throwsA(isA<PlatformException>()),
    );
  });

  test('saveRecord 分离图片文件并剔除下划线字段', () async {
    late MethodCall captured;
    reply((call) async {
      captured = call;
      return null;
    });
    await CloudKitDatabase().saveRecord(
      recordType: 'Garment',
      recordName: '_g_garment-new-1',
      data: {'name': '衬衫', '_recordChangeTag': 'drop-me'},
      assetPaths: {'image': '/tmp/image.png'},
    );
    expect(captured.method, 'saveRecord');
    final args = captured.arguments as Map;
    expect((args['assetPaths'] as Map)['image'], '/tmp/image.png');
    expect((args['data'] as Map).containsKey('_recordChangeTag'), isFalse);
    expect((args['data'] as Map)['name'], '衬衫');
  });

  test('saveRecord 保留值为 null 的 data 键', () async {
    late MethodCall captured;
    reply((call) async {
      captured = call;
      return null;
    });
    await CloudKitDatabase().saveRecord(
      recordType: 'Settings',
      recordName: '_settings',
      data: {'reminderWeekday': null, 'currency': 'CNY'},
    );
    final data = (captured.arguments as Map)['data'] as Map;
    expect(data.containsKey('reminderWeekday'), isTrue);
    expect(data['reminderWeekday'], isNull);
  });

  test('downloadAsset 透传四个参数', () async {
    late MethodCall captured;
    reply((call) async {
      captured = call;
      return null;
    });
    await CloudKitDatabase().downloadAsset(
      recordType: 'Garment',
      recordName: '_g_garment-new-1',
      field: 'image',
      destinationPath: '/tmp/out.png',
    );
    expect(captured.method, 'downloadAsset');
    expect(captured.arguments, {
      'recordType': 'Garment',
      'recordName': '_g_garment-new-1',
      'field': 'image',
      'destinationPath': '/tmp/out.png',
    });
  });

  test('queryRecords 参数仅含 recordType', () async {
    late MethodCall captured;
    reply((call) async {
      captured = call;
      return <dynamic>[];
    });
    await CloudKitDatabase().queryRecords(recordType: 'Garment');
    expect(captured.method, 'queryRecords');
    expect(captured.arguments, {'recordType': 'Garment'});
  });

  for (final tag in [null, 'expected']) {
    test('conditional 参数保留显式 expectedTag=$tag', () async {
      reply((call) async {
        expect(call.method, 'saveRecordConditionally');
        expect(
          (call.arguments as Map).containsKey('expectedChangeTag'),
          isTrue,
        );
        expect((call.arguments as Map)['expectedChangeTag'], tag);
        expect((call.arguments as Map)['data'], {'payload': 'cipher'});
        return false;
      });
      expect(
        await platform.saveRecordConditionally('EncryptedData', 'id', {
          'payload': 'cipher',
        }, tag),
        isFalse,
      );
    });
  }
}
