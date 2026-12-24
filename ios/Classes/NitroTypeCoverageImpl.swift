import Foundation
import Combine
#if canImport(NitroTypeCoverageCpp)
import NitroTypeCoverageCpp // Dart_CObject / Dart_PostCObject_DL (SPM C++ module)
#endif

/// Complete echo implementation of HybridNitroTypeCoverageProtocol.
/// Every method returns exactly what it receives.
/// Used to verify the Nitro bridge correctly serialises/deserialises every type.
@objc(NitroTypeCoverageModuleImpl)
public class NitroTypeCoverageModuleImpl: NSObject, HybridNitroTypeCoverageProtocol, NitroTypeCoverageImplementationProvider {

    /// The bridge finds this provider on first use; no Flutter plugin class is needed.
    public static func registerNitroTypeCoverageImplementation() {
        NitroTypeCoverageRegistry.register(NitroTypeCoverageModuleImpl())
    }

    // ── Streams ───────────────────────────────────────────────────────────────
    private let _intStreamSubject = PassthroughSubject<Int64, Never>()
    private let _pointStreamSubject = PassthroughSubject<TcPoint, Never>()
    private let _boolStreamSubject = PassthroughSubject<Bool, Never>()
    private let _doubleStreamSubject = PassthroughSubject<Double, Never>()
    private let _statusStreamSubject = PassthroughSubject<TcStatus, Never>()

    public var intStream: AnyPublisher<Int64, Never> { _intStreamSubject.eraseToAnyPublisher() }
    public var pointStream: AnyPublisher<TcPoint, Never> { _pointStreamSubject.eraseToAnyPublisher() }
    public var boolStream: AnyPublisher<Bool, Never> { _boolStreamSubject.eraseToAnyPublisher() }
    public var doubleStream: AnyPublisher<Double, Never> { _doubleStreamSubject.eraseToAnyPublisher() }
    public var statusStream: AnyPublisher<TcStatus, Never> { _statusStreamSubject.eraseToAnyPublisher() }

    // ── Properties ────────────────────────────────────────────────────────────
    public var precision: Int64 = 0
    public var tag: String = ""
    public var nullableRate: Double? = nil
    public var enabled: Bool = false
    public var currentStatus: TcStatus = .ok
    public var nullableCounter: Int64? = nil
    public var optionalFlag: Bool? = nil

    // ── Primitives ────────────────────────────────────────────────────────────
    public func echoInt(value: Int64) -> Int64 { value }
    public func echoDouble(value: Double) -> Double { value }
    public func echoBool(value: Bool) -> Bool { value }
    public func echoString(value: String) -> String { value }
    public func implVariant() -> String { "swift" }

    // ── Multi-param ───────────────────────────────────────────────────────────
    public func addInts(a: Int64, b: Int64, c: Int64) -> Int64 { a &+ b &+ c }
    public func mulDoubles(a: Double, b: Double) -> Double { a * b }
    public func joinStrings(a: String, b: String, separator: String) -> String { a + separator + b }

    // ── DateTime ─────────────────────────────────────────────────────────────
    public func echoDateTime(value: Date) -> Date { value }
    public func echoNullableDateTime(value: Date?) -> Date? { value }

    // ── Nullable primitives ───────────────────────────────────────────────────
    public func echoNullableInt(value: Int64?) -> Int64? { value }
    public func echoNullableDouble(value: Double?) -> Double? { value }
    public func echoNullableBool(value: Bool?) -> Bool? { value }
    public func echoNullableString(value: String?) -> String? { value }

    // ── Enum ──────────────────────────────────────────────────────────────────
    public func echoStatus(value: TcStatus) -> TcStatus { value }
    public func echoNullableStatus(value: TcStatus?) -> TcStatus? { value }

    // ── Struct ────────────────────────────────────────────────────────────────
    public func echoPoint(value: TcPoint) -> TcPoint { value }
    public func echoRichStruct(value: TcRichStruct) -> TcRichStruct { value }
    public func echoPayloadBag(value: TcPayloadBag) -> TcPayloadBag { value }

    // ── @HybridRecord ─────────────────────────────────────────────────────────
    public func echoConfig(value: TcConfig) -> TcConfig { value }

    // ── TypedData (zero-copy) ─────────────────────────────────────────────────
    public func echoBytes(value: Data) -> Data { value }
    public func echoFloats(value: [Float]) -> [Float] { value }
    public func echoFloat64s(value: [Double]) -> [Double] { value }
    public func echoInt32s(value: [Int32]) -> [Int32] { value }
    public func echoInt8s(value: Data) -> Data { value }
    public func echoInt16s(value: [Int16]) -> [Int16] { value }
    public func echoInt64s(value: [Int64]) -> [Int64] { value }

    // ── Lists (async) ─────────────────────────────────────────────────────────
    public func echoIntList(value: [Int64]) async throws -> [Int64] { value }
    public func echoDoubleList(value: [Double]) async throws -> [Double] { value }
    public func echoStringList(value: [String]) async throws -> [String] { value }
    public func echoConfigList(values: [TcConfig]) async throws -> [TcConfig] { values }

