import 'package:nitro/nitro.dart';

part 'tc_shared.g.dart';

// ── §87 shared types ─────────────────────────────────────────────────────────
// Type-only spec (no @NitroModule): declared once, used by BOTH
// NitroTypeCoverage and TcSecond, so every backend must share one definition
// across two modules' bridges.

@HybridEnum()
enum TcSharedKind { alpha, beta, gamma }

@HybridStruct()
class TcSharedVec {
  final double x;
  final double y;
  TcSharedVec({required this.x, required this.y});
}

@HybridRecord()
class TcSharedTag {
  final String name;
  final int weight;
  final List<int> codes;
  TcSharedTag({required this.name, required this.weight, required this.codes});
}
