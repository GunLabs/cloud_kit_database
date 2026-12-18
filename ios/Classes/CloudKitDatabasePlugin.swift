import Flutter
import UIKit
import CloudKit
import Network

public class CloudKitDatabasePlugin: NSObject, FlutterPlugin {
  /// 用户配置的容器 ID，未配置时使用默认容器
  private var customContainerId: String?
  private let pathMonitor = NWPathMonitor()

  override init() {
    super.init()
    pathMonitor.start(queue: DispatchQueue(label: "cloud_kit_database.reachability"))
  }

  deinit {
    pathMonitor.cancel()
  }

  private func currentContainerId() -> String {
    customContainerId ?? CKContainer.default().containerIdentifier ?? "<default>"
  }

  private func currentReachability() -> String {
    switch pathMonitor.currentPath.status {
    case .satisfied:
      return "reachable"
    case .unsatisfied:
      return "unreachable"
    case .requiresConnection:
      return "unknown"
    @unknown default:
      return "unknown"
    }
  }

  private var cloudKitSupported: Bool {
#if targetEnvironment(simulator)
    return false
#else
    return true
#endif
  }

  private func cloudKitAvailability(
    accountStatus: CKAccountStatus,
    reachability: String
  ) -> String {
    if !cloudKitSupported || reachability == "unreachable" {
      return "unavailable"
    }
    switch accountStatus {
    case .available:
      return reachability == "reachable" ? "available" : "unknown"
    case .noAccount, .restricted:
      return "unavailable"
    case .couldNotDetermine, .temporarilyUnavailable:
      return "unknown"
    @unknown default:
      return "unknown"
    }
  }

  private func ckErrorCodeName(_ code: CKError.Code) -> String {
    switch code {
    case .internalError:
      return "internalError"
    case .partialFailure:
      return "partialFailure"
    case .networkUnavailable:
      return "networkUnavailable"
    case .networkFailure:
      return "networkFailure"
    case .badContainer:
      return "badContainer"
    case .serviceUnavailable:
      return "serviceUnavailable"
    case .requestRateLimited:
      return "requestRateLimited"
    case .missingEntitlement:
      return "missingEntitlement"
    case .notAuthenticated:
      return "notAuthenticated"
    case .permissionFailure:
      return "permissionFailure"
    case .unknownItem:
      return "unknownItem"
    case .invalidArguments:
      return "invalidArguments"
    case .resultsTruncated:
      return "resultsTruncated"
    case .serverRecordChanged:
      return "serverRecordChanged"
    case .serverRejectedRequest:
      return "serverRejectedRequest"
    case .assetFileNotFound:
      return "assetFileNotFound"
    case .assetFileModified:
      return "assetFileModified"
    case .incompatibleVersion:
      return "incompatibleVersion"
    case .constraintViolation:
      return "constraintViolation"
    case .operationCancelled:
      return "operationCancelled"
    case .changeTokenExpired:
      return "changeTokenExpired"
    case .batchRequestFailed:
      return "batchRequestFailed"
    case .zoneBusy:
      return "zoneBusy"
    case .badDatabase:
      return "badDatabase"
    case .quotaExceeded:
      return "quotaExceeded"
    case .zoneNotFound:
      return "zoneNotFound"
    case .limitExceeded:
      return "limitExceeded"
    case .userDeletedZone:
      return "userDeletedZone"
    case .tooManyParticipants:
      return "tooManyParticipants"
    case .alreadyShared:
      return "alreadyShared"
    case .referenceViolation:
      return "referenceViolation"
    case .managedAccountRestricted:
      return "managedAccountRestricted"
    case .participantMayNeedVerification:
      return "participantMayNeedVerification"
    case .serverResponseLost:
      return "serverResponseLost"
    case .assetNotAvailable:
      return "assetNotAvailable"
    @unknown default:
      return "unknown"
    }
  }

