
import 'dart:async';

import 'package:nitro/nitro.dart';

// Web-targeting specs get their instance factory from the platform shim, which
// resolves to the dart:ffi impl natively and to the WASM bridge on web.
import 'nitro_type_coverage.platform.g.dart';
import 'bg_persist.dart';
import 'tc_shared.native.dart';

part 'nitro_type_coverage.g.dart';

// ── L13: uint64 scalar type ────────────────────────────────────────────────────
// Dart alias so `uint64` is valid syntax in method signatures below.
// ignore: camel_case_types
typedef uint64 = int;

// ── N1: Narrow scalar typedefs (RN Nitro parity) ─────────────────────────────
// These map to narrower C/JVM types on the native side:
//   int8 → Int8/Byte, int16 → Int16/Short, int32 → Int32/Int
//   uint8 → UInt8/Byte, uint16 → UInt16/Short, uint32 → UInt32/Int
//   float → Float/Float (32-bit)
// ignore: camel_case_types
typedef int8 = int;
// ignore: camel_case_types
typedef int16 = int;
// ignore: camel_case_types
typedef int32 = int;
// ignore: camel_case_types
typedef uint8 = int;
// ignore: camel_case_types
typedef uint16 = int;
// ignore: camel_case_types
typedef uint32 = int;
// ignore: camel_case_types
typedef float = double;

@NitroModule(
  ios: NativeImpl.swift,
  android: NativeImpl.kotlin,
  // macOS runs the shared C++ implementation (src/HybridNitroTypeCoverage.cpp)
  // so the Apple C++ bridge — the path NativeImpl.cpp plugins take on
  // iOS/macOS — is exercised by the whole suite; iOS keeps covering Swift.
  macos: NativeImpl.cpp,
  // Explicit per-platform markers, not the generic NativeImpl.cpp shorthand.
  // Windows and Linux each have their own windows/src/HybridNitroTypeCoverage.cpp
  // and linux/src/HybridNitroTypeCoverage.cpp — this is nitrogen link's
  // explicit, immediate signal to keep wiring them separately instead of
  // falling back to sharing src/HybridNitroTypeCoverage.cpp.
  windows: WindowsNativeImpl.cpp,
  linux: LinuxNativeImpl.cpp,
  // Web compiles the SAME src/HybridNitroTypeCoverage.cpp the desktop targets
  // use, through em++ instead of MSVC/GCC — so one implementation is exercised
  // against the whole type surface on every platform, browser included.
  web: WebNativeImpl.wasm,
)
abstract class NitroTypeCoverage extends HybridObject {
  // Default singleton — same as getInstance('default').
  static NitroTypeCoverage get instance => getInstance();

  // Returns the cached instance for [key], creating one on first access.
  // Each unique key maps to a dedicated native impl (string-keyed registry,
  // int64 instanceId used internally for zero-overhead C bridge calls).
  static NitroTypeCoverage getInstance([String key = 'default']) =>
      createNitroTypeCoverageInstance(key);

  // ── Primitives (sync) ──────────────────────────────────────────────────────
  int echoInt(int value);
  double echoDouble(double value);
  bool echoBool(bool value);
  String echoString(String value);

  // ── Multi-param (sync) ────────────────────────────────────────────────────
  int addInts(int a, int b, int c);
  double mulDoubles(double a, double b);
  String joinStrings(String a, String b, String separator);

  // ── DateTime (sync) ───────────────────────────────────────────────────────
  DateTime echoDateTime(DateTime value);
  DateTime? echoNullableDateTime(DateTime? value);

  // ── Nullable primitives (sync) ────────────────────────────────────────────
  int? echoNullableInt(int? value);
  double? echoNullableDouble(double? value);
  bool? echoNullableBool(bool? value);
  String? echoNullableString(String? value);

  // ── Enum ──────────────────────────────────────────────────────────────────
  TcStatus echoStatus(TcStatus value);
  TcStatus? echoNullableStatus(TcStatus? value);

  // ── Struct ────────────────────────────────────────────────────────────────
  TcPoint echoPoint(TcPoint value);

  /// Round-trips every wasm32 struct field slot (see [TcRichStruct]).
  TcRichStruct echoRichStruct(TcRichStruct value);

  /// Round-trips a struct with non-flat (heap) fields: nested struct, record,
  /// variant, String map and NitroAnyMap.
  TcPayloadBag echoPayloadBag(TcPayloadBag value);

  // ── @HybridRecord ─────────────────────────────────────────────────────────
  TcConfig echoConfig(TcConfig value);

  // ── TypedData (zero-copy) — multiple element types ─────────────────────────
  @zeroCopy
  Uint8List echoBytes(Uint8List value);

  @zeroCopy
  Float32List echoFloats(Float32List value);

  @zeroCopy
  Float64List echoFloat64s(Float64List value);

  @zeroCopy
  Int32List echoInt32s(Int32List value);

  // Additional TypedData types (§17 coverage)
  @zeroCopy
  Int8List echoInt8s(Int8List value);

  @zeroCopy
  Int16List echoInt16s(Int16List value);

  @zeroCopy
  Int64List echoInt64s(Int64List value);

  // ── Lists (async — @HybridRecord JSON encoding) ───────────────────────────
  @nitroAsync
  Future<List<int>> echoIntList(List<int> value);

  @nitroAsync
  Future<List<double>> echoDoubleList(List<double> value);

  @nitroAsync
  Future<List<String>> echoStringList(List<String> value);

  @nitroAsync
  Future<List<TcConfig>> echoConfigList(List<TcConfig> values);

  // ── Async (@nitroAsync) ───────────────────────────────────────────────────
  @nitroAsync
  Future<int> asyncInt(int value);

