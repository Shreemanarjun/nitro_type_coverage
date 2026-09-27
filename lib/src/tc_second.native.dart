import 'dart:async';

import 'package:nitro/nitro.dart';

import 'tc_second.platform.g.dart';
import 'tc_shared.native.dart';

part 'tc_second.g.dart';

// ── §87 second module ────────────────────────────────────────────────────────
// A second native module in the same plugin, using the shared types from
// tc_shared.native.dart (as NitroTypeCoverage does).
@NitroModule(
  ios: NativeImpl.swift,
  android: NativeImpl.kotlin,
  macos: NativeImpl.cpp,
  windows: NativeImpl.cpp,
  linux: NativeImpl.cpp,
  web: WebNativeImpl.wasm,
)
abstract class TcSecond extends HybridObject {
  static TcSecond get instance => createTcSecondInstance('default');

  /// a + b.
  TcSharedVec addVec(TcSharedVec a, TcSharedVec b);

  /// alpha → beta → gamma → alpha.
  TcSharedKind nextKind(TcSharedKind kind);

  /// Same tag, weight + 1, codes reversed.
  TcSharedTag bumpTag(TcSharedTag tag);

  @nitroAsync
  Future<TcSharedTag> bumpTagAsync(TcSharedTag tag);

  /// Fixed id: 2 — tells the second module's registry apart from the first's.
  int get moduleId;

  /// emitVecs(n) emits (i, -i) for i in 0..n-1 — a shared struct as stream item.
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcSharedVec> get vecs;
  void emitVecs(int count);
}
