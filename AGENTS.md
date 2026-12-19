# cloud_kit_database

Flutter plugin for CloudKit database access. iOS and macOS are native. Android and Windows are no-op stubs.

## Commands

```bash
flutter pub get
flutter analyze --no-pub
flutter test
```

## Boundary

- Database access only. Do not add app records, sync policy, or UI.
- Depend on the git tag. Do not point docs or imports at a monorepo path.