  @nitroAsync
  Future<double> asyncDouble(double value);

  @nitroAsync
  Future<bool> asyncBool(bool value);

  @nitroAsync
  Future<String> asyncString(String value);

  @nitroAsync
  Future<TcConfig> asyncConfig(TcConfig value);

  // ── Async nullable variants ───────────────────────────────────────────────
  @nitroAsync
  Future<int?> asyncNullableInt(int? value);

  @nitroAsync
  Future<double?> asyncNullableDouble(double? value);

  @nitroAsync
  Future<bool?> asyncNullableBool(bool? value);

  @nitroAsync
  Future<String?> asyncNullableString(String? value);

  // Additional async types (§21 coverage)
  @nitroAsync
  Future<TcPoint> asyncPoint(TcPoint value);

  @nitroAsync
  Future<TcStatus?> asyncNullableStatus(TcStatus? value);

  @nitroAsync
  Future<TcMeta> asyncMeta(TcMeta value);

  // ── @HybridRecord with more field types (§22 coverage) ───────────────────
  TcMeta echoMeta(TcMeta value);

  // ── Nitro nullable types — collision-free via binary flag (§23 coverage) ──
  NitroNullableInt echoNullableIntSafe(NitroNullableInt value);
  NitroNullableDouble echoNullableDoubleSafe(NitroNullableDouble value);
  NitroNullableBool echoNullableBoolSafe(NitroNullableBool value);

  // ── @HybridRecord with TypedData fields (§29 coverage) ───────────────────
  // Tests binary codec with Uint8List, Int32List, Float64List inside a record.
  TcDataRecord echoDataRecord(TcDataRecord value);

  // ── Map types — JSON-encoded bridge (§24 coverage) ───────────────────────
  // Maps are encoded as JSON strings over the C bridge (not binary).
  // Only Map<String, T> is supported; non-String keys are a known limitation.
  // Primitive value maps — type-safe, cast via .cast<String, T>()
  Map<String, int> echoIntMap(Map<String, int> value);
  Map<String, String> echoStringMap(Map<String, String> value);
  Map<String, double> echoDoubleMap(Map<String, double> value);
  Map<String, bool> echoBoolMap(Map<String, bool> value);
  // L4: Map<String, @HybridRecord> and Map<String, @NitroVariant> — binary tag-5 encoding.
  Map<String, TcConfig> echoConfigMap(Map<String, TcConfig> value);
  Map<String, TcEvent> echoEventMap(Map<String, TcEvent> value);

  // §72: nullable map VALUES — tag 0 on the String-key wire. int-key maps and
  // enum/record/variant values still cannot carry a null (E018).
  TcOptScalars echoOptScalars(TcOptScalars value);
  Map<String, int?> echoNullableIntMap(Map<String, int?> value);
  Map<String, double?> echoNullableDoubleMap(Map<String, double?> value);
  Map<String, bool?> echoNullableBoolMap(Map<String, bool?> value);
  Map<String, String?> echoNullableStringMap(Map<String, String?> value);

  // ── @HybridRecord with enum field (§25 coverage) ─────────────────────────
  // Tests binary codec with mixed primitive + enum field ordering.
  TcPacket echoPacket(TcPacket value);

  // ── Nullable struct (§26 coverage) ───────────────────────────────────────
  // TcPoint? — null represented as a null pointer (not a sentinel value).
  TcPoint? echoNullablePoint(TcPoint? value);

  // ── #1 Stream<@HybridRecord> (§30 coverage) ──────────────────────────────
  // Tests binary codec round-trip through a stream (not just method returns).
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcConfig> configStream();
  void configureConfigStream(TcConfig seed, int count);

  // ── #2 Nullable @HybridRecord param/return (§30 coverage) ───────────────
  // TcConfig? — null represented via binary null-tag (1B flag + payload).
  TcConfig? echoNullableConfig(TcConfig? value);

  // ── #3 Nested @HybridRecord — record field inside a record (§30 coverage) ─
  TcNested echoNested(TcNested value);

  // ── #4 List<@HybridRecord> as sync param (§30 coverage) ──────────────────
  // Sync (non-async) method accepting List<@HybridRecord> as parameter.
  @nitroAsync
  Future<List<TcConfig>> echoConfigListSync(List<TcConfig> values);

  // ── #5 NitroNullable inside @HybridRecord field (§30 coverage) ───────────
  TcNullableWrapper echoNullableWrapper(TcNullableWrapper value);

  // ── #6 Bidirectional callback — callback that returns a value (§30 coverage)
  // The native side calls Dart with an int and receives an int back.
  void onTransformEvent(int Function(int value) transformCb);

  // ── #5: @HybridStruct embedded in @HybridRecord (§32 coverage) ──────────
  TcStructHolder echoStructHolder(TcStructHolder value);

  // ── #4: Bidirectional callbacks with non-int return types (§32 coverage) ─
  void onStringTransform(String Function(int value) stringCb);
  void onDoubleTransform(double Function(int value) doubleCb);

  // ── #9: Batch stream (§32 coverage) ──────────────────────────────────────
  @NitroStream(backpressure: Backpressure.batch, batchMaxSize: 16)
  Stream<int> batchIntStream();
  void configureBatchStream(int from, int count);

  @NitroStream(backpressure: Backpressure.batch, batchMaxSize: 16)
  Stream<double> batchDoubleStream();
  void configureBatchDoubleStream(List<double> values);

  @NitroStream(backpressure: Backpressure.batch, batchMaxSize: 16)
  Stream<bool> batchBoolStream();
  void configureBatchBoolStream(List<bool> values);