  private func cloudKitHint(for error: CKError) -> String? {
    switch error.code {
    case .serverRejectedRequest:
      return "CloudKit 服务器拒绝了请求。最常见原因是目标容器的 Schema/Indexes 未创建，或请求落到了 Production 环境但 Schema 尚未部署。请检查 Record Type `EncryptedData` 和字段 `payload`/`collection`/`updatedAt`/`version`。"
    case .missingEntitlement:
      return "App 当前签名缺少 CloudKit entitlement，或 App ID / Provisioning Profile 未关联目标容器。"
    case .notAuthenticated:
      return "当前设备未登录 iCloud，或 iCloud Drive / CloudKit 不可用。"
    case .badContainer:
      return "容器 ID 无效，或当前 App 无权访问该 CloudKit 容器。"
    case .permissionFailure:
      if let desc = error.userInfo["NSLocalizedDescription"] as? String, desc.contains("Invalid bundle ID") {
        return "CloudKit 容器未与当前 App Bundle ID 关联。请在 Apple Developer 后台 (developer.apple.com) → Identifiers → \(CKContainer.default().containerIdentifier ?? "?") 中确认：1) iCloud/CloudKit 能力已启用；2) 容器已创建并关联；3) 重新生成 Provisioning Profile。大陆设备还需确认容器已在 GCBD 中国数据中心注册。"
      }
      return "当前 Apple ID 或容器权限不允许执行该 CloudKit 操作。"
    default:
      return nil
    }
  }

  private func buildFlutterError(from error: CKError) -> FlutterError {
    var details: [String: Any] = [
      "code": error.code.rawValue,
      "codeName": ckErrorCodeName(error.code),
      "containerId": currentContainerId(),
      "localizedDescription": error.localizedDescription,
      "userInfo": error.userInfo.description,
    ]

    if let retryAfter = error.retryAfterSeconds {
      details["retryAfterSeconds"] = retryAfter
    }

    if let hint = cloudKitHint(for: error) {
      details["hint"] = hint
    }

    var message = "CloudKit error \(error.code.rawValue) (\(ckErrorCodeName(error.code))): \(error.localizedDescription)"
    if let hint = cloudKitHint(for: error) {
      message += "\nHint: \(hint)"
    }

    return FlutterError(
      code: "CLOUDKIT_ERROR",
      message: message,
      details: details
    )
  }

  /// 获取 CloudKit 私有数据库实例
  private func getDatabase(result: @escaping FlutterResult) -> CKDatabase? {
#if targetEnvironment(simulator)
    result(
      FlutterError(
        code: "UNAVAILABLE",
        message: "CloudKit 在 iOS 模拟器上不可用，请在真机上测试 iCloud 功能。",
        details: nil
      )
    )
    return nil
#else
    if let id = customContainerId, !id.isEmpty {
      return CKContainer(identifier: id).privateCloudDatabase
    }
    return CKContainer.default().privateCloudDatabase
#endif
  }

  private func conditionalFailure(_ error: Error) -> FlutterError {
    let code = (error as? CKError).map { ckErrorCodeName($0.code) } ?? "unknown"
    return FlutterError(code: "CLOUDKIT_ERROR", message: "CloudKit 条件操作失败: \(code)", details: nil)
  }

  private func handleVersionedRecord(_ call: FlutterMethodCall, database: CKDatabase,
                                     result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let type = args["recordType"] as? String, !type.isEmpty,
          let name = args["recordName"] as? String, !name.isEmpty else {
      result(FlutterError(code: "INVALID_ARGS", message: "缺少记录身份", details: nil)); return
    }
    let id = CKRecord.ID(recordName: name)
    if call.method == "fetchRecord" {
      database.fetch(withRecordID: id) { record, error in
        DispatchQueue.main.async {
          if let error = error as? CKError, error.code == .unknownItem { result(nil); return }
          if let error = error { result(self.conditionalFailure(error)); return }
          guard let record = record, record.recordType == type,
                let tag = record.recordChangeTag, !tag.isEmpty else {
            result(FlutterError(code: "INVALID_RECORD", message: "记录身份或系统版本无效", details: nil)); return
          }
          var data: [String: Any] = [:]
          for key in record.allKeys() { data[key] = record[key] }
          result(["recordType": record.recordType, "recordName": record.recordID.recordName,
                  "recordChangeTag": tag, "data": data])
        }
      }
      return
    }
    saveVersionedRecord(args, type: type, id: id, database: database, result: result)
  }