    // ── Async ─────────────────────────────────────────────────────────────────
    public func asyncInt(value: Int64) async throws -> Int64 { value }
    public func asyncIntOr(value: Int64) async throws -> Int64 { value }
    public func asyncDouble(value: Double) async throws -> Double { value }
    public func asyncBool(value: Bool) async throws -> Bool { value }
    public func asyncString(value: String) async throws -> String { value }
    public func asyncConfig(value: TcConfig) async throws -> TcConfig { value }

    // ── Async nullable ────────────────────────────────────────────────────────
    public func asyncNullableInt(value: Int64?) async throws -> Int64? { value }
    public func asyncNullableDouble(value: Double?) async throws -> Double? { value }
    public func asyncNullableBool(value: Bool?) async throws -> Bool? { value }
    public func asyncNullableString(value: String?) async throws -> String? { value }

    // ── @HybridRecord (TcMeta) ───────────────────────────────────────────────
    public func echoMeta(value: TcMeta) -> TcMeta { value }
    public func asyncMeta(value: TcMeta) async throws -> TcMeta { value }

    // ── NitroNullable built-in types (from package:nitro) ────────────────────
    // These types have no sentinel collision — all values including Int64.min,
    // NaN, and every bool state round-trip correctly on all platforms.
    public func echoNullableIntSafe(value: NitroNullableInt) -> NitroNullableInt { value }
    public func echoNullableDoubleSafe(value: NitroNullableDouble) -> NitroNullableDouble { value }
    public func echoNullableBoolSafe(value: NitroNullableBool) -> NitroNullableBool { value }

    // ── Maps (§24 + L4) ──────────────────────────────────────────────────────
    public func echoIntMap(value: [String: Int64]) -> [String: Int64] { value }
    public func echoStringMap(value: [String: String]) -> [String: String] { value }
    public func echoDoubleMap(value: [String: Double]) -> [String: Double] { value }
    public func echoBoolMap(value: [String: Bool]) -> [String: Bool] { value }
    // §72: nullable map values — the shared codec carries tag 0 as NSNull,
    // so the pass-through echo needs no special handling.
    public func echoOptScalars(value: TcOptScalars) -> TcOptScalars { value }
    public func echoNullableIntMap(value: [String: Int64?]) -> [String: Int64?] { value }
    public func echoNullableDoubleMap(value: [String: Double?]) -> [String: Double?] { value }
    public func echoNullableBoolMap(value: [String: Bool?]) -> [String: Bool?] { value }
    public func echoNullableStringMap(value: [String: String?]) -> [String: String?] { value }
    public func echoConfigMap(value: [String: TcConfig]) -> [String: TcConfig] { value }
    public func echoEventMap(value: [String: TcEvent]) -> [String: TcEvent] { value }

    // ── @HybridRecord with TypedData fields (§29) ────────────────────────────
    public func echoDataRecord(value: TcDataRecord) -> TcDataRecord { value }

    // ── §30: 6 new type coverage features ────────────────────────────────────

    // #1 Stream<TcConfig>
    private let _configStreamSubject = PassthroughSubject<TcConfig, Never>()
    public var configStream: AnyPublisher<TcConfig, Never> { _configStreamSubject.eraseToAnyPublisher() }
    public func configureConfigStream(seed: TcConfig, count: Int64) {
        Task {
            for i in 0..<count {
                _configStreamSubject.send(TcConfig(
                    name: "\(seed.name)-\(i)", count: seed.count + i,
                    enabled: seed.enabled, threshold: seed.threshold + Double(i) * 0.1))
            }
        }
    }

    // #2 Nullable @HybridRecord
    public func echoNullableConfig(value: TcConfig?) -> TcConfig? { value }

    // #3 Nested @HybridRecord
    public func echoNested(value: TcNested) -> TcNested { value }

    // #4 List<TcConfig> sync param
    public func echoConfigListSync(values: [TcConfig]) async throws -> [TcConfig] { values }

    // #5 NitroNullable inside @HybridRecord
    public func echoNullableWrapper(value: TcNullableWrapper) -> TcNullableWrapper { value }

    // #6 Bidirectional callback — native calls Dart, receives a value back
    public func onTransformEvent(transformCb: @escaping (Int64) -> Int64) {
        // Call the Dart callback with 42 and verify we get a transformed value back
        let _ = transformCb(42)
    }

    // ── @HybridRecord with enum field (§25) ───────────────────────────────────
    public func echoPacket(value: TcPacket) -> TcPacket { value }

    // ── Nullable struct (§26) ─────────────────────────────────────────────────
    public func echoNullablePoint(value: TcPoint?) -> TcPoint? { value }

    // ── #5: @HybridStruct in @HybridRecord (§32) ──────────────────────────────
    public func echoStructHolder(value: TcStructHolder) -> TcStructHolder { value }

    // ── #4: Bidirectional callbacks with non-int returns (§32) ───────────────
    public func onStringTransform(stringCb: @escaping (Int64) -> String) {
        _ = stringCb(42)  // Native calls Dart with 42, gets back a String
    }
    public func onDoubleTransform(doubleCb: @escaping (Int64) -> Double) {
        _ = doubleCb(7)  // Native calls Dart with 7, gets back a Double
    }