  // ── #4: Bidirectional callbacks with bool and enum returns (§35 coverage) ─
  void onBoolTransform(bool Function(int value) boolCb);
  void onStatusTransform(TcStatus Function(int value) statusCb);

  // ── §35: List<bool> and List<@HybridStruct> param/return ─────────────────
  @nitroAsync
  Future<List<bool>> echoListBool(List<bool> value);

  @nitroAsync
  Future<List<TcPoint>> echoPointList(List<TcPoint> values);

  // §39: sync submit against a shared port; native buffers (callId, value) and
  // posts each drained burst as one kArray for NitroCoalescer to demux.
  void submitCoalesced(int callId, int value, int dartPort);

  // ── §35: @NitroNativeAsync with typed returns ─────────────────────────────
  @nitroNativeAsync
  Future<int> nativeAsyncInt(int value);

  @nitroNativeAsync
  Future<double> nativeAsyncDouble(double value);

  @nitroNativeAsync
  Future<bool> nativeAsyncBool(bool value);

  @nitroNativeAsync
  Future<String> nativeAsyncString(String value);

  // ── N3: @NitroNativeAsync with nullable returns ────────────────────────────
  @nitroNativeAsync
  Future<int?> nativeAsyncNullableInt(int? value);

  @nitroNativeAsync
  Future<double?> nativeAsyncNullableDouble(double? value);

  @nitroNativeAsync
  Future<bool?> nativeAsyncNullableBool(bool? value);

  // ── §67: @NitroNativeAsync param-decoding + return-dispatch coverage ─────
  // Regression coverage for the nitro_generator fix where @NitroNativeAsync's
  // trampoline only decoded nullable-primitive params/returns and forwarded
  // every other category (enum, record, variant, list-of-those, callback) as
  // a raw undecoded bridge value — a Kotlin/Swift compile failure. Plus a
  // handful of previously-broken return categories (bare variant, Map, and a
  // fresh List<@HybridEnum>/List<@NitroVariant> return regression that same
  // record-return fix introduced).
  @nitroNativeAsync
  Future<TcStatus> nativeAsyncStatus(TcStatus value);

  @nitroNativeAsync
  Future<TcStatus?> nativeAsyncNullableStatus(TcStatus? value);

  @nitroNativeAsync
  Future<TcConfig> nativeAsyncConfig(TcConfig value);

  // §74: named OPTIONAL nullable @HybridRecord param on a @NitroNativeAsync
  // method that also returns a record — the `{Settings? settings}` shape.
  // Nothing in this spec used a named-optional param before.
  @nitroNativeAsync
  Future<TcConfig> nativeAsyncPrintText(String text, {TcConfig? settings});

  // §75: implementation identity. Each impl answers with the file it lives in
  // (swift / kotlin / cpp-linux / cpp-windows / cpp-web), so every platform's
  // test proves which implementation its build actually compiled — the class
  // of bug where the wrong file is linked is otherwise invisible when two
  // impls behave identically.
  String implVariant();

  @nitroNativeAsync
  Future<TcConfig?> nativeAsyncNullableConfig(TcConfig? value);

  @nitroNativeAsync
  Future<TcEvent> nativeAsyncEvent(TcEvent value);

  @nitroNativeAsync
  Future<List<TcConfig>> nativeAsyncConfigList(List<TcConfig> values);

  @nitroNativeAsync
  Future<List<TcStatus>> nativeAsyncStatusList(List<TcStatus> values);

  @nitroNativeAsync
  Future<List<TcEvent>> nativeAsyncEventList(List<TcEvent> values);

  @nitroNativeAsync
  Future<List<int>> nativeAsyncIntList(List<int> values);

  @nitroNativeAsync
  Future<int> nativeAsyncWithCallback(int value, void Function(int) callback);

  @nitroNativeAsync
  Future<Map<String, int>> nativeAsyncCounts(int seed);

  @nitroNativeAsync
  Future<uint64?> nativeAsyncNullableUint64(uint64? value);

  // ── §68: @NitroNativeAsync — Map/AnyMap params, struct returns, AnyMap ───
  // Follow-up coverage for the gaps closed after §67: Map<String,V> and
  // NitroAnyMap native-async params (previously deferred), bare
  // @HybridStruct native-async returns on Kotlin (previously no wire format
  // existed at all), and NitroAnyMap as a whole on Swift (previously
  // unimplemented on every dispatch path, not just native-async).
  @nitroNativeAsync
  Future<Map<String, int>> nativeAsyncEchoIntMap(Map<String, int> value);

  @nitroNativeAsync
  Future<TcPoint> nativeAsyncEchoPoint(TcPoint value);

  @nitroNativeAsync
  Future<NitroAnyMap> nativeAsyncEchoAnyMap(NitroAnyMap value);

  // ── §35: Stream<String> — validates the kString emit path ────────────────
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<String> stringStream();
  void configureStringStream(List<String> values);

  // ── §42: Secondary String stream — validates multiple concurrent String streams ──
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<String> batchStringStream();
  void configureBatchStringStream(List<String> values);

  // ── §35: Backpressure.block stream ────────────────────────────────────────
  @NitroStream(backpressure: Backpressure.block)
  Stream<int> blockIntStream();
  void configureBlockIntStream(int from, int count);

  // ── Callbacks with struct and multi-params (§27 coverage) ────────────────
  void onPointEvent(void Function(TcPoint point) pointCb);
  void onDetailEvent(void Function(int id, double score) detailCb);

  // ── Callback parameter ────────────────────────────────────────────────────
  void onIntEvent(void Function(int value) callback);