  private func saveVersionedRecord(_ args: [String: Any], type: String, id: CKRecord.ID,
                                   database: CKDatabase, result: @escaping FlutterResult) {
    guard let data = args["data"] as? [String: Any], args.keys.contains("expectedChangeTag"),
          args["expectedChangeTag"] is NSNull || args["expectedChangeTag"] is String else {
      result(FlutterError(code: "INVALID_ARGS", message: "缺少条件写入参数", details: nil)); return
    }
    let expected = args["expectedChangeTag"] as? String
    if let expected = expected, expected.isEmpty {
      result(FlutterError(code: "INVALID_ARGS", message: "系统版本不能为空", details: nil)); return
    }
    let assetPaths = args["assetPaths"] as? [String: String] ?? [:]
    func save(_ record: CKRecord) {
      for (key, value) in data {
        if key.hasPrefix("_") { continue }
        if value is NSNull { record[key] = nil; continue }
        guard let value = value as? CKRecordValue else {
          result(FlutterError(code: "INVALID_ARGS", message: "字段类型无效", details: nil)); return
        }
        record[key] = value
      }
      self.applyAssetPaths(assetPaths, to: record)
      self.commitVersionedRecord(record, database: database, result: result)
    }
    guard let expected = expected else {
      save(CKRecord(recordType: type, recordID: id)); return
    }
    database.fetch(withRecordID: id) { record, error in
      DispatchQueue.main.async {
        if let error = error as? CKError, error.code == .unknownItem { result(false); return }
        if let error = error { result(self.conditionalFailure(error)); return }
        guard let record = record, record.recordType == type,
              let tag = record.recordChangeTag, !tag.isEmpty else {
          result(FlutterError(code: "INVALID_RECORD", message: "记录身份或系统版本无效", details: nil)); return
        }
        guard tag == expected else { result(false); return }
        // 保留读取到的系统版本，后续并发更新仍由服务端条件写拒绝。
        save(record)
      }
    }
  }

  private func commitVersionedRecord(_ record: CKRecord, database: CKDatabase,
                                     result: @escaping FlutterResult) {
    let operation = CKModifyRecordsOperation(recordsToSave: [record], recordIDsToDelete: nil)
    operation.savePolicy = .ifServerRecordUnchanged
    operation.qualityOfService = .userInitiated
    operation.modifyRecordsCompletionBlock = { saved, _, error in
      DispatchQueue.main.async {
        if let failure = error as? CKError {
          let item = failure.partialErrorsByItemID?[record.recordID] as? CKError
          let code = item?.code ?? failure.code
          if code == .serverRecordChanged || code == .unknownItem { result(false); return }
        }
        if let error = error { result(self.conditionalFailure(error)); return }
        guard let saved = saved?.first, saved.recordID == record.recordID,
              saved.recordType == record.recordType,
              let tag = saved.recordChangeTag, !tag.isEmpty else {
          result(FlutterError(code: "INVALID_RECORD", message: "条件写入未返回保存结果", details: nil)); return
        }
        result(true)
      }
    }
    database.add(operation)
  }

  /// 把 CKRecord 转成 Flutter 字典：分离系统 tag、图片字段名与业务字段。
  private func recordToDict(_ record: CKRecord) -> [String: Any] {
    var dict: [String: Any] = [:]
    dict["_recordChangeTag"] = record.recordChangeTag ?? ""
    var assetFields: [String] = []
    for key in record.allKeys() {
      if record[key] is CKAsset {
        assetFields.append(key)
      } else {
        dict[key] = record[key]
      }
    }
    if !assetFields.isEmpty {
      dict["_assetFields"] = assetFields
    }
    dict["recordName"] = record.recordID.recordName
    return dict
  }