    // ── #9: Batch stream (§32) ─────────────────────────────────────────────────
    // Each configure starts a FRESH sequence (§38 re-subscribe contract):
    // cancel a still-running previous sender so a new subscriber never
    // receives tail items from an earlier configure's range.
    private var _batchIntWork: DispatchWorkItem?
    private var _batchIntSubject = PassthroughSubject<Int64, Never>()
    public var batchIntStream: AnyPublisher<Int64, Never> {
        _batchIntSubject.eraseToAnyPublisher()
    }
    public func configureBatchStream(from: Int64, count: Int64) {
        _batchIntWork?.cancel()
        var work: DispatchWorkItem!
        work = DispatchWorkItem { [weak self] in
            for i in 0..<count {
                if work.isCancelled { return }
                self?._batchIntSubject.send(from + i)
            }
        }
        _batchIntWork = work
        DispatchQueue.global().async(execute: work)
    }

    private var _batchDoubleWork: DispatchWorkItem?
    private var _batchDoubleSubject = PassthroughSubject<Double, Never>()
    public var batchDoubleStream: AnyPublisher<Double, Never> {
        _batchDoubleSubject.eraseToAnyPublisher()
    }
    public func configureBatchDoubleStream(values: [Double]) {
        _batchDoubleWork?.cancel()
        var work: DispatchWorkItem!
        work = DispatchWorkItem { [weak self] in
            for v in values {
                if work.isCancelled { return }
                self?._batchDoubleSubject.send(v)
            }
        }
        _batchDoubleWork = work
        DispatchQueue.global().async(execute: work)
    }

    private var _batchBoolWork: DispatchWorkItem?
    private var _batchBoolSubject = PassthroughSubject<Bool, Never>()
    public var batchBoolStream: AnyPublisher<Bool, Never> {
        _batchBoolSubject.eraseToAnyPublisher()
    }
    public func configureBatchBoolStream(values: [Bool]) {
        _batchBoolWork?.cancel()
        var work: DispatchWorkItem!
        work = DispatchWorkItem { [weak self] in
            for v in values {
                if work.isCancelled { return }
                self?._batchBoolSubject.send(v)
            }
        }
        _batchBoolWork = work
        DispatchQueue.global().async(execute: work)
    }

    private var _batchStringSubject = PassthroughSubject<String, Never>()
    public var batchStringStream: AnyPublisher<String, Never> {
        _batchStringSubject.eraseToAnyPublisher()
    }
    public func configureBatchStringStream(values: [String]) {
        DispatchQueue.global().async { [weak self] in
            for v in values { self?._batchStringSubject.send(v) }
        }
    }

    // ── §35: Bool/enum bidirectional callbacks ────────────────────────────────
    public func onBoolTransform(boolCb: @escaping (Int64) -> Bool) {
        _ = boolCb(42)  // Dart returns true when value == 42
    }
    public func onStatusTransform(statusCb: @escaping (Int64) -> TcStatus) {
        _ = statusCb(42)  // Dart returns .ok for 42
    }

    // ── §35: List<bool> and List<TcPoint> ────────────────────────────────────
    public func echoListBool(value: [Bool]) async throws -> [Bool] { value }
    public func echoPointList(values: [TcPoint]) async throws -> [TcPoint] { values }

    // ── §35: @NitroNativeAsync with typed returns ──────────────────────────────
    public func nativeAsyncInt(value: Int64) async throws -> Int64 { value }
    public func nativeAsyncDouble(value: Double) async throws -> Double { value }
    public func nativeAsyncBool(value: Bool) async throws -> Bool { value }
    public func nativeAsyncString(value: String) async throws -> String { value }
    public func nativeAsyncStringOr(value: String) async throws -> String { value }

    // ── §35: Stream<String> ───────────────────────────────────────────────────
    private let _stringStreamSubject = PassthroughSubject<String, Never>()
    public var stringStream: AnyPublisher<String, Never> { _stringStreamSubject.eraseToAnyPublisher() }
    public func configureStringStream(values: [String]) {
        DispatchQueue.global().async { [weak self] in
            for v in values { self?._stringStreamSubject.send(v) }
        }
    }