  // Additional callback types (§19 coverage).
  // Use param name 'boolCb'/'doubleCb' (not 'callback') so the Kotlin generator
  // creates a unique _invoke_boolCb / _invoke_doubleCb with Long-encoded values
  // that reuses the same synchronous path as _invoke_callback.
  void onBoolEvent(void Function(bool value) boolCb);
  void onDoubleEvent(void Function(double value) doubleCb);

  // ── Properties ────────────────────────────────────────────────────────────
  int get precision;
  set precision(int value);

  String get tag;
  set tag(String value);

  double? get nullableRate;
  set nullableRate(double? value);

  bool get enabled;
  set enabled(bool value);

  TcStatus get currentStatus;
  set currentStatus(TcStatus value);

  // Additional nullable primitive properties (§18 coverage)
  int? get nullableCounter;
  set nullableCounter(int? value);

  bool? get optionalFlag;
  set optionalFlag(bool? value);

  // ── Streams ───────────────────────────────────────────────────────────────
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<int> intStream();

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcPoint> pointStream();

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<bool> boolStream();

  // Additional stream types (§20 coverage)
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<double> doubleStream();

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcStatus> statusStream();

  void configureStream(int from, int count);
  void configureDoubleStream(double start, int count);
  void configureStatusStream(int count);

  // ── Error handling ────────────────────────────────────────────────────────
  void throwNative(String message);

  @nitroAsync
  Future<void> throwNativeAsync(String message);

  // §69: @nitroNativeAsync error propagation — previously a thrown native
  // exception was silently discarded and the Future resolved successfully
  // with null (invisible for void methods entirely). Now propagates as a
  // real HybridException, mirroring throwNative/throwNativeAsync above.
  @nitroNativeAsync
  Future<void> throwNativeNativeAsync(String message);

  // §70: desktop C-bridge fixes (GitHub #9) — this module targets
  // windows/linux: NativeImpl.cpp, so it exercises the exact
  // _emitAppleCppDispatch "Windows/Linux: NativeImpl.cpp" branch both bugs
  // were found in.
  //
  // Bug 1 — @NitroResult<record> desktop dispatch didn't compile: the
  // interface declared the virtual as returning NitroCppBuffer, but the
  // dispatch fell through to `std::string _val = g_impl->fn(...)` for any
  // non-double/int/bool @NitroResult return.
  @NitroResult()
  NitroResultValue<TcConfig> getConfigOrFail(bool shouldFail);

  // Bug 2 — an omitted optional record/variant param on a @nitroNativeAsync
  // method arrived as nullptr, but the desktop dispatch unconditionally did
  // `*(int32_t*)ptr` to read the length prefix — segfault before the impl
  // ever ran. Round-tripping the value (rather than a void method) proves
  // the non-null case decodes correctly too, not just "didn't crash".
  @nitroNativeAsync
  Future<TcConfig?> nativeAsyncEchoOptionalConfig(TcConfig? config);

  // ── §79: `...Fast` hot paths + NativeHandle parameters (GH #51/#52) ──────
  // Fast = leaf binding, bare body (no callSync closure), NO error-slot check.
  // Every scalar shape a hot loop would use, plus the contract edge cases:
  // a Fast method that throws natively (swallowed; the next call must be
  // clean because the bridge clears the slot per call) and a Fast method with
  // an arena argument (String) that must keep the arena path.
  int addIntsFast(int a, int b);
  void touchFast();
  // @nitroFast + @nitroNativeAsync: Future signature, inline completion — the
  // native side is a plain sync method and no port is opened.
  @nitroFast
  @nitroNativeAsync
  Future<int> addIntsInline(int a, int b);

  // ── §81: FutureOr<T> signatures ───────────────────────────────────────────
  // Declaring FutureOr<T> drops the `async` wrapper: the inline method
  // returns the value itself (no Future), the dispatched / native-async
  // methods return the bridge future as is. A disposed call throws
  // synchronously. The native side is identical to the Future<T> siblings.
  @nitroFast
  @nitroNativeAsync
  FutureOr<int> addIntsInlineOr(int a, int b);

  @nitroAsync
  FutureOr<int> asyncIntOr(int value);

  @nitroNativeAsync
  FutureOr<String> nativeAsyncStringOr(String value);

  // ── §82: nullable typed-data parameters ───────────────────────────────────
  // null arrives as null on every backend (-1 back); an empty list stays an
  // empty list (0 back).
  int nullableBytesLength(Uint8List? bytes);

  double nullableFloatsSum(Float32List? values);

  @nitroAsync
  Future<int> nullableBytesLengthAsync(Uint8List? bytes);

  // ── §84: coverage gaps ─────────────────────────────────────────────────────
  // Typed-data and DateTime stream items: emitTypedFrames(n) emits n frames on
  // each — bytes i = [i, i, …] (length i % 5), floats i = [i, i + 0.5],
  // dates i = epoch ms i * 1000.
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<Uint8List> get bytesFrames;

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<Float32List> get floatFrames;

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<DateTime> get dateFrames;

  void emitTypedFrames(int count);

  // Unsigned typed-data parameters (sum of elements; uint64 wraps).
  int sumU16(Uint16List values);
  int sumU32(Uint32List values);
  int sumU64(Uint64List values);

  // Remaining nullable typed-data parameters: -1 for null, else the length.
  int nullableI16Length(Int16List? values);
  int nullableF64Length(Float64List? values);
  int nullableU64Length(Uint64List? values);

  // DateTime / String? async results.
  @nitroAsync
  Future<DateTime> asyncDateTime(DateTime value);

  @nitroNativeAsync
  Future<DateTime> nativeAsyncDateTime(DateTime value);

  @nitroNativeAsync
  Future<String?> nativeAsyncNullableString(String? value);

  // double and String? properties.
  double get ratio;
  set ratio(double value);

