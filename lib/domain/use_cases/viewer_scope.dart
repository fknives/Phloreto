import '../models/image_order.dart';

/// Selects the ordered image collection that a viewer navigates.
sealed class ViewerScope {
  const ViewerScope();
}

/// The whole library manifest.
final class LibraryScope extends ViewerScope {
  const LibraryScope();
}

/// The images belonging to one person.
final class PersonScope extends ViewerScope {
  const PersonScope(this.personId, {this.order = ImageOrder.name});

  final int personId;
  final ImageOrder order;

  @override
  bool operator ==(Object other) => other is PersonScope && other.personId == personId && other.order == order;

  @override
  int get hashCode => Object.hash(personId, order);
}
