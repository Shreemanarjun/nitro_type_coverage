// Type-coverage browser tests: the whole wire surface through the WASM bridge.
//
// This is the same C++ implementation the Windows and Linux targets compile —
// src/HybridNitroTypeCoverage.cpp, built by em++ — so a failure here is the
// web bridge, not the implementation.
//
// Build the module first, then run under BOTH compilers. They differ at the
// js_interop boundary (dart2js `.toDart` is a cast, dart2wasm's is a copy, and
// out-of-range typed-data indices wrap to 0 under i32 instead of trapping), so
// a green dart2js run does not imply dart2wasm:
//   web/build_web.sh
//   dart test -p chrome
//   dart test -p chrome -c dart2wasm
@TestOn('browser')
library;

import 'dart:async';

import 'package:test/test.dart';

import 'package:nitro/nitro.dart';
import 'package:nitro_type_coverage/nitro_type_coverage.dart';

void main() {
  late NitroTypeCoverage api;

  setUpAll(() async {
    final channel = spawnHybridUri('asset_server.dart');
    // dart2wasm hands JS numbers over as double — never cast with `as int`.
    final port = ((await channel.stream.first)! as num).toInt();
    await ensureNitroTypeCoverageReady(
      jsUrl: 'http://localhost:$port/nitro_type_coverage.js',
    );
    api = NitroTypeCoverage.instance;
  });

  group('§75 impl identity', () {
    test('the wasm was built from web/src, not the shared src/ copy', () {
      expect(api.implVariant(), 'cpp-web');
    });
  });

  group('primitives', () {
    test('int round-trips, including past the 32-bit boundary', () {
      expect(api.echoInt(0), 0);
      expect(api.echoInt(-7), -7);
      // Above 2^32: a value that an i32 truncation would mangle.
      expect(api.echoInt(1 << 40), 1 << 40);
    });

    test('double, bool, String', () {
      expect(api.echoDouble(3.5), 3.5);
      expect(api.echoDouble(-0.125), -0.125);
      expect(api.echoBool(true), isTrue);
      expect(api.echoBool(false), isFalse);
      expect(api.echoString('hello'), 'hello');
      expect(api.echoString(''), '');
      // Multi-byte: the string crosses as UTF-8 bytes, not UTF-16 units.
      expect(api.echoString('ünïcødé ✓ 日本語'), 'ünïcødé ✓ 日本語');
    });

    test('multi-param signatures keep argument order', () {
      expect(api.addInts(1, 2, 3), 6);
      expect(api.mulDoubles(1.5, 4), 6.0);
      expect(api.joinStrings('a', 'b', '-'), 'a-b');
    });
  });

  group('nullables', () {
    test('nullable primitives carry null distinctly from zero', () {
      expect(api.echoNullableInt(null), isNull);
      expect(api.echoNullableInt(0), 0);
      expect(api.echoNullableDouble(null), isNull);
      expect(api.echoNullableDouble(0), 0.0);
      expect(api.echoNullableBool(null), isNull);
      expect(api.echoNullableBool(false), isFalse);
      expect(api.echoNullableString(null), isNull);
      expect(api.echoNullableString(''), '');
    });

    test('NitroNullable* wrappers survive the packed layout', () {
      // hasValue travels beside the value, so 0-with-a-value stays distinct
      // from absent — the whole point of the wrapper over a sentinel.
      final present = api.echoNullableIntSafe(
        NitroNullableInt.fromNullable(42),
      );
      expect(present.hasValue, isTrue);
      expect(present.nullable, 42);

      final zero = api.echoNullableIntSafe(NitroNullableInt.fromNullable(0));
      expect(zero.hasValue, isTrue);
      expect(zero.nullable, 0);

      final absent = api.echoNullableIntSafe(
        NitroNullableInt.fromNullable(null),
      );
      expect(absent.hasValue, isFalse);
      expect(absent.nullable, isNull);
    });
  });

  group('DateTime', () {
    test('crosses as ms-epoch int64 without drift', () {
      final now = DateTime.fromMillisecondsSinceEpoch(1755731234567);
      expect(
        api.echoDateTime(now).millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
      );
      expect(api.echoNullableDateTime(null), isNull);
    });
  });

  group('enum / struct / record', () {
    test('enum values round-trip by native value', () {
      expect(api.echoStatus(TcStatus.ok), TcStatus.ok);
      expect(api.echoStatus(TcStatus.pending), TcStatus.pending);
      expect(api.echoNullableStatus(null), isNull);
      expect(api.echoNullableStatus(TcStatus.error), TcStatus.error);
    });

    test('@HybridStruct packed layout', () {
      final p = api.echoPoint(TcPoint(x: 1.5, y: -2.5, z: 0.25));
      expect(p.x, 1.5);
      expect(p.y, -2.5);
      expect(p.z, 0.25);
    });

    test('@HybridRecord framed codec, mixed field kinds', () {
      final c = api.echoConfig(
        TcConfig(name: 'cfg', count: 7, enabled: true, threshold: 2.5),
      );
      expect(c.name, 'cfg');
      expect(c.count, 7);
      expect(c.enabled, isTrue);
      expect(c.threshold, 2.5);

      // Enum field inside a record — field ordering is what breaks first when
      // a codec drifts, so assert every field.
      final pk = api.echoPacket(
        TcPacket(name: 'p', sequence: 3, status: TcStatus.pending, valid: true),
      );
      expect(pk.name, 'p');
      expect(pk.sequence, 3);
      expect(pk.status, TcStatus.pending);
      expect(pk.valid, isTrue);
    });

    test('record with TypedData fields', () {
      final r = api.echoDataRecord(
        TcDataRecord(
          bytes: Uint8List.fromList([1, 2, 3]),
          values: Int32List.fromList([-1, 0, 7]),
          scores: Float64List.fromList([0.5, 2.25]),
          label: 'mixed',
        ),
      );
      expect(r.bytes, [1, 2, 3]);
      expect(r.values, [-1, 0, 7]);
      expect(r.scores, [0.5, 2.25]);
      expect(r.label, 'mixed');
    });
  });

  group('typed data (@zeroCopy)', () {
    test('element types keep their width and sign', () {
      expect(api.echoBytes(Uint8List.fromList([0, 127, 255])), [0, 127, 255]);
      expect(api.echoInt8s(Int8List.fromList([-128, 0, 127])), [-128, 0, 127]);
      expect(api.echoInt16s(Int16List.fromList([-32768, 0, 32767])), [
        -32768,
        0,
        32767,
      ]);
      expect(api.echoInt32s(Int32List.fromList([-2147483648, 0, 2147483647])), [
        -2147483648,
        0,
        2147483647,
      ]);
      expect(api.echoFloats(Float32List.fromList([0.5, -2.25])), [0.5, -2.25]);
      expect(api.echoFloat64s(Float64List.fromList([0.5, -2.25, 1e300])), [
        0.5,
        -2.25,
        1e300,
      ]);
    });

    test('the length argument is elements, not bytes', () {
      // The C side takes `(const T* v, size_t v_length)` and multiplies by
      // sizeof(T). Passing lengthInBytes here returned sizeof(T)x too many
      // elements — with trailing heap garbage — for every type wider than a
      // byte, while Uint8List/Int8List looked fine because there the two
      // lengths coincide. Assert the exact length, not just the prefix.
      expect(api.echoInt32s(Int32List.fromList([1, 2, 3])), hasLength(3));
      expect(api.echoInt16s(Int16List.fromList([1, 2, 3])), hasLength(3));
      expect(api.echoFloat64s(Float64List.fromList([1, 2, 3])), hasLength(3));
    });

    test('empty buffers survive the length-prefix path', () {
      expect(api.echoBytes(Uint8List(0)), isEmpty);
      expect(api.echoInt32s(Int32List(0)), isEmpty);
    });
  });

  group('tuple / variant', () {
    test('@NitroTuple positional record', () {
      final pair = api.echoPair((7, 'seven'));
      expect(pair.$1, 7);
      expect(pair.$2, 'seven');
    });

    test('nullable tuple keeps null distinct', () {
      expect(api.echoNullablePair(null), isNull);
      final pair = api.echoNullablePair((1, 'one'));
      expect(pair!.$1, 1);
      expect(pair.$2, 'one');
    });

    test('@NitroVariant dispatches on the case tag', () {
      final tap = api.echoEvent(TcEventTap(x: 3, y: 4));
      expect(tap, isA<TcEventTap>());
      expect((tap as TcEventTap).x, 3);
      expect(tap.y, 4);

      final scroll = api.echoEvent(TcEventScroll(delta: -1.5));
      expect(scroll, isA<TcEventScroll>());
      expect((scroll as TcEventScroll).delta, -1.5);
    });
  });

  group('maps', () {
    test('primitive-valued maps', () {
      expect(api.echoIntMap({'a': 1, 'b': 2}), {'a': 1, 'b': 2});
      expect(api.echoStringMap({'k': 'v'}), {'k': 'v'});
      expect(api.echoIntMap(const {}), isEmpty);
    });

    test('nullable values keep the key, tag 0', () {
      final ints = api.echoNullableIntMap({'a': 1, 'none': null});
      expect(ints.length, 2);
      expect(ints['a'], 1);
      expect(ints.containsKey('none'), isTrue);
      expect(ints['none'], isNull);

      // false and '' must not be confused with null.
      expect(api.echoNullableBoolMap({'f': false, 'none': null}), {
        'f': false,
        'none': null,
      });
      expect(api.echoNullableStringMap({'empty': '', 'none': null}), {
        'empty': '',
        'none': null,
      });
      expect(api.echoNullableDoubleMap({'d': -0.5, 'none': null}), {
        'd': -0.5,
        'none': null,
      });
      expect(api.echoNullableIntMap(const {}), isEmpty);
    });

    test('record-valued map (tagged blob values)', () {
      final out = api.echoConfigMap({
        'one': TcConfig(name: 'one', count: 1, enabled: true, threshold: 0.5),
      });
      expect(out.keys, ['one']);
      expect(out['one']!.name, 'one');
      expect(out['one']!.threshold, 0.5);
    });
  });

  group('lists (@nitroAsync)', () {
    test('primitive lists', () async {
      expect(await api.echoIntList([1, 2, 3]), [1, 2, 3]);
      expect(await api.echoIntList(const []), isEmpty);
      expect(await api.echoStringList(['a', '']), ['a', '']);
    });

    test('List<@HybridRecord> — the indexed offset-table path', () async {
      // Variable-length names on purpose: a fixed-size record can mask an
      // offset-table bug whose stride happens to stay uniform.
      final out = await api.echoConfigList([
        TcConfig(name: '', count: 0, enabled: false, threshold: 0),
        TcConfig(name: 'a', count: 1, enabled: true, threshold: 1.5),
        TcConfig(
          name: 'a much longer name',
          count: 2,
          enabled: false,
          threshold: -2.5,
        ),
      ]);
      expect(out, hasLength(3));
      expect(out[0].name, '');
      expect(out[1].name, 'a');
      expect(out[1].threshold, 1.5);
      expect(out[2].name, 'a much longer name');
      expect(out[2].count, 2);
    });
  });

  group('async (@nitroAsync)', () {
    test('scalars and records', () async {
      expect(await api.asyncInt(5), 5);
      expect(await api.asyncString('s'), 's');
      expect(await api.asyncNullableInt(null), isNull);
      final c = await api.asyncConfig(
        TcConfig(name: 'x', count: 1, enabled: false, threshold: 0.25),
      );
      expect(c.name, 'x');
      expect(c.threshold, 0.25);
    });
  });

  group('§74 named-optional nullable record param (@nitroNativeAsync)', () {
    test(
      'omitting the named param sends null and still returns a record',
      () async {
        final r = await api.nativeAsyncPrintText('hello');
        expect(r.name, 'hello');
        expect(
          r.count,
          5,
          reason: 'absent settings → native took the text-length branch',
        );
        expect(r.enabled, isFalse);
      },
    );

    test('passing the named param round-trips it', () async {
      final r = await api.nativeAsyncPrintText(
        'doc',
        settings: TcConfig(
          name: 'ignored',
          count: 42,
          enabled: true,
          threshold: 1.5,
        ),
      );
      expect(r.name, 'doc');
      expect(
        r.count,
        42,
        reason: 'settings were decoded, not treated as absent',
      );
      expect(r.enabled, isTrue);
      expect(r.threshold, 1.5);
    });

    test('explicit null is the same as omitting', () async {
      final r = await api.nativeAsyncPrintText('x', settings: null);
      expect(r.count, 1);
    });
  });

  group('native async (@nitroNativeAsync)', () {
    // On web these complete inline and are delivered on a microtask — the
    // std::thread the native build uses aborts in a single-threaded wasm.
    test('completes through the post callback', () async {
      expect(await api.nativeAsyncInt(11), 11);
      expect(await api.nativeAsyncDouble(1.5), 1.5);
      expect(await api.nativeAsyncBool(true), isTrue);
      expect(await api.nativeAsyncString('posted'), 'posted');
    });

    test('concurrent calls each resolve to their own value', () async {
      final results = await Future.wait([
        api.nativeAsyncInt(1),
        api.nativeAsyncInt(2),
        api.nativeAsyncInt(3),
      ]);
      expect(results, [1, 2, 3]);
    });
  });

  group('streams', () {
    test('int stream emits in order', () async {
      final got = <int>[];
      final sub = api.intStream().listen(got.add);
      api.configureStream(10, 5);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await sub.cancel();
      expect(got, [10, 11, 12, 13, 14]);
    });

    test('record stream carries framed payloads', () async {
      final got = <TcConfig>[];
      final sub = api.configStream().listen(got.add);
      api.configureConfigStream(
        TcConfig(name: 'seed', count: 1, enabled: true, threshold: 0.5),
        3,
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await sub.cancel();
      expect(got, hasLength(3));
    });
  });

  group('@NitroResult', () {
    test('ok branch carries the value', () {
      final r = api.safeDiv(9, 3);
      expect(r, isA<NitroOk<double>>());
      expect((r as NitroOk<double>).value, 3.0);

      final label = api.validateLabel('  spaced  ');
      expect((label as NitroOk<String>).value, 'spaced');

      final cfg = api.getConfigOrFail(false);
      expect((cfg as NitroOk<TcConfig>).value.name, 'desktop-fix');
    });

    test('err branch carries the native message instead of throwing', () {
      final r = api.safeDiv(1, 0);
      expect(r, isA<NitroErr>());
      expect((r as NitroErr).message, contains('division by zero'));

      expect(
        (api.validateLabel('   ') as NitroErr).message,
        contains('empty label'),
      );
      expect(
        (api.getConfigOrFail(true) as NitroErr).message,
        contains('shouldFail'),
      );
    });
  });

  group('callbacks', () {
    // The C++ impl invokes these synchronously inside the call, so a value
    // must be in hand the moment the call returns. A timeout rather than a
    // bare `await` — a callback that never fires would otherwise hang the
    // suite instead of failing it.
    test('void callbacks fire synchronously', () async {
      final bools = <bool>[];
      api.onBoolEvent(bools.add);
      expect(bools, isNotEmpty, reason: 'boolCb(true) is called inline by C++');

      final doubles = <double>[];
      api.onDoubleEvent(doubles.add);
      expect(doubles, isNotEmpty);
      expect(doubles.first, closeTo(2.71828, 1e-9));
    });

    test('a Completer-style callback resolves', () async {
      final c = Completer<bool>();
      api.onBoolEvent(c.complete);
      await expectLater(
        c.future.timeout(const Duration(seconds: 5)),
        completion(isA<bool>()),
      );
    });
  });

  // Web analogues of the §M RSS soak. A browser exposes no per-tab RSS, but
  // the two resources the WASM bridge can actually exhaust — function-table
  // slots and the module refcount — are observable by their symptoms.
  group('soak (web resource leaks)', () {
    test(
      're-registering a callback many times neither throws nor stops firing',
      () {
        // Each registration adds a table entry and releases the previous one on
        // a microtask. When removeFunction was missing from
        // EXPORTED_RUNTIME_METHODS that release threw NoSuchMethodError out of
        // the microtask, landing in whatever test ran next; one registration
        // never showed it.
        for (var i = 0; i < 500; i++) {
          final seen = <bool>[];
          api.onBoolEvent(seen.add);
          expect(seen, isNotEmpty, reason: 'registration $i must still fire');
        }
      },
    );

    test('create/dispose cycles do not evict the module', () {
      // dispose() releases a lib reference, so the constructor must take one.
      // Without the matching retain the FIRST dispose dropped the refcount to
      // zero and every later call died with "WASM module not loaded yet".
      for (var i = 0; i < 50; i++) {
        final inst = NitroTypeCoverage.getInstance('soak-$i');
        expect(inst.echoInt(i), i);
        inst.dispose();
      }
      // The shared default instance must be untouched by all that churn.
      expect(api.echoInt(7), 7);
    });
  });

  group('@HybridStruct nullable scalar fields (wasm32 presence byte)', () {
    test('present, absent and zero-valued fields are all distinguished', () {
      final all = api.echoOptScalars(
        TcOptScalars(count: 42, ratio: 1.5, flag: true, keep: 7),
      );
      expect([all.count, all.ratio, all.flag, all.keep], [42, 1.5, true, 7]);

      final none = api.echoOptScalars(TcOptScalars(keep: 9));
      expect([none.count, none.ratio, none.flag], [null, null, null]);
      expect(
        none.keep,
        9,
        reason: 'the non-nullable neighbour must be unaffected',
      );

      // A zero payload must not read back as absent.
      final zeros = api.echoOptScalars(
        TcOptScalars(count: 0, ratio: 0.0, flag: false, keep: 1),
      );
      expect([zeros.count, zeros.ratio, zeros.flag], [0, 0.0, false]);
    });

    test('a mix keeps each field independent', () {
      final r = api.echoOptScalars(
        TcOptScalars(count: -1, flag: false, keep: 3),
      );
      expect([r.count, r.ratio, r.flag, r.keep], [-1, null, false, 3]);
    });
  });

  group('@HybridStruct wasm32 layout', () {
    // Every field slot in one struct. The C typedef is
    // const char*(0) uint8_t*(4) int64 len(8) TcPoint*(16) int32(20) int8(24)
    // int64(32), size 40 — a naively-packed reader misreads everything after
    // the first pointer.
    TcRichStruct sample() => TcRichStruct(
      label: 'rich ünï',
      bytes: Uint8List.fromList([0, 1, 254, 255]),
      origin: TcPoint(x: 1.5, y: -2.5, z: 0.25),
      status: TcStatus.pending,
      ok: true,
      count: 1 << 40,
    );

    test('every field slot round-trips', () {
      final r = api.echoRichStruct(sample());
      expect(r.label, 'rich ünï');
      expect(r.bytes, [0, 1, 254, 255]);
      expect(r.origin.x, 1.5);
      expect(r.origin.y, -2.5);
      expect(r.origin.z, 0.25);
      expect(r.status, TcStatus.pending);
      expect(r.ok, isTrue);
      expect(
        r.count,
        1 << 40,
        reason: 'int64 after the 1-byte bool — needs padding to 32',
      );
    });

    test('empty string and empty buffer keep their slots', () {
      final r = api.echoRichStruct(
        TcRichStruct(
          label: '',
          bytes: Uint8List(0),
          origin: TcPoint(x: 0, y: 0, z: 0),
          status: TcStatus.ok,
          ok: false,
          count: 0,
        ),
      );
      expect(r.label, '');
      expect(r.bytes, isEmpty);
      expect(r.status, TcStatus.ok);
      expect(r.ok, isFalse);
      expect(r.count, 0);
    });

    test('enum field is int32 — the next field is not swallowed', () {
      for (final st in TcStatus.values) {
        final r = api.echoRichStruct(
          TcRichStruct(
            label: 'x',
            bytes: Uint8List.fromList([7]),
            origin: TcPoint(x: 0, y: 0, z: 0),
            status: st,
            ok: true,
            count: 12345,
          ),
        );
        expect(r.status, st);
        expect(
          r.count,
          12345,
          reason: 'reading the enum as int64 would eat ok+count',
        );
      }
    });

    test('100 round-trips do not corrupt or leak slots', () {
      for (var i = 0; i < 100; i++) {
        final r = api.echoRichStruct(sample());
        expect(r.count, 1 << 40, reason: 'iteration $i');
      }
    });
  });

  group('non-flat struct fields (wasm32 heap slots)', () {
    test('nested struct, record, variant, map and NitroAnyMap round-trip', () {
      final input = TcPayloadBag(
        point: TcPoint(x: 1.25, y: -2.5, z: 3.75),
        config: TcConfig(name: 'bag', count: 17, enabled: true, threshold: 0.5),
        event: const TcEventTap(x: 7, y: -9),
        counts: {'alpha': 1, 'beta': -2, 'gamma': 300},
        extras: NitroAnyMap.fromDynamic({
          'name': 'nested',
          'count': 42,
          'ratio': 1.5,
          'enabled': true,
          'missing': null,
          'tags': ['a', 'b'],
          'inner': {'k': 9},
        }),
      );
      final out = api.echoPayloadBag(input);
      expect([out.point.x, out.point.y, out.point.z], [1.25, -2.5, 3.75]);
      expect(
        [
          out.config.name,
          out.config.count,
          out.config.enabled,
          out.config.threshold,
        ],
        ['bag', 17, true, 0.5],
      );
      expect(out.event, isA<TcEventTap>());
      final tap = out.event as TcEventTap;
      expect([tap.x, tap.y], [7, -9]);
      expect(out.counts, {'alpha': 1, 'beta': -2, 'gamma': 300});
      final extras = out.extras.toDynamic();
      expect(extras['name'], 'nested');
      expect(extras['count'], 42);
      expect(extras['enabled'], true);
      expect(extras['missing'], isNull);
      expect(extras['tags'], ['a', 'b']);
      expect(extras['inner'], {'k': 9});
    });
  });

  group('§89 Stream containers, AnyNativeObject and structs', () {
    Future<List<T>> collect<T>(
      Stream<T> stream,
      int n,
      void Function() configure,
    ) async {
      final future = stream.take(n).toList();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      configure();
      return future.timeout(const Duration(seconds: 20));
    }

    test('intMapStream: Map<String, int> items decode in order', () async {
      final items = await collect(
        api.intMapStream(),
        3,
        () => api.configureIntMapStream(5, 3),
      );
      expect(items, [
        {'from': 5, 'double': 10},
        {'from': 6, 'double': 12},
        {'from': 7, 'double': 14},
      ]);
    });

    test('nullableIntMapStream: null and non-null maps alternate', () async {
      final items = await collect(
        api.nullableIntMapStream(),
        4,
        () => api.configureNullableIntMapStream(10, 4),
      );
      expect(items, [
        null,
        {'from': 11},
        null,
        {'from': 13},
      ]);
    });

    test('anyMapStream: NitroAnyMap typed values survive', () async {
      final items = await collect(
        api.anyMapStream(),
        3,
        () => api.configureAnyMapStream(3),
      );
      expect(items.map((m) => m.getInt('count')).toList(), [0, 1, 2]);
      expect(items.map((m) => m.getString('label')).toList(), [
        'item0',
        'item1',
        'item2',
      ]);
      expect(items.map((m) => m.getBool('ok')).toList(), [true, false, true]);
    });

    test(
      'nullableAnyMapStream: null and non-null NitroAnyMap alternate',
      () async {
        final items = await collect(
          api.nullableAnyMapStream(),
          4,
          () => api.configureNullableAnyMapStream(4),
        );
        expect(items[0], isNull);
        expect(items[1]?.getInt('count'), 1);
        expect(items[2], isNull);
        expect(items[3]?.getInt('count'), 3);
      },
    );

    test('anyNativeObjectStream and nullable variant decode ids', () async {
      final items = await collect(
        api.anyNativeObjectStream(),
        3,
        () => api.configureAnyNativeObjectStream(7, 3),
      );
      expect(items.map((o) => o.instanceId).toList(), [7, 8, 9]);
      final nullable = await collect(
        api.nullableAnyNativeObjectStream(),
        4,
        () => api.configureNullableAnyNativeObjectStream(20, 4),
      );
      expect(nullable.map((o) => o?.instanceId).toList(), [null, 21, null, 23]);
    });

    test('nullablePointStream and richStructStream preserve fields', () async {
      final points = await collect(
        api.nullablePointStream(),
        4,
        () => api.configureNullablePointStream(4, 4),
      );
      expect(points[0], isNull);
      expect(points[1]?.x, 5.0);
      expect(points[1]?.y, 2.5);
      expect(points[2], isNull);
      expect(points[3]?.x, 7.0);

      final rich = await collect(
        api.richStructStream(),
        3,
        () => api.configureRichStructStream(3, 3),
      );
      for (var i = 0; i < rich.length; i++) {
        final v = 3 + i;
        expect(rich[i].label, 'rich-$v');
        expect(rich[i].bytes, [v & 0xff, (v + 1) & 0xff]);
        expect(rich[i].origin.x, v.toDouble());
        expect(rich[i].origin.y, v * 0.5);
        expect(rich[i].status, TcStatus.ok);
        expect(rich[i].ok, v.isEven);
        expect(rich[i].count, v);
      }
    });

    test(
      'richStructStream: two subscribers each receive owned copies',
      () async {
        final a = api.richStructStream().take(2).toList();
        final b = api.richStructStream().take(2).toList();
        await Future<void>.delayed(const Duration(milliseconds: 80));
        api.configureRichStructStream(1, 2);
        final results = await Future.wait([
          a.timeout(const Duration(seconds: 20)),
          b.timeout(const Duration(seconds: 20)),
        ]);
        for (final list in results) {
          expect(list.map((r) => r.label).toList(), ['rich-1', 'rich-2']);
          expect(list.map((r) => r.count).toList(), [1, 2]);
        }
      },
    );
  });

  group('errors', () {
    test('a C++ exception surfaces as a HybridException', () {
      expect(
        () => api.throwNative('boom from wasm'),
        throwsA(predicate((e) => '$e'.contains('boom from wasm'))),
      );
    });
  });

  group('@NitroEntryPoint on web', () {
    test(
      'no background host, and the typed runners throw UnsupportedError',
      () {
        expect(hasNitroTypeCoverageBackgroundHost(), isFalse);
        expect(() => runBgEchoInBackground('x'), throwsUnsupportedError);
        expect(() => runBgVoidInBackground(1), throwsUnsupportedError);
        expect(() => runBgTicksInBackground(1), throwsUnsupportedError);
      },
    );
  });
}
