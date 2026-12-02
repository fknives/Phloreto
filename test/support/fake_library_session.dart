import 'package:phloreto/data/sources/library_session.dart';
import 'package:phloreto/platform/noop_app_log.dart';

class FakeLibrarySession extends LibrarySession {
  FakeLibrarySession(this.events, {super.log = const NoopAppLog()});

  final List<String> events;

  @override
  Future<void> close() async => events.add('storage');
}
