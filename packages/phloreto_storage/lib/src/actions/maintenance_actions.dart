import 'package:drift/drift.dart';

import '../storage_db.dart';
import 'settings_actions.dart';

mixin MaintenanceActions on StorageDatabaseBase, SettingsActions {
  Future<void> resetFaceData() async {
    await transaction(() async {
      await delete(faces).go();
      await delete(persons).go();
      await update(images).write(const ImagesCompanion(processedAt: Value<int?>(null), error: Value<String?>(null)));
    });
    await vectorIndexStore.invalidate();
  }
}
