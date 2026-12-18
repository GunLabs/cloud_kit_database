# cloud_kit_database

Flutter plugin for CloudKit database access, with native iOS and macOS implementations and no-op Android and Windows stubs.

## Features

- CloudKit container initialization.
- Record save, query, delete, and conditional save operations.
- CloudKit connection diagnostics.
- Platform interface abstraction for multi-platform expansion.

## Installation

```yaml
dependencies:
  cloud_kit_database:
    git:
      url: https://github.com/GunLabs/cloud_kit_database.git
      ref: v0.1.0
```

## Usage

```dart
import 'package:cloud_kit_database/cloud_kit_database.dart';

await CloudKitDatabase.setContainerId('iCloud.com.example.app');

await CloudKitDatabase.saveRecord(
  recordType: 'Note',
  recordName: 'note-1',
  data: {'title': 'Hello'},
);

final records = await CloudKitDatabase.queryRecords(recordType: 'Note');
```

## Dependencies

- `plugin_platform_interface` — platform interface abstraction.

## Platform Support

| Platform | Implementation |
|---|---|
| iOS | Swift native CloudKit implementation |
| macOS | Swift native CloudKit implementation |
| Android | No-op stub |
| Windows | No-op stub |

## License

MIT
