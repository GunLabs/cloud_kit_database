/// 系统版本只用于条件写入，不属于云业务字段。
class CloudKitRecordSnapshot {
  const CloudKitRecordSnapshot({
    required this.recordType,
    required this.recordName,
    required this.recordChangeTag,
    required this.data,
  });

  final String recordType;
  final String recordName;
  final String recordChangeTag;
  final Map<String, dynamic> data;

  factory CloudKitRecordSnapshot.fromMap(Map<Object?, Object?> value) {
    final type = value['recordType'];
    final name = value['recordName'];
    final tag = value['recordChangeTag'];
    final data = value['data'];
    if (type is! String ||
        type.isEmpty ||
        name is! String ||
        name.isEmpty ||
        tag is! String ||
        tag.isEmpty ||
        data is! Map) {
      throw const FormatException('CloudKit 系统版本或记录无效');
    }
    return CloudKitRecordSnapshot(
      recordType: type,
      recordName: name,
      recordChangeTag: tag,
      data: Map<String, dynamic>.from(data),
    );
  }
}
