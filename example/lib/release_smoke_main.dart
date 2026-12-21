// Release-mode device smoke test for the Nitro type-coverage plugin.
//
// `flutter test` cannot build integration tests in release mode and
// `flutter drive --release` refuses non-web targets, so the shipped app itself
// runs this headless smoke when launched with `flutter run --release` against
// this target. It exercises the stream container / AnyNativeObject / struct
// surface added in §89 through the release bridge and exits non-zero on any
// mismatch.
//
// Run:
//   flutter run --release -d <device> -t lib/release_smoke_main.dart
//
// In release mode print() is often not host-visible, so the result is also
// written to `tc_release_smoke.txt` in `Directory.systemTemp` (the app
// container's tmp dir on iOS) for retrieval via devicectl.
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:nitro_type_coverage/nitro_type_coverage.dart';

Future<List<T>> _collect<T>(
  Stream<T> stream,
  int n,
  void Function() configure,
) async {
  final future = stream.take(n).toList();
  await Future<void>.delayed(const Duration(milliseconds: 80));
  configure();
  return future.timeout(const Duration(seconds: 20));
}

void _expect(bool ok, String message) {
  if (!ok) throw StateError(message);
}

Future<void> _runSmoke(NitroTypeCoverage tc) async {
  // Core sync map round-trip proves the release bridge and Map codecs start up.
  _expect(tc.echoInt(42) == 42, 'echoInt failed');
  final echoedMap = tc.echoIntMap({'a': 1, 'b': -2});
  _expect(echoedMap['a'] == 1 && echoedMap['b'] == -2, 'echoIntMap failed');
  // ignore: avoid_print
  print('TC_RELEASE|core:ok');

  final maps = await _collect(
    tc.intMapStream(),
    3,
    () => tc.configureIntMapStream(5, 3),
  );
  _expect(maps.length == 3, 'intMapStream count');
  _expect(maps[0]['from'] == 5 && maps[0]['double'] == 10, 'intMapStream[0]');
  _expect(maps[2]['from'] == 7 && maps[2]['double'] == 14, 'intMapStream[2]');
  // ignore: avoid_print
  print('TC_RELEASE|intMapStream:ok');

  final nullableMaps = await _collect(
    tc.nullableIntMapStream(),
    4,
    () => tc.configureNullableIntMapStream(10, 4),
  );
  _expect(nullableMaps[0] == null, 'nullableIntMapStream null');
  _expect(nullableMaps[1]?['from'] == 11, 'nullableIntMapStream non-null');
  _expect(nullableMaps[2] == null, 'nullableIntMapStream null 2');
  _expect(nullableMaps[3]?['from'] == 13, 'nullableIntMapStream non-null 2');
  // ignore: avoid_print
  print('TC_RELEASE|nullableIntMapStream:ok');

  final anyMaps = await _collect(
    tc.anyMapStream(),
    3,
    () => tc.configureAnyMapStream(3),
  );
  _expect(
    anyMaps.map((m) => m.getInt('count')).toList().join(',') == '0,1,2',
    'anyMapStream count',
  );
  _expect(
    anyMaps.map((m) => m.getString('label')).toList().join(',') ==
        'item0,item1,item2',
    'anyMapStream label',
  );
  _expect(
    anyMaps.map((m) => m.getBool('ok')).toList().join(',') == 'true,false,true',
    'anyMapStream ok',
  );
  // ignore: avoid_print
  print('TC_RELEASE|anyMapStream:ok');

  final nullableAnyMaps = await _collect(
    tc.nullableAnyMapStream(),
    4,
    () => tc.configureNullableAnyMapStream(4),
  );
  _expect(nullableAnyMaps[0] == null, 'nullableAnyMapStream null');
  _expect(
    nullableAnyMaps[1]?.getInt('count') == 1,
    'nullableAnyMapStream non-null',
  );
  _expect(nullableAnyMaps[2] == null, 'nullableAnyMapStream null 2');
  _expect(
    nullableAnyMaps[3]?.getInt('count') == 3,
    'nullableAnyMapStream non-null 2',
  );
  // ignore: avoid_print
  print('TC_RELEASE|nullableAnyMapStream:ok');

  final objects = await _collect(
    tc.anyNativeObjectStream(),
    3,
    () => tc.configureAnyNativeObjectStream(7, 3),
  );
  _expect(
    objects.map((o) => o.instanceId).toList().join(',') == '7,8,9',
    'anyNativeObjectStream ids',
  );
  // ignore: avoid_print
  print('TC_RELEASE|anyNativeObjectStream:ok');

  final nullableObjects = await _collect(
    tc.nullableAnyNativeObjectStream(),
    4,
    () => tc.configureNullableAnyNativeObjectStream(20, 4),
  );
  _expect(nullableObjects[0] == null, 'nullableAnyNativeObjectStream null');
  _expect(
    nullableObjects[1]?.instanceId == 21,
    'nullableAnyNativeObjectStream id 1',
  );
  _expect(nullableObjects[2] == null, 'nullableAnyNativeObjectStream null 2');
  _expect(
    nullableObjects[3]?.instanceId == 23,
    'nullableAnyNativeObjectStream id 2',
  );
  // ignore: avoid_print
  print('TC_RELEASE|nullableAnyNativeObjectStream:ok');

  final points = await _collect(
    tc.nullablePointStream(),
    4,
    () => tc.configureNullablePointStream(4, 4),
  );
  _expect(points[0] == null, 'nullablePointStream null');
  _expect(
    points[1]?.x == 5.0 && points[1]?.y == 2.5,
    'nullablePointStream point 1',
  );
  _expect(points[2] == null, 'nullablePointStream null 2');
  _expect(points[3]?.x == 7.0, 'nullablePointStream point 2');
  // ignore: avoid_print
  print('TC_RELEASE|nullablePointStream:ok');

  final rich = await _collect(
    tc.richStructStream(),
    3,
    () => tc.configureRichStructStream(3, 3),
  );
  for (var i = 0; i < rich.length; i++) {
    final v = 3 + i;
    _expect(rich[i].label == 'rich-$v', 'richStructStream label $i');
    _expect(
      rich[i].bytes.join(',') == '${v & 0xff},${(v + 1) & 0xff}',
      'richStructStream bytes $i',
    );
    _expect(
      rich[i].origin.x == v.toDouble() && rich[i].origin.y == v * 0.5,
      'richStructStream origin $i',
    );
    _expect(rich[i].status == TcStatus.ok, 'richStructStream status $i');
    _expect(rich[i].ok == v.isEven, 'richStructStream ok $i');
    _expect(rich[i].count == v, 'richStructStream count $i');
  }
  // ignore: avoid_print
  print('TC_RELEASE|richStructStream:ok');

  // Two subscribers on the deep-cloned struct stream must own independent copies.
  final a = tc.richStructStream().take(2).toList();
  final b = tc.richStructStream().take(2).toList();
  await Future<void>.delayed(const Duration(milliseconds: 80));
  tc.configureRichStructStream(1, 2);
  final both = await Future.wait([
    a.timeout(const Duration(seconds: 20)),
    b.timeout(const Duration(seconds: 20)),
  ]);
  for (final list in both) {
    _expect(
      list.map((r) => r.label).toList().join(',') == 'rich-1,rich-2',
      'richStructStream two-subscriber labels',
    );
    _expect(
      list.map((r) => r.count).toList().join(',') == '1,2',
      'richStructStream two-subscriber counts',
    );
  }
  // ignore: avoid_print
  print('TC_RELEASE|richStructStreamTwoSubscribers:ok');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureNitroTypeCoverageReady();
  final tc = NitroTypeCoverage.instance;

  File? marker;
  try {
    marker = File('${Directory.systemTemp.path}/tc_release_smoke.txt');
  } catch (_) {}

  var ok = false;
  try {
    await _runSmoke(tc);
    ok = true;
    // ignore: avoid_print
    print('TC_RELEASE|OK');
    try {
      marker?.writeAsStringSync('OK ${DateTime.now()}');
    } catch (_) {}
  } catch (e, st) {
    // ignore: avoid_print
    print('TC_RELEASE|ERROR|$e\n$st');
    try {
      marker?.writeAsStringSync('ERROR $e\n$st');
    } catch (_) {}
  }
  await Future<void>.delayed(const Duration(seconds: 2));
  exit(ok ? 0 : 1);
}
