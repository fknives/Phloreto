import 'dart:async';

import 'package:phloreto/domain/domain.dart';

/// Configurable [ScanService] double shared by app tests.
class FakeScanService implements ScanService {
  FakeScanService({this.startFailure, this.startProgress, this.onDispose, this.disposeBlock});

  AppFailure? startFailure;
  ScanProgress? startProgress;
  Object? cancelError;
  Object? cancelAndWaitError;
  void Function()? onDispose;
  Future<void>? disposeBlock;

  int startCalls = 0;
  int cancelCalls = 0;
  int cancelAndWaitCalls = 0;
  int disposeCalls = 0;

  final StreamController<ScanProgress> _updates = StreamController<ScanProgress>.broadcast();
  bool _disposed = false;

  @override
  Stream<ScanProgress> get updates => _updates.stream;

  void emit(ScanProgress progress) => _updates.add(progress);

  @override
  Future<AppResult<void>> start() async {
    startCalls++;
    final failure = startFailure;
    if (failure != null) return Err<void, AppFailure>(failure);
    final progress = startProgress;
    if (progress != null) emit(progress);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
    final error = cancelError;
    if (error != null) throw error;
  }

  @override
  Future<void> cancelAndWait() async {
    cancelAndWaitCalls++;
    final error = cancelAndWaitError;
    if (error != null) throw error;
    await cancel();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    disposeCalls++;
    onDispose?.call();
    await _updates.close();
    await disposeBlock;
  }
}

/// Configurable [SettingsRepository] double shared by app tests.
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({StorageSummary? stats, RecognitionConfig? config})
    : storage = stats ?? defaultStats,
      _config = config ?? RecognitionConfig.defaults;

  static const defaultStats = StorageSummary(
    faceCount: 12,
    personCount: 4,
    namedPersonCount: 2,
    databaseBytes: 2048,
    walBytes: 1024,
    indexBytes: 1024,
  );

  RecognitionConfig _config;
  StorageSummary storage;

  @override
  RecognitionConfig get config => _config;
  set config(RecognitionConfig value) => _config = value;

  SettingsChange applyChange = SettingsChange.none;
  SettingsFailure? statsFailure;
  SettingsFailure? applyFailure;
  SettingsFailure? resetFailure;
  SettingsFailure? reclusterFailure;
  SettingsFailure? deleteFailure;
  SettingsFailure? invalidateFailure;

  int statsCalls = 0;
  int applyCalls = 0;
  int resetCalls = 0;
  int reclusterCalls = 0;
  int invalidateCalls = 0;
  int deleteCalls = 0;

  @override
  Future<SettingsResult<StorageSummary>> stats() async {
    statsCalls++;
    final failure = statsFailure;
    if (failure != null) return Err<StorageSummary, SettingsFailure>(failure);
    return Ok(storage);
  }

  @override
  Future<SettingsResult<SettingsChange>> apply(RecognitionConfig next) async {
    applyCalls++;
    final failure = applyFailure;
    if (failure != null) return Err<SettingsChange, SettingsFailure>(failure);
    _config = next;
    return Ok(applyChange);
  }

  @override
  Future<SettingsResult<void>> resetFaceData() async {
    resetCalls++;
    final failure = resetFailure;
    if (failure != null) return Err<void, SettingsFailure>(failure);
    return const Ok<void, SettingsFailure>(null);
  }

  @override
  Future<SettingsResult<void>> recluster() async {
    reclusterCalls++;
    final failure = reclusterFailure;
    if (failure != null) return Err<void, SettingsFailure>(failure);
    return const Ok<void, SettingsFailure>(null);
  }

  @override
  Future<SettingsResult<void>> invalidateVectorIndex() async {
    invalidateCalls++;
    final failure = invalidateFailure;
    if (failure != null) return Err<void, SettingsFailure>(failure);
    storage = StorageSummary(
      faceCount: storage.faceCount,
      personCount: storage.personCount,
      namedPersonCount: storage.namedPersonCount,
      databaseBytes: storage.databaseBytes,
      walBytes: 0,
      indexBytes: 0,
    );
    return const Ok<void, SettingsFailure>(null);
  }

  @override
  Future<SettingsResult<void>> deleteDatabase() async {
    deleteCalls++;
    final failure = deleteFailure;
    if (failure != null) return Err<void, SettingsFailure>(failure);
    storage = StorageSummary(
      faceCount: 0,
      personCount: 0,
      namedPersonCount: 0,
      databaseBytes: storage.databaseBytes,
      walBytes: 0,
      indexBytes: 0,
    );
    return const Ok<void, SettingsFailure>(null);
  }
}