  /// 用 CKQueryOperation 翻页拉取整型记录，游标为空才返回全量结果。
  private func queryAllRecords(recordType: String, database: CKDatabase,
                              result: @escaping FlutterResult) {
    var collected: [CKRecord] = []
    func runOperation(_ operation: CKQueryOperation) {
      operation.recordFetchedBlock = { record in
        collected.append(record)
      }
      operation.queryCompletionBlock = { cursor, error in
        if let error = error as? CKError, error.code == .unknownItem {
          // 记录类型不存在视为空集合
          DispatchQueue.main.async { result([]) }
          return
        }
        if let error = error as? CKError {
          DispatchQueue.main.async { result(self.buildFlutterError(from: error)) }
          return
        }
        if let error = error {
          DispatchQueue.main.async {
            result(FlutterError(code: "CLOUDKIT_ERROR", message: error.localizedDescription, details: nil))
          }
          return
        }
        if let cursor = cursor {
          let next = CKQueryOperation(cursor: cursor)
          next.qualityOfService = .userInitiated
          runOperation(next)
          return
        }
        let mapped = collected.map { self.recordToDict($0) }
        DispatchQueue.main.async { result(mapped) }
      }
      database.add(operation)
    }
    let query = CKQuery(recordType: recordType, predicate: NSPredicate(value: true))
    let operation = CKQueryOperation(query: query)
    operation.qualityOfService = .userInitiated
    runOperation(operation)
  }

  /// 把 assetPaths 中的本地文件写成 CKAsset，下划线字段跳过。
  private func applyAssetPaths(_ assetPaths: [String: String], to record: CKRecord) {
    for (field, path) in assetPaths {
      if field.hasPrefix("_") { continue }
      record[field] = CKAsset(fileURL: URL(fileURLWithPath: path))
    }
  }

  private func downloadAsset(_ args: [String: Any], database: CKDatabase,
                            result: @escaping FlutterResult) {
    guard let name = args["recordName"] as? String,
          let field = args["field"] as? String,
          let destinationPath = args["destinationPath"] as? String else {
      result(FlutterError(code: "INVALID_ARGS", message: "Missing arguments for downloadAsset", details: nil))
      return
    }
    let id = CKRecord.ID(recordName: name)
    database.fetch(withRecordID: id) { record, error in
      let destination = URL(fileURLWithPath: destinationPath)
      func fail(_ message: String, _ ckError: CKError?) {
        // 失败时清除可能写入的半成品文件
        try? FileManager.default.removeItem(at: destination)
        DispatchQueue.main.async {
          if let ckError = ckError {
            result(self.buildFlutterError(from: ckError))
          } else {
            result(FlutterError(code: "CLOUDKIT_ERROR", message: message, details: nil))
          }
        }
      }
      if let error = error as? CKError { fail(error.localizedDescription, error); return }
      if let error = error { fail(error.localizedDescription, nil); return }
      guard let record = record,
            let asset = record[field] as? CKAsset,
            let fileURL = asset.fileURL else {
        fail("资产字段 \(field) 缺失", nil); return
      }
      do {
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.copyItem(at: fileURL, to: destination)
        DispatchQueue.main.async { result(nil) }
      } catch {
        fail(error.localizedDescription, nil)
      }
    }
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "cloud_kit_database", binaryMessenger: registrar.messenger())
    let instance = CloudKitDatabasePlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "setContainerId":
      guard let args = call.arguments as? [String: Any],
            let containerId = args["containerId"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing containerId", details: nil))
          return
      }
      customContainerId = containerId
      result(nil)

    case "diagnose":
      // 诊断 CloudKit 连接状态
      let args = call.arguments as? [String: Any]
      let containerId = args?["containerId"] as? String ?? customContainerId
      let container: CKContainer
      if let id = containerId, !id.isEmpty {
        container = CKContainer(identifier: id)
      } else {
        container = CKContainer.default()
      }
      
      var info: [String: Any] = [
        "containerId": container.containerIdentifier ?? "<nil>",
        "customContainerId": customContainerId ?? "<nil>",
      ]
      