    // ── §35: Backpressure.block stream ────────────────────────────────────────
    private let _blockIntSubject = PassthroughSubject<Int64, Never>()
    public var blockIntStream: AnyPublisher<Int64, Never> { _blockIntSubject.eraseToAnyPublisher() }
    public func configureBlockIntStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count { self?._blockIntSubject.send(from + i) }
        }
    }

    // ── Callbacks with struct and multi-params (§27) ──────────────────────────
    public func onPointEvent(pointCb: @escaping (TcPoint) -> Void) {
        pointCb(TcPoint(x: 1.0, y: 2.0, z: 3.0))
    }
    public func onDetailEvent(detailCb: @escaping (Int64, Double) -> Void) {
        detailCb(42, 9.81)
    }

    // ── Async additions ───────────────────────────────────────────────────────
    public func asyncPoint(value: TcPoint) async throws -> TcPoint { value }
    public func asyncNullableStatus(value: TcStatus?) async throws -> TcStatus? { value }

    // ── Callback ──────────────────────────────────────────────────────────────
    public func onIntEvent(callback: @escaping (Int64) -> Void) {
        // Fire immediately with a test value so Dart can verify the callback fires
        callback(42)
    }
    public func onBoolEvent(boolCb: @escaping (Bool) -> Void) { boolCb(true) }
    public func onDoubleEvent(doubleCb: @escaping (Double) -> Void) { doubleCb(2.71828) }

    // ── Stream control ────────────────────────────────────────────────────────
    public func configureStream(from: Int64, count: Int64) {
        Task {
            for i in 0..<count {
                let v = from + i
                _intStreamSubject.send(v)
                _pointStreamSubject.send(TcPoint(x: Double(v), y: Double(v) * 0.5, z: 0.0))
                _boolStreamSubject.send(v % 2 == 0)
            }
        }
    }
    public func configureDoubleStream(start: Double, count: Int64) {
        Task {
            for i in 0..<count { _doubleStreamSubject.send(start + Double(i)) }
        }
    }
    public func configureStatusStream(count: Int64) {
        let statuses: [TcStatus] = [.ok, .error, .pending]
        Task {
            for i in 0..<count { _statusStreamSubject.send(statuses[Int(i) % statuses.count]) }
        }
    }

    // ── Error handling ────────────────────────────────────────────────────────
    public func throwNative(message: String) {
        NSException(name: NSExceptionName("NativeTestError"), reason: message, userInfo: nil).raise()
    }

    public func throwNativeAsync(message: String) async throws {
        throw NSError(domain: "NativeTestError", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    public func throwNativeNativeAsync(message: String) async throws {
        throw NSError(domain: "NativeTestError", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    // ── §70: desktop C-bridge fixes (GitHub #9) ───────────────────────────────
    // Swift/Kotlin/JNI never had these bugs — the fixes were entirely in the
    // Windows/Linux desktop-C++ dispatch generator — but these methods are
    // still exercised on Android/iOS/macOS to lock in the round-trip.
    public func getConfigOrFail(shouldFail: Bool) throws -> TcConfig {
        if shouldFail { throw NSError(domain: "NitroTypeCoverage", code: 3, userInfo: [NSLocalizedDescriptionKey: "getConfigOrFail: shouldFail was true"]) }
        return TcConfig(name: "desktop-fix", count: 9, enabled: true, threshold: 1.5)
    }

    public func nativeAsyncEchoOptionalConfig(config: TcConfig?) async throws -> TcConfig? {
        return config
    }

    // ── §36: @NitroOwned ─────────────────────────────────────────────────────
    public func acquireBuffer(size: Int64) -> UnsafeMutableRawPointer? {
        // Allocate a raw buffer of `size` bytes; Dart side wraps it in NativeHandle + finalizer.
        return UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: 16)
    }

    // ── §79: Fast hot paths + NativeHandle params (GH #51/#52) ───────────────
    public func addIntsFast(a: Int64, b: Int64) -> Int64 { a &+ b }
    public func touchFast() {}
    public func addIntsInline(a: Int64, b: Int64) -> Int64 { a &+ b }
    public func addIntsInlineOr(a: Int64, b: Int64) -> Int64 { a &+ b }
    public func nullableBytesLength(bytes: Data?) -> Int64 { bytes.map { Int64($0.count) } ?? -1 }
    public func nullableFloatsSum(values: [Float]?) -> Double { values.map { Double($0.reduce(0, +)) } ?? -1 }
    public func nullableBytesLengthAsync(bytes: Data?) async throws -> Int64 { bytes.map { Int64($0.count) } ?? -1 }

    // ── §84 coverage gaps ──
    private let _bytesFramesSubject = PassthroughSubject<Data, Never>()
    private let _floatFramesSubject = PassthroughSubject<[Float], Never>()
    private let _dateFramesSubject = PassthroughSubject<Date, Never>()
    public var bytesFrames: AnyPublisher<Data, Never> { _bytesFramesSubject.eraseToAnyPublisher() }
    public var floatFrames: AnyPublisher<[Float], Never> { _floatFramesSubject.eraseToAnyPublisher() }
    public var dateFrames: AnyPublisher<Date, Never> { _dateFramesSubject.eraseToAnyPublisher() }
    public func emitTypedFrames(count: Int64) {
        for i in 0..<count {
            _bytesFramesSubject.send(Data(repeating: UInt8(truncatingIfNeeded: i), count: Int(i % 5)))
            _floatFramesSubject.send([Float(i), Float(i) + 0.5])
            _dateFramesSubject.send(Date(timeIntervalSince1970: Double(i)))
        }
    }
    public func sumU16(values: [UInt16]) -> Int64 { values.reduce(0) { $0 + Int64($1) } }
    public func sumU32(values: [UInt32]) -> Int64 { values.reduce(0) { $0 + Int64($1) } }
    // Uint64List arrives as [Int64] with the same bits.
    public func sumU64(values: [Int64]) -> Int64 { Int64(bitPattern: values.reduce(UInt64(0)) { $0 &+ UInt64(bitPattern: $1) }) }
    public func nullableI16Length(values: [Int16]?) -> Int64 { values.map { Int64($0.count) } ?? -1 }
    public func nullableF64Length(values: [Double]?) -> Int64 { values.map { Int64($0.count) } ?? -1 }
    public func nullableU64Length(values: [Int64]?) -> Int64 { values.map { Int64($0.count) } ?? -1 }
    public func asyncDateTime(value: Date) async throws -> Date { value }
    public func nativeAsyncDateTime(value: Date) async throws -> Date { value }
    public func nativeAsyncNullableString(value: String?) async throws -> String? { value }
    public var ratio: Double = 0
    public var label: String? = nil
    // §86 annotated getters: still Swift properties.
    public var fastLevel: Int64 { 42 }
    public var mainWidth: Double { Thread.isMainThread ? 2.5 : -1 }
    public var asyncLabel: String { get async throws { "async-getter" } }
    public var nativeAsyncCount: Int64 { get async throws { 7 } }
    // §87 shared types
    public func scaleVec(v: TcSharedVec, k: Double) -> TcSharedVec { TcSharedVec(x: v.x * k, y: v.y * k) }
    public func kindAt(index: Int64) -> TcSharedKind { TcSharedKind(rawValue: index % 3)! }
    public var fastCounter: Int64 = 0
    private var _mainGain: Double = 0
    // -1 records an accessor that ran off the main thread.
    public var mainGain: Double {
        get { Thread.isMainThread ? _mainGain : -1 }
        set { _mainGain = Thread.isMainThread ? newValue : -1 }
    }
    public func scaleFast(v: Double, factor: Double) -> Double { v * factor }
    public func notFast(v: Bool) -> Bool { !v }
    public func nextStatusFast(s: TcStatus) -> TcStatus { TcStatus(rawValue: (s.rawValue + 1) % 3)! }
    public func optIncFast(v: Int64?) -> Int64? { v.map { $0 &+ 1 } }
    public func strLenFast(s: String) -> Int64 { Int64(s.utf8.count) }
    public func throwsFast(v: Int64) -> Int64 {
        if v < 0 { NSException(name: NSExceptionName("NativeTestError"), reason: "throwsFast: negative", userInfo: nil).raise() }
        return v
    }
    public func bufferFill(buffer: UnsafeMutableRawPointer?, size: Int64, byte: Int64) -> Int64 {
        guard let b = buffer, size > 0 else { return 0 }
        memset(b, Int32(truncatingIfNeeded: byte), Int(size))
        return size
    }
    public func addIntsHot(a: Int64, b: Int64) -> Int64 { a &+ b }
    public func bufferFirstByteHot(buffer: UnsafeMutableRawPointer?) -> Int64 {
        guard let b = buffer else { return -1 }
        return Int64(b.load(as: UInt8.self))
    }
    public func bufferFirstByteFast(buffer: UnsafeMutableRawPointer?) -> Int64 {
        guard let b = buffer else { return -1 }
        return Int64(b.load(as: UInt8.self))
    }

    // ── §36: @NitroVariant ────────────────────────────────────────────────────
    public func echoEvent(event: TcEvent) -> TcEvent { return event }

    // ── §36: @NitroResult ─────────────────────────────────────────────────────
    public func safeDiv(a: Double, b: Double) throws -> Double {
        if b == 0.0 { throw NSError(domain: "NitroTypeCoverage", code: 1, userInfo: [NSLocalizedDescriptionKey: "division by zero"]) }
        return a / b
    }

    public func validateLabel(label: String) throws -> String {
        let trimmed = label.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { throw NSError(domain: "NitroTypeCoverage", code: 2, userInfo: [NSLocalizedDescriptionKey: "empty label"]) }
        return trimmed
    }

    // ── §47: Slow async — deliberate delay for timeout testing ────────────────
    public func slowAsync(delayMs: Int64) async throws -> Int64 {
        try await Task.sleep(nanoseconds: UInt64(delayMs) * 1_000_000)
        return delayMs
    }

    // ── §52: Deeply nested @HybridRecord ─────────────────────────────────────
    public func echoDeepRecord(value: TcDeepRecord) -> TcDeepRecord { value }
    public func asyncDeepRecord(value: TcDeepRecord) async throws -> TcDeepRecord { value }

    // ── §37: @nitroAsync + @NitroOwned/@NitroVariant/@NitroResult ────────────
    public func asyncAcquireBuffer(size: Int64) async throws -> UnsafeMutableRawPointer? {
        return UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: 16)
    }

    public func asyncEchoEvent(event: TcEvent) async throws -> TcEvent { return event }

    public func asyncSafeDiv(a: Double, b: Double) async throws -> Double {
        if b == 0.0 { throw NSError(domain: "NitroTypeCoverage", code: 1, userInfo: [NSLocalizedDescriptionKey: "division by zero"]) }
        return a / b
    }

    public func asyncValidateLabel(label: String) async throws -> String {
        let trimmed = label.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { throw NSError(domain: "NitroTypeCoverage", code: 2, userInfo: [NSLocalizedDescriptionKey: "empty label"]) }
        return trimmed
    }

    // ── §88: @nitroAsync bridge-dispatch shape coverage ───────────────────────
    @MainActor
    public func asyncMainAdd(a: Int64, b: Int64) async throws -> Int64 {
        Thread.isMainThread ? a &+ b : -1
    }

    public func asyncEchoIntMap(value: [String: Int64]) async throws -> [String: Int64] { value }

    public func asyncHandleFirstByte(buffer: UnsafeMutableRawPointer?) async throws -> Int64 {
        guard let b = buffer else { return -1 }
        return Int64(b.load(as: UInt8.self))
    }

    public func asyncAnyNativeId(obj: Int64) async throws -> Int64 { obj }

    // ── §59: Gap 9 — non-contiguous enum round-trip ───────────────────────────
    public func echoPriority(value: TcPriority) -> TcPriority { value }

    // ── §60: Gap 10 — Backpressure.bufferDrop stream ─────────────────────────
    private let _bufferDropIntSubject = PassthroughSubject<Int64, Never>()
    public var bufferDropIntStream: AnyPublisher<Int64, Never> { _bufferDropIntSubject.eraseToAnyPublisher() }
    public func configureBufferDropIntStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count { self?._bufferDropIntSubject.send(from + i) }
        }
    }

    // ── §61: Gap 13 — @NitroVariant as callback parameter ────────────────────
    public func onEventCallback(handler: @escaping (TcEvent) -> Void) {
        handler(.tap(x: 10, y: 20))
        handler(.scroll(delta: 1.5))
    }

    // ── §62: Gap 17 — @NitroVariant as Stream item ───────────────────────────
    private let _eventStreamSubject = PassthroughSubject<TcEvent, Never>()
    public var eventStream: AnyPublisher<TcEvent, Never> { _eventStreamSubject.eraseToAnyPublisher() }
    public func configureEventStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                if i % 2 == 0 {
                    self?._eventStreamSubject.send(.tap(x: i, y: i * 2))
                } else {
                    self?._eventStreamSubject.send(.scroll(delta: Double(i)))
                }
            }
        }
    }

    // ── §63: List<@HybridEnum> ────────────────────────────────────────────────
    public func getStatusList() -> [TcStatus] { [.ok, .error, .pending] }
    public func echoStatusList(values: [TcStatus]) -> [TcStatus] { values }

    // ── §64: List<@NitroVariant> ──────────────────────────────────────────────
    public func getEventList() -> [TcEvent] {
        [.tap(x: 1, y: 2), .scroll(delta: 3.5), .resize(width: 100, height: 200)]
    }
    public func echoEventList(values: [TcEvent]) -> [TcEvent] { values }

    // ── §65: @NitroVariant as property type ──────────────────────────────────
    public var currentEvent: TcEvent = .tap(x: 0, y: 0)

    // ── §66: Nullable enum/String stream items ────────────────────────────────
    private let _nullableStatusStreamSubject = PassthroughSubject<TcStatus?, Never>()
    public var nullableStatusStream: AnyPublisher<TcStatus?, Never> { _nullableStatusStreamSubject.eraseToAnyPublisher() }
    public func configureNullableStatusStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                if i % 3 == 0 { self?._nullableStatusStreamSubject.send(nil) }
                else if i % 3 == 1 { self?._nullableStatusStreamSubject.send(.ok) }
                else { self?._nullableStatusStreamSubject.send(.error) }
            }
        }
    }

    private let _nullableStringStreamSubject = PassthroughSubject<String?, Never>()
    public var nullableStringStream: AnyPublisher<String?, Never> { _nullableStringStreamSubject.eraseToAnyPublisher() }
    public func configureNullableStringStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                self?._nullableStringStreamSubject.send(i % 2 == 0 ? nil : "item\(i)")
            }
        }
    }

    // ── L12: @NitroTuple round-trip ───────────────────────────────────────────
    public func echoPair(value: TcPair) -> TcPair { value }
    public func echoNullablePair(value: TcPair?) -> TcPair? { value }

    // ── L13: uint64 round-trip ────────────────────────────────────────────────
    public func echoUint64(value: UInt64) -> UInt64 { value }
    public func echoNullableUint64(value: UInt64?) -> UInt64? { value }

    // ── L13: uint64 streams ───────────────────────────────────────────────────
    private let _uint64StreamSubject = PassthroughSubject<UInt64, Never>()
    public var uint64Stream: AnyPublisher<UInt64, Never> { _uint64StreamSubject.eraseToAnyPublisher() }
    public func configureUint64Stream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count { self?._uint64StreamSubject.send(UInt64(bitPattern: from + i)) }
        }
    }

    private let _nullableUint64StreamSubject = PassthroughSubject<UInt64?, Never>()
    public var nullableUint64Stream: AnyPublisher<UInt64?, Never> { _nullableUint64StreamSubject.eraseToAnyPublisher() }
    public func configureNullableUint64Stream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                self?._nullableUint64StreamSubject.send(i % 2 == 0 ? nil : UInt64(i))
            }
        }
    }

    // ── N1: Narrow scalar types (bridge always uses widest type; typedef aliases are transparent) ───
    public func echoInt8(value: Int64) -> Int64 { value }
    public func echoInt16(value: Int64) -> Int64 { value }
    public func echoInt32(value: Int64) -> Int64 { value }
    public func echoUint8(value: Int64) -> Int64 { value }
    public func echoUint16(value: Int64) -> Int64 { value }
    public func echoUint32(value: Int64) -> Int64 { value }
    public func echoFloat(value: Double) -> Double { value }
    public func echoNullableInt32(value: Int64?) -> Int64? { value }
    public func echoNullableFloat(value: Double?) -> Double? { value }

    // ── N2: Nullable primitive streams ────────────────────────────────────────
    private let _nullableIntStreamSubject = PassthroughSubject<Int64?, Never>()
    public var nullableIntStream: AnyPublisher<Int64?, Never> { _nullableIntStreamSubject.eraseToAnyPublisher() }
    public func configureNullableIntStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                self?._nullableIntStreamSubject.send(i % 2 == 0 ? nil : i)
            }
        }
    }

    private let _nullableDoubleStreamSubject = PassthroughSubject<Double?, Never>()
    public var nullableDoubleStream: AnyPublisher<Double?, Never> { _nullableDoubleStreamSubject.eraseToAnyPublisher() }
    public func configureNullableDoubleStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                self?._nullableDoubleStreamSubject.send(i % 2 == 0 ? nil : Double(i) * 0.5)
            }
        }
    }

    private let _nullableBoolStreamSubject = PassthroughSubject<Bool?, Never>()
    public var nullableBoolStream: AnyPublisher<Bool?, Never> { _nullableBoolStreamSubject.eraseToAnyPublisher() }
    public func configureNullableBoolStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let v: Bool? = i % 3 == 0 ? nil : (i % 3 == 1 ? true : false)
                self?._nullableBoolStreamSubject.send(v)
            }
        }
    }

    // ── §89: Map / NitroAnyMap / AnyNativeObject / nullable+rich struct streams
    private let _intMapStreamSubject = PassthroughSubject<[String: Int64], Never>()
    public var intMapStream: AnyPublisher<[String: Int64], Never> { _intMapStreamSubject.eraseToAnyPublisher() }
    public func configureIntMapStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let v = from + i
                self?._intMapStreamSubject.send(["from": v, "double": v * 2])
            }
        }
    }

    private let _nullableIntMapStreamSubject = PassthroughSubject<[String: Int64]?, Never>()
    public var nullableIntMapStream: AnyPublisher<[String: Int64]?, Never> { _nullableIntMapStreamSubject.eraseToAnyPublisher() }
    public func configureNullableIntMapStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let v = from + i
                self?._nullableIntMapStreamSubject.send(i % 2 == 0 ? nil : ["from": v])
            }
        }
    }

    private let _anyMapStreamSubject = PassthroughSubject<[String: Any], Never>()
    public var anyMapStream: AnyPublisher<[String: Any], Never> { _anyMapStreamSubject.eraseToAnyPublisher() }
    public func configureAnyMapStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let item: [String: Any] = ["count": i, "label": "item\(i)", "ok": i % 2 == 0]
                self?._anyMapStreamSubject.send(item)
            }
        }
    }

    private let _nullableAnyMapStreamSubject = PassthroughSubject<[String: Any]?, Never>()
    public var nullableAnyMapStream: AnyPublisher<[String: Any]?, Never> { _nullableAnyMapStreamSubject.eraseToAnyPublisher() }
    public func configureNullableAnyMapStream(count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let item: [String: Any]? = i % 2 == 0 ? nil : ["count": i]
                self?._nullableAnyMapStreamSubject.send(item)
            }
        }
    }

    private let _anyNativeObjectStreamSubject = PassthroughSubject<Int64, Never>()
    public var anyNativeObjectStream: AnyPublisher<Int64, Never> { _anyNativeObjectStreamSubject.eraseToAnyPublisher() }
    public func configureAnyNativeObjectStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count { self?._anyNativeObjectStreamSubject.send(from + i) }
        }
    }

    private let _nullableAnyNativeObjectStreamSubject = PassthroughSubject<Int64?, Never>()
    public var nullableAnyNativeObjectStream: AnyPublisher<Int64?, Never> { _nullableAnyNativeObjectStreamSubject.eraseToAnyPublisher() }
    public func configureNullableAnyNativeObjectStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let v: Int64? = i % 2 == 0 ? nil : from + i
                self?._nullableAnyNativeObjectStreamSubject.send(v)
            }
        }
    }

    private let _nullablePointStreamSubject = PassthroughSubject<TcPoint?, Never>()
    public var nullablePointStream: AnyPublisher<TcPoint?, Never> { _nullablePointStreamSubject.eraseToAnyPublisher() }
    public func configureNullablePointStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let v = from + i
                let item: TcPoint? = i % 2 == 0 ? nil : TcPoint(x: Double(v), y: Double(v) * 0.5, z: 0.0)
                self?._nullablePointStreamSubject.send(item)
            }
        }
    }

    private let _richStructStreamSubject = PassthroughSubject<TcRichStruct, Never>()
    public var richStructStream: AnyPublisher<TcRichStruct, Never> { _richStructStreamSubject.eraseToAnyPublisher() }
    public func configureRichStructStream(from: Int64, count: Int64) {
        DispatchQueue.global().async { [weak self] in
            for i in 0..<count {
                let v = from + i
                let item = TcRichStruct(
                    label: "rich-\(v)",
                    bytes: Data([UInt8(truncatingIfNeeded: v), UInt8(truncatingIfNeeded: v + 1)]),
                    origin: TcPoint(x: Double(v), y: Double(v) * 0.5, z: 0.0),
                    status: .ok,
                    ok: v % 2 == 0,
                    count: v
                )
                self?._richStructStreamSubject.send(item)
            }
        }
    }

    // ── N3: @NitroNativeAsync with nullable returns ───────────────────────────
    public func nativeAsyncNullableInt(value: Int64?) async throws -> Int64? { value }
    public func nativeAsyncNullableDouble(value: Double?) async throws -> Double? { value }
    public func nativeAsyncNullableBool(value: Bool?) async throws -> Bool? { value }

    // ── §67: @NitroNativeAsync param-decoding + return-dispatch coverage ─────
    public func nativeAsyncStatus(value: TcStatus) async throws -> TcStatus { value }
    public func nativeAsyncNullableStatus(value: TcStatus?) async throws -> TcStatus? { value }
    public func nativeAsyncConfig(value: TcConfig) async throws -> TcConfig { value }
    // §74: absent settings → record built from the text; present → echo it with name = text.
    public func nativeAsyncPrintText(text: String, settings: TcConfig?) async throws -> TcConfig {
        guard let s = settings else { return TcConfig(name: text, count: Int64(text.count), enabled: false, threshold: 0.0) }
        return TcConfig(name: text, count: s.count, enabled: s.enabled, threshold: s.threshold)
    }
    public func nativeAsyncNullableConfig(value: TcConfig?) async throws -> TcConfig? { value }
    public func nativeAsyncEvent(value: TcEvent) async throws -> TcEvent { value }
    public func nativeAsyncConfigList(values: [TcConfig]) async throws -> [TcConfig] { values }
    public func nativeAsyncStatusList(values: [TcStatus]) async throws -> [TcStatus] { values }
    public func nativeAsyncEventList(values: [TcEvent]) async throws -> [TcEvent] { values }
    public func nativeAsyncIntList(values: [Int64]) async throws -> [Int64] { values }
    public func nativeAsyncWithCallback(value: Int64, callback: @escaping (Int64) -> Void) async throws -> Int64 {
        callback(value)
        return value * 2
    }
    public func nativeAsyncCounts(seed: Int64) async throws -> [String: Int64] { ["a": seed, "b": seed * 2] }
    public func nativeAsyncNullableUint64(value: UInt64?) async throws -> UInt64? { value }

    // ── §68: @NitroNativeAsync — Map/AnyMap params, struct returns, AnyMap ───
    public func nativeAsyncEchoIntMap(value: [String: Int64]) async throws -> [String: Int64] { value }
    public func nativeAsyncEchoPoint(value: TcPoint) async throws -> TcPoint { value }
    public func nativeAsyncEchoAnyMap(value: [String: Any]) async throws -> [String: Any] { value }

    // §39: buffer (callId, value) on a serial queue; flush as one kArray after a
    // short window so a burst shares one wake.
    private let _coalQueue = DispatchQueue(label: "nitro.tc.coalesce")
    private var _coalBuf: [(Int64, Int64)] = []
    private var _coalPort: Int64 = 0
    private var _coalScheduled = false

    public func submitCoalesced(callId: Int64, value: Int64, dartPort: Int64) {
        _coalQueue.async {
            self._coalPort = dartPort
            self._coalBuf.append((callId, value))
            if !self._coalScheduled {
                self._coalScheduled = true
                self._coalQueue.asyncAfter(deadline: .now() + .microseconds(200)) {
                    self._flushCoalesce()
                }
            }
        }
    }

    private func _flushCoalesce() {
        _coalScheduled = false
        guard !_coalBuf.isEmpty, _coalPort != 0 else { return }
        let batch = _coalBuf
        _coalBuf.removeAll(keepingCapacity: true)
        let port = _coalPort
        let n = batch.count * 2
        var elems = [Dart_CObject](repeating: Dart_CObject(), count: n)
        for i in 0..<batch.count {
            elems[2 * i].type = Dart_CObject_kInt64
            elems[2 * i].value.as_int64 = batch[i].0
            elems[2 * i + 1].type = Dart_CObject_kInt64
            elems[2 * i + 1].value.as_int64 = batch[i].1
        }
        elems.withUnsafeMutableBufferPointer { ebuf in
            var ptrs: [UnsafeMutablePointer<Dart_CObject>?] =
                (0..<n).map { ebuf.baseAddress! + $0 }
            ptrs.withUnsafeMutableBufferPointer { pbuf in
                var arr = Dart_CObject()
                arr.type = Dart_CObject_kArray
                arr.value.as_array.length = Int(n)
                arr.value.as_array.values = pbuf.baseAddress
                _ = Dart_PostCObject_DL(port, &arr)
            }
        }
    }
}