  String? get label;
  set label(String? value);

  // ── §86: annotated getters ─────────────────────────────────────────────────
  // Method annotations on getters take the method path; natively they stay
  // properties (Swift var, Kotlin val, C++ get_x()).
  @nitroFast
  int get fastLevel; // 42

  @mainThread
  double get mainWidth; // 2.5

  @nitroAsync
  Future<String> get asyncLabel; // 'async-getter'

  @nitroNativeAsync
  Future<int> get nativeAsyncCount; // 7

  // Read/write properties: per-accessor @nitroFast / @mainThread.
  @nitroFast
  int get fastCounter;
  @nitroFast
  set fastCounter(int value);

  @mainThread
  double get mainGain;
  @mainThread
  set mainGain(double value);

  // ── §87: shared types, used by this module and TcSecond ───────────────────
  TcSharedVec scaleVec(TcSharedVec v, double k); // (x * k, y * k)
  TcSharedKind kindAt(int index); // TcSharedKind.values[index % 3]

  double scaleFast(double v, double factor);
  bool notFast(bool v);
  TcStatus nextStatusFast(TcStatus s);
  int? optIncFast(int? v);
  int strLenFast(String s);
  /// Throws natively when [v] < 0 — a Fast-contract violation the bridge
  /// swallows; returns v otherwise.
  int throwsFast(int v);
  /// Byte length written into a buffer from [acquireBuffer]: a plain method
  /// with a NativeHandle parameter now binds `isLeaf: true`.
  int bufferFill(NativeHandle<Void> buffer, int size, int byte);
  int bufferFirstByteFast(NativeHandle<Void> buffer);
  /// The annotation form of the same contract — no suffix in the name.
  @nitroFast
  int addIntsHot(int a, int b);
  @nitroFast
  int bufferFirstByteHot(NativeHandle<Void> buffer);

  // ── §36: @NitroOwned — returns an opaque handle ──────────────────────────
  // acquireBuffer returns an opaque native handle via @NitroOwned.
  @NitroOwned()
  NativeHandle<Void> acquireBuffer(int size);

  // ── §36: @NitroVariant — sealed class round-trip ─────────────────────────
  // echoEvent echoes a TcEvent variant through the C bridge.
  TcEvent echoEvent(TcEvent event);

  // ── §36: @NitroResult — safe division with error result ──────────────────
  // safeDiv returns NitroResultValue<double>: NitroOk(a/b) or NitroErr("division by zero").
  @NitroResult()
  NitroResultValue<double> safeDiv(double a, double b);

  // ── §36: @NitroResult<String> — label validation ─────────────────────────
  // validateLabel returns NitroResultValue<String>: NitroOk(trimmed) or NitroErr("empty label").
  @NitroResult()
  NitroResultValue<String> validateLabel(String label);

  // ── §47: Slow async — deliberate delay for timeout testing ───────────────
  // Returns delayMs after sleeping that many milliseconds.
  // @NitroAsync(timeout: 800) enforces an 800 ms deadline on all platforms.
  @NitroAsync(timeout: 800)
  Future<int> slowAsync(int delayMs);

  // ── §52: Deeply nested @HybridRecord — 3-level nesting ───────────────────
  // TcDeepRecord → TcNested → TcConfig (3 levels of nested record codec).
  TcDeepRecord echoDeepRecord(TcDeepRecord value);

  @nitroAsync
  Future<TcDeepRecord> asyncDeepRecord(TcDeepRecord value);

  // ── §37: @nitroAsync + @NitroOwned/@NitroVariant/@NitroResult combos ─────
  // asyncAcquireBuffer: same allocation as acquireBuffer but dispatched async.
  @nitroAsync
  @NitroOwned()
  Future<NativeHandle<Void>> asyncAcquireBuffer(int size);

  // asyncEchoEvent: variant round-trip on a background thread.
  @nitroAsync
  Future<TcEvent> asyncEchoEvent(TcEvent event);

  // asyncSafeDiv: division with error result, dispatched async.
  @nitroAsync
  @NitroResult()
  Future<NitroResultValue<double>> asyncSafeDiv(double a, double b);

  // asyncValidateLabel: label validation with error result, dispatched async.
  @nitroAsync
  @NitroResult()
  Future<NitroResultValue<String>> asyncValidateLabel(String label);

  // ── §88: @nitroAsync bridge-dispatch shape coverage ───────────────────────
  // @mainThread async: Swift (@MainActor) / Kotlin (Dispatchers.Main.immediate)
  // hop to the main thread; C++ runs the sync export on its worker thread.
  @mainThread
  @nitroAsync
  Future<int> asyncMainAdd(int a, int b);

  // Map param + return through the bridge-dispatched @nitroAsync path.
  @nitroAsync
  Future<Map<String, int>> asyncEchoIntMap(Map<String, int> value);

  // NativeHandle param (borrowed pointer) through the dispatched path.
  @nitroAsync
  Future<int> asyncHandleFirstByte(NativeHandle<Void> buffer);

  // AnyNativeObject param (opaque instance id) through the dispatched path.
  @nitroAsync
  Future<int> asyncAnyNativeId(AnyNativeObject obj);

  // ── §59: Gap 9 — non-contiguous enum round-trip ──────────────────────────
  TcPriority echoPriority(TcPriority value);

  // ── §60: Gap 10 — Backpressure.bufferDrop stream ─────────────────────────
  @NitroStream(backpressure: Backpressure.bufferDrop)
  Stream<int> bufferDropIntStream();
  void configureBufferDropIntStream(int from, int count);

  // ── §61: Gap 13 — @NitroVariant as callback parameter ────────────────────
  void onEventCallback(void Function(TcEvent event) handler);