      container.accountStatus { status, error in
        switch status {
        case .available:
          info["accountStatus"] = "available"
        case .noAccount:
          info["accountStatus"] = "noAccount"
        case .restricted:
          info["accountStatus"] = "restricted"
        case .couldNotDetermine:
          info["accountStatus"] = "couldNotDetermine"
        case .temporarilyUnavailable:
          info["accountStatus"] = "temporarilyUnavailable"
        @unknown default:
          info["accountStatus"] = "unknown(\(status.rawValue))"
        }
        let reachability = self.currentReachability()
        info["reachability"] = reachability
        info["supported"] = self.cloudKitSupported
        info["availability"] = self.cloudKitAvailability(
          accountStatus: status,
          reachability: reachability
        )
        if let error = error {
          info["accountError"] = error.localizedDescription
        }
        
        // 尝试获取默认容器信息作对比
        let defaultContainer = CKContainer.default()
        info["defaultContainerId"] = defaultContainer.containerIdentifier ?? "<nil>"
        
        DispatchQueue.main.async {
          result(info)
        }
      }

    case "getPlatformVersion":
      result("iOS " + UIDevice.current.systemVersion)
    
    case "fetchRecord", "saveRecordConditionally":
      guard let db = getDatabase(result: result) else { return }
      handleVersionedRecord(call, database: db, result: result)

    case "downloadAsset":
      guard let db = getDatabase(result: result) else { return }
      guard let args = call.arguments as? [String: Any] else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing arguments for downloadAsset", details: nil)); return
      }
      downloadAsset(args, database: db, result: result)

    case "saveRecord":
      guard let db = getDatabase(result: result) else {
        return
      }
      guard let args = call.arguments as? [String: Any],
            let recordType = args["recordType"] as? String,
            let recordName = args["recordName"] as? String,
            let data = args["data"] as? [String: Any] else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing arguments for saveRecord", details: nil))
          return
      }
      
      let recordID = CKRecord.ID(recordName: recordName)
      let record = CKRecord(recordType: recordType, recordID: recordID)
      
      for (key, value) in data {
          if key.hasPrefix("_") { continue }
          if value is NSNull { record[key] = nil; continue }
          record[key] = value as? CKRecordValue
      }
      let assetPaths = args["assetPaths"] as? [String: String] ?? [:]
      applyAssetPaths(assetPaths, to: record)
      
      let operation = CKModifyRecordsOperation(recordsToSave: [record], recordIDsToDelete: nil)
      operation.savePolicy = .allKeys
      operation.qualityOfService = .userInitiated
      
      operation.modifyRecordsCompletionBlock = { savedRecords, deletedRecordIDs, error in
          DispatchQueue.main.async {
              if let error = error as? CKError {
                  result(self.buildFlutterError(from: error))
              } else if let error = error {
                  result(FlutterError(code: "CLOUDKIT_ERROR", message: error.localizedDescription, details: nil))
              } else {
                  result(nil)
              }
          }
      }
      
      db.add(operation)

    case "queryRecords":
      guard let db = getDatabase(result: result) else {
        return
      }
      guard let args = call.arguments as? [String: Any],
            let recordType = args["recordType"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing recordType", details: nil))
          return
      }
      queryAllRecords(recordType: recordType, database: db, result: result)

    case "deleteRecord":
       guard let db = getDatabase(result: result) else {
           return
       }
       guard let args = call.arguments as? [String: Any],
             let recordName = args["recordName"] as? String else {
           result(FlutterError(code: "INVALID_ARGS", message: "Missing recordName", details: nil))
           return
       }
       
       let recordID = CKRecord.ID(recordName: recordName)
       
       db.delete(withRecordID: recordID) { recordID, error in
           DispatchQueue.main.async {
               if let error = error as? CKError {
                   result(self.buildFlutterError(from: error))
               } else if let error = error {
                   result(FlutterError(code: "CLOUDKIT_ERROR", message: error.localizedDescription, details: nil))
               } else {
                   result(nil)
               }
           }
       }

    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
