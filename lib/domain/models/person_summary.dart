import 'package:phloreto/app/language/language.dart';

import 'image_box.dart';

class PersonAvatar {
  const PersonAvatar({
    required this.faceId,
    required this.relativePath,
    required this.box,
    required this.imageWidth,
    required this.imageHeight,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PersonAvatar &&
          runtimeType == other.runtimeType &&
          faceId == other.faceId &&
          relativePath == other.relativePath &&
          box == other.box &&
          imageWidth == other.imageWidth &&
          imageHeight == other.imageHeight;

  @override
  int get hashCode => Object.hash(faceId, relativePath, box, imageWidth, imageHeight);
  final int faceId;

  @override
  String toString() {
    return 'PersonAvatar{faceId: $faceId, relativePath: $relativePath, box: $box, imageWidth: $imageWidth, imageHeight: $imageHeight}';
  }

  final String relativePath;
  final ImageBox box;
  final int imageWidth;
  final int imageHeight;
}

class PersonSummary {
  const PersonSummary({required this.id, required this.name, required this.isPinned, this.avatar});

  final int id;
  final String? name;
  final bool isPinned;
  final PersonAvatar? avatar;

  String displayName(En l) => name?.trim().isNotEmpty == true ? name!.trim() : l.unnamed;

  String get searchName => name?.trim() ?? '';

  PersonSummary copyWith({String? name, bool? isPinned, PersonAvatar? avatar, bool clearAvatar = false}) {
    return PersonSummary(
      id: id,
      name: name ?? this.name,
      isPinned: isPinned ?? this.isPinned,
      avatar: clearAvatar ? null : (avatar ?? this.avatar),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PersonSummary &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          isPinned == other.isPinned &&
          avatar == other.avatar;

  @override
  int get hashCode => Object.hash(id, name, isPinned, avatar);

  @override
  String toString() {
    return 'PersonSummary{id: $id, name: $name, isPinned: $isPinned, avatar: $avatar}';
  }
}
