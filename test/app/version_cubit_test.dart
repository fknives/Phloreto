import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:phloreto/app/version_cubit.dart';

void main() {
  group('start', () {
    late VersionCubit sut;

    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: 'phloreto',
        packageName: 'phloreto',
        version: '1.2.3',
        buildNumber: '4',
        buildSignature: '',
      );
      sut = VersionCubit();
      addTearDown(sut.close);
    });

    test('Given platform metadata When the cubit starts Then the version is exposed', () async {
      await pumpEventQueue();

      expect(sut.state, 'v1.2.3');
    });
  });

  group('format', () {
    test('Given a version value When formatted Then missing values fall back to dev', () {
      expect(VersionCubit.format('1.2.3'), 'v1.2.3');
      expect(VersionCubit.format(' 1.2.3 '), 'v1.2.3');
      expect(VersionCubit.format(null), 'dev');
      expect(VersionCubit.format(''), 'dev');
      expect(VersionCubit.format('   '), 'dev');
    });
  });
}