// §87: the second module (Swift on iOS), on the shared types.
@objc(TcSecondModuleImpl)
public class TcSecondModuleImpl: NSObject, HybridTcSecondProtocol, TcSecondImplementationProvider {
    private let _vecs = PassthroughSubject<TcSharedVec, Never>()

    public static func registerTcSecondImplementation() {
        TcSecondRegistry.register(TcSecondModuleImpl())
    }

    public override init() { super.init() }
    public func addVec(a: TcSharedVec, b: TcSharedVec) -> TcSharedVec { TcSharedVec(x: a.x + b.x, y: a.y + b.y) }
    public func nextKind(kind: TcSharedKind) -> TcSharedKind { TcSharedKind(rawValue: (kind.rawValue + 1) % 3)! }
    public func bumpTag(tag: TcSharedTag) -> TcSharedTag { TcSharedTag(name: tag.name, weight: tag.weight + 1, codes: tag.codes.reversed()) }
    public func bumpTagAsync(tag: TcSharedTag) async throws -> TcSharedTag { bumpTag(tag: tag) }
    public func emitVecs(count: Int64) {
        for i in 0..<count { _vecs.send(TcSharedVec(x: Double(i), y: -Double(i))) }
    }
    public var moduleId: Int64 { 2 }
    public var vecs: AnyPublisher<TcSharedVec, Never> { _vecs.eraseToAnyPublisher() }
}
