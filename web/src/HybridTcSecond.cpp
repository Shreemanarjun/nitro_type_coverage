// HybridTcSecond — web (WASM) implementation. Same logic as src/HybridTcSecond.cpp.
// Ownership: record RETURNS / emit_* items are malloc'd toNativeBuffer() blocks
// that transfer to the bridge; record PARAMS are non-owning views.
#include "tc_second.native.g.h"
#include <algorithm>
#include <string>

class TcSecondImpl final : public HybridTcSecond {
public:
    // §87: the second module, on the shared types from tc_shared.native.dart.
    TcSharedVec addVec(const TcSharedVec& a, const TcSharedVec& b) override { return TcSharedVec{a.x + b.x, a.y + b.y}; }
    TcSharedKind nextKind(TcSharedKind kind) override { return (TcSharedKind)(((int64_t)kind + 1) % 3); }
    NitroCppBuffer bumpTag(NitroCppBuffer tag) override { return bump(TcSharedTag::fromNative(tag)); }
    NitroCppBuffer bumpTagAsync(NitroCppBuffer tag) override { return bump(TcSharedTag::fromNative(tag)); }
    void emitVecs(int64_t count) override {
        for (int64_t i = 0; i < count; i++) emit_vecs(TcSharedVec{(double)i, -(double)i});
    }
    int64_t get_moduleId() const override { return 2; }

private:
    // Same tag, weight + 1, codes reversed.
    static NitroCppBuffer bump(TcSharedTag t) {
        t.weight += 1;
        std::reverse(t.codes.begin(), t.codes.end());
        return t.toNativeBuffer();
    }
};

// Registered when the wasm module instantiates.
namespace {
  struct _AutoRegister {
    _AutoRegister() { tc_second_register_impl(new TcSecondImpl()); }
  };
  static _AutoRegister _auto_register_instance;
}
