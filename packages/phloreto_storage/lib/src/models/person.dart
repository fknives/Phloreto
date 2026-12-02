import 'avatar.dart';

/// A person and the optional face selected as their avatar.
class Person {
  const Person({
    required this.id,
    required this.isPinned,
    required this.createdAt,
    required this.updatedAt,
    this.name,
    this.avatar,
  });

  final int id;
  final String? name;
  final Avatar? avatar;
  final bool isPinned;
  final int createdAt;
  final int updatedAt;

  @override
  String toString() => 'Person($id, name: $name, avatar: ${avatar?.faceId}, pinned: $isPinned)';
}
