import '../models/models.dart';
import '../storage_db.dart';

Person personFromRow(PersonRow row, {Avatar? avatar}) {
  return Person(
    id: row.id,
    name: row.name,
    avatar: avatar,
    isPinned: row.isPinned,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