  // ── §62: Gap 17 — @NitroVariant as Stream item ───────────────────────────
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcEvent> eventStream();
  void configureEventStream(int count);

  // ── §63: List<@HybridEnum> — encode/decode enum list via record codec ─────
  List<TcStatus> getStatusList();
  List<TcStatus> echoStatusList(List<TcStatus> values);

  // ── §64: List<@NitroVariant> — encode/decode variant list via record codec ─
  List<TcEvent> getEventList();
  List<TcEvent> echoEventList(List<TcEvent> values);

  // ── §65: @NitroVariant as property type ──────────────────────────────────
  TcEvent get currentEvent;
  set currentEvent(TcEvent value);

  // ── §66: Nullable enum/String stream items ────────────────────────────────
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcStatus?> nullableStatusStream();
  void configureNullableStatusStream(int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<String?> nullableStringStream();
  void configureNullableStringStream(int count);


  // ── L12: @NitroTuple — positional record round-trip ──────────────────────
  // Wire: uint8_t* / ByteArray — same binary codec as @HybridRecord.
  // Dart: (int, String) positional record; fields via $1, $2.
  TcPair echoPair(TcPair value);
  TcPair? echoNullablePair(TcPair? value);

  // ── L13: uint64 scalar round-trip ─────────────────────────────────────────
  // Wire: uint64_t (non-null) / NitroOptInt64* (nullable, 9-byte packed).
  // Dart: int; Kotlin: Long; Swift: UInt64.
  uint64 echoUint64(uint64 value);
  uint64? echoNullableUint64(uint64? value);

  // ── L13: uint64 stream items ──────────────────────────────────────────────
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<uint64> uint64Stream();
  void configureUint64Stream(int from, int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<uint64?> nullableUint64Stream();
  void configureNullableUint64Stream(int count);

  // ── N1: Narrow scalar types (RN Nitro parity — HybridXxxSpec narrow int/float) ───
  int8 echoInt8(int8 value);
  int16 echoInt16(int16 value);
  int32 echoInt32(int32 value);
  uint8 echoUint8(uint8 value);
  uint16 echoUint16(uint16 value);
  uint32 echoUint32(uint32 value);
  float echoFloat(float value);
  int32? echoNullableInt32(int32? value);
  float? echoNullableFloat(float? value);

  // ── N2: Nullable primitive streams ──────────────────────────────────────────
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<int?> nullableIntStream();
  void configureNullableIntStream(int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<double?> nullableDoubleStream();
  void configureNullableDoubleStream(int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<bool?> nullableBoolStream();
  void configureNullableBoolStream(int count);

  // ── §89: Map / NitroAnyMap / AnyNativeObject / nullable+rich struct streams ─
  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<Map<String, int>> intMapStream();
  void configureIntMapStream(int from, int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<Map<String, int>?> nullableIntMapStream();
  void configureNullableIntMapStream(int from, int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<NitroAnyMap> anyMapStream();
  void configureAnyMapStream(int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<NitroAnyMap?> nullableAnyMapStream();
  void configureNullableAnyMapStream(int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<AnyNativeObject> anyNativeObjectStream();
  void configureAnyNativeObjectStream(int from, int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<AnyNativeObject?> nullableAnyNativeObjectStream();
  void configureNullableAnyNativeObjectStream(int from, int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcPoint?> nullablePointStream();
  void configureNullablePointStream(int from, int count);

  @NitroStream(backpressure: Backpressure.dropLatest)
  Stream<TcRichStruct> richStructStream();
  void configureRichStructStream(int from, int count);
}

// ── Types ─────────────────────────────────────────────────────────────────────

@HybridEnum(nativeValues: [0, 100, 200])
enum TcPriority { low, medium, high }

@HybridEnum()
enum TcStatus { ok, error, pending }

@HybridStruct()
class TcPoint {
  final double x;
  final double y;
  final double z;
  TcPoint({required this.x, required this.y, required this.z});
}

/// §73: nullable SCALAR struct fields. A flat C struct has no spare bit in an
/// int64_t/double/int8_t slot, so each nullable scalar gets a synthesized
/// `<field>HasValue` byte.
@HybridStruct()
class TcOptScalars {
  final int? count;
  final double? ratio;
  final bool? flag;
  final int keep;
  TcOptScalars({this.count, this.ratio, this.flag, required this.keep});
}

@HybridRecord()
class TcConfig {
  final String name;
  final int count;
  final bool enabled;
  final double threshold;
  TcConfig({
    required this.name,
    required this.count,
    required this.enabled,
    required this.threshold,
  });
}

/// A more complex @HybridRecord covering all 4 primitive types with different
/// field ordering — tests that the binary codec is position-stable.
@HybridRecord()
class TcMeta {
  final int version;
  final double weight;
  final bool active;
  final String label;
  TcMeta({
    required this.version,
    required this.weight,
    required this.active,
    required this.label,
  });
}

/// @HybridRecord with a @HybridEnum field — tests binary codec enum encoding.
/// Wire: [int32 name_len][name bytes][int64 sequence][int64 status_rawValue][uint8 valid]
@HybridRecord()
class TcPacket {
  final String name;
  final int sequence;
  final TcStatus status;
  final bool valid;
  TcPacket({
    required this.name,
    required this.sequence,
    required this.status,
    required this.valid,
  });
}

// NitroNullableInt, NitroNullableDouble, NitroNullableBool are part of
// package:nitro — no declaration needed here. Just use them directly.

/// #3: Nested @HybridRecord — a record whose field is another @HybridRecord.
/// Wire: label(string) → config(@HybridRecord inline) → version(int)
/// Tests RecordFieldKind.recordObject path in the binary codec.
@HybridRecord()
class TcNested {
  final String label;
  final TcConfig config; // RecordFieldKind.recordObject
  final int version;
  TcNested({required this.label, required this.config, required this.version});
}

/// #5: @HybridRecord whose fields are NitroNullable library types.
/// Tests RecordFieldKind.recordObject where the nested record is a
/// built-in library type (NitroNullableInt / NitroNullableDouble).
@HybridRecord()
class TcNullableWrapper {
  final NitroNullableInt count;
  final NitroNullableDouble rate;
  final String name;
  TcNullableWrapper({
    required this.count,
    required this.rate,
    required this.name,
  });
}

/// @HybridRecord with TypedData fields (§29 coverage).
/// Tests that binary codec correctly encodes Uint8List, Int32List, Float64List
/// as [4B element_count][element_bytes] inside a record.
@HybridRecord()
class TcDataRecord {
  final Uint8List bytes; // raw binary — [4B len][bytes]
  final Int32List values; // int32 array — [4B count][int32 * count]
  final Float64List scores; // float64 array — [4B count][f64 * count]
  final String label; // string field alongside TypedData
  TcDataRecord({
    required this.bytes,
    required this.values,
    required this.scores,
    required this.label,
  });
}

/// #5: @HybridStruct embedded as a field inside a @HybridRecord (§32 coverage).
/// TcPoint uses RecordFieldKind.struct — each field encoded inline as primitives.
/// Wire: label(string) → origin.x(f64) → origin.y(f64) → origin.z(f64) → radius(f64)
@HybridRecord()
class TcStructHolder {
  final String label;
  final TcPoint origin; // RecordFieldKind.struct — embedded inline
  final double radius;
  TcStructHolder({
    required this.label,
    required this.origin,
    required this.radius,
  });
}

/// Web struct layout coverage: every wasm32 field slot in one struct —
/// `const char*`, `uint8_t*` (+ synthesized int64 count), a nested `TcPoint*`,
/// an int32 enum, an int64 and a 1-byte bool. Field order is deliberate: the
/// bool before an int64 forces alignment padding, which a naively-packed
/// reader gets wrong.
@HybridStruct()
class TcRichStruct {
  final String label;
  final Uint8List bytes;
  final TcPoint origin;
  final TcStatus status;
  final bool ok;
  final int count;
  TcRichStruct({
    required this.label,
    required this.bytes,
    required this.origin,
    required this.status,
    required this.ok,
    required this.count,
  });
}

/// Non-flat @HybridStruct: heap-owned field kinds (nested struct, record,
/// variant, String map, NitroAnyMap) that all cross as owned encoded pointers.
@HybridStruct()
class TcPayloadBag {
  final TcPoint point;
  final TcConfig config;
  final TcEvent event;
  final Map<String, int> counts;
  final NitroAnyMap extras;
  TcPayloadBag({
    required this.point,
    required this.config,
    required this.event,
    required this.counts,
    required this.extras,
  });
}

/// §52: Deeply nested @HybridRecord — 3 levels of nesting.
/// Wire: label(string) → nested(TcNested inline) → depth(int64)
/// TcNested itself contains TcConfig, making this a 3-level record codec.
@HybridRecord()
class TcDeepRecord {
  final String label;
  final TcNested nested;
  final int depth;
  TcDeepRecord({required this.label, required this.nested, required this.depth});
}

/// §36: @NitroVariant sealed class — event cases.
/// Wire format: [4B len][1B tag][case fields].
/// Nullable case fields write a 1-byte presence flag before the field payload.
@NitroVariant()
sealed class TcEvent {
  const TcEvent();
}

class TcEventTap extends TcEvent {
  final int x;
  final int y;
  const TcEventTap({required this.x, required this.y});
}

class TcEventScroll extends TcEvent {
  final double delta;
  const TcEventScroll({required this.delta});
}

class TcEventResize extends TcEvent {
  final int width;
  final int height;
  const TcEventResize({required this.width, required this.height});
}

class TcEventNullable extends TcEvent {
  final int? count;
  final TcStatus? status;
  final TcConfig? config;
  final List<int>? samples;
  const TcEventNullable({
    required this.count,
    required this.status,
    required this.config,
    required this.samples,
  });
}

// ── L12: @NitroTuple — positional record typedef ──────────────────────────────
// Wire: same binary codec as @HybridRecord (uint8_t* / ByteArray blob).
// Dart positional record — fields accessed via $1 (int), $2 (String).
// Generator emits standalone _nitroDecode_TcPair / _nitroEncode_TcPair free
// functions (not extension methods, which cannot be added to typedefs).
@NitroTuple()
typedef TcPair = (int, String);

// ── §76 @NitroEntryPoint — background invocation ─────────────────────────────
// Set by the MAIN isolate before submitting; a fresh isolate/engine sees null,
// which is how the tests prove the work ran elsewhere without dart:isolate.
String? nitroBgMainMarker;

@nitroEntryPoint
Future<String> bgEcho(String text) async => '$text|${nitroBgMainMarker ?? 'fresh'}';

/// Every type family and every parameter shape in one signature.
@nitroEntryPoint
Future<TcConfig> bgTransform(
  TcPoint p,
  TcConfig cfg,
  TcPriority prio,
  List<TcEvent> events,
  Map<String, int> counts,
  DateTime at,
  Uint8List bytes,
  Float64List samples,
  TcPair pair, [
  double scale = 1.0,
]) async {
  final tapSum = events.whereType<TcEventTap>().fold(0, (s, e) => s + e.x + e.y);
  return TcConfig(
    name: '${prio.name}|${events.length}|$tapSum|${counts['a']}|${at.millisecondsSinceEpoch}|${bytes.length}|${samples.first}|${pair.$1}:${pair.$2}',
    count: (cfg.count * scale).round(),
    enabled: !cfg.enabled,
    threshold: p.x + p.y + p.z + cfg.threshold,
  );
}

@nitroEntryPoint
TcEvent bgVariant(TcEvent e) => switch (e) {
  TcEventTap(:final x, :final y) => TcEventScroll(delta: (x + y).toDouble()),
  TcEventScroll(:final delta) => TcEventResize(width: delta.round(), height: -delta.round()),
  TcEventResize(:final width, :final height) => TcEventTap(x: width, y: height),
  _ => e,
};

@nitroEntryPoint
Future<Map<String, List<int?>>> bgNullable(int? a, List<int?> b, TcPoint? c, {String? note, required bool flag}) async => {
  'a': [a],
  'b': b,
  'c': [c?.x.round(), c?.y.round()],
  'note': [note?.length],
  'flag': [flag ? 1 : 0],
};

@nitroEntryPoint
Future<void> bgVoid(int n) async {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be >= 0');
}

@nitroEntryPoint
Future<int> bgThrows(String message) async => throw StateError(message);

/// The background isolate uses the module itself (sync call into native).
@nitroEntryPoint
Future<int> bgCallsModule(int a, int b) async => NitroTypeCoverage.instance.addInts(a, b, 0);

@nitroEntryPoint
Future<int> bgSlow(int ms) async {
  await Future<void>.delayed(Duration(milliseconds: ms));
  return ms;
}

@nitroEntryPoint
NitroAnyMap bgAnyMap(NitroAnyMap m) => m;

@nitroEntryPoint
Future<List<TcPair>> bgTuples(List<TcPair> pairs, TcPair? maybe) async => [...pairs, ?maybe, (pairs.length, 'n')];

// ── §77 @NitroEntryPoint — streams from the background, native-initiated jobs ──
@nitroEntryPoint
Stream<int> bgTicks(int n) async* {
  for (var i = 0; i < n; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    yield i;
  }
}

@nitroEntryPoint
Stream<TcPoint> bgPoints(int n) async* {
  for (var i = 0; i < n; i++) {
    yield TcPoint(x: i.toDouble(), y: i * 2.0, z: 0);
  }
}

@nitroEntryPoint
Stream<int> bgStreamThrows(int after) async* {
  for (var i = 0; i < after; i++) {
    yield i;
  }
  throw StateError('stream boom');
}

/// Never ends on its own — proves cancellation stops the producer.
@nitroEntryPoint
Stream<int> bgInfinite() async* {
  var i = 0;
  while (true) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    yield i++;
  }
}

/// The native-initiated demo entry: a Worker/BroadcastReceiver/URL launch runs
/// it with no Dart submitter; the app reads the persisted line later.
/// Appends its line instead of overwriting: bursts of native-initiated jobs
/// (N broadcasts / URL opens in a row) must all land, in any order.
@nitroEntryPoint
Future<String> bgAppend(String text) async {
  final line = '$text @ ${DateTime.now().toIso8601String()}';
  await appendBgLine(line);
  return line;
}

/// Slow twin of [bgAppend]: a job that is still running while others start
/// and finish, and while the app may be opened or closed around it.
@nitroEntryPoint
Future<String> bgSlowAppend(String text) async {
  await Future<void>.delayed(const Duration(seconds: 3));
  return bgAppend(text);
}

/// Throws with a stack — the error/stack/entry must reach the caller as a
/// NitroBackgroundException (Dart) or the onDone error text (native).
@nitroEntryPoint
Future<String> bgFailAppend(String text) async {
  await appendBgLine('$text failing');
  throw StateError('bgFailAppend: $text');
}

@nitroEntryPoint
Future<String> bgPersist(String text) async {
  final line = '$text @ ${DateTime.now().toIso8601String()}';
  await persistBgResult(line);
  return line;
}

// ── §80: entry points take every parameter kind ────────────────────────────
// Void callbacks are one-way proxies (each call posts its arguments back to
// the submitting isolate), handles cross by address (the caller keeps
// ownership), maps may be int- or enum-keyed, AnyNativeObject crosses by id.
@nitroEntryPoint
Future<int> bgProgress(int steps, void Function(int step, String label) onStep, {void Function()? onDone}) async {
  for (var i = 0; i < steps; i++) {
    onStep(i, 'step-$i');
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  onDone?.call();
  return steps;
}

@nitroEntryPoint
Future<int> bgHandleFirstByte(NativeHandle<Void> buffer) async => NitroTypeCoverage.instance.bufferFirstByteFast(buffer);

@nitroEntryPoint
Future<Map<TcStatus, List<int>>> bgKeyedMaps(Map<int, String> byId, Map<TcStatus, int> counts) async => {
  for (final e in counts.entries) e.key: [e.value, byId.length, ...byId.keys],
};

@nitroEntryPoint
AnyNativeObject bgAnyNative(AnyNativeObject o, List<NativeHandle<Void>?> handles) =>
    AnyNativeObject(o.instanceId + handles.whereType<NativeHandle<Void>>().length);

@nitroEntryPoint
Stream<int> bgTickWithCallback(int n, void Function(int tick) onTick) async* {
  for (var i = 0; i < n; i++) {
    onTick(i);
    yield i * 10;
  }
}

@nitroEntryPoint
Future<List<TcPoint>> bgRecordCallback(List<TcPoint> points, void Function(TcPoint p, TcStatus s) onEach) async {
  for (final p in points) {
    onEach(p, TcStatus.ok);
  }
  return points.reversed.toList();
}
