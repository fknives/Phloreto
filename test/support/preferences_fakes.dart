import 'package:phloreto/domain/domain.dart';

/// Configurable [PreferencesRepository] double shared by app tests.
class FakePreferencesRepository implements PreferencesRepository {
  FakePreferencesRepository({this.imageDetailsOpen = false});

  @override
  bool imageDetailsOpen;
}
