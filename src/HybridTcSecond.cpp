// HybridTcSecond — NativeImpl.cpp implementation (macOS, Linux, Windows).
#include "../lib/src/generated/cpp/tc_second.native.g.h"

#include <algorithm>
#include <string>

class HybridTcSecondImpl final : public HybridTcSecond {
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

static HybridTcSecondImpl g_impl;

// Auto-register on shared library load — no manual init call needed.
#if defined(__APPLE__)
  #include <TargetConditionals.h>
#endif

#if defined(__EMSCRIPTEN__) || defined(_WIN32) || (defined(__linux__) && !defined(__ANDROID__)) || (defined(__APPLE__) && TARGET_OS_OSX)
#if defined(_WIN32)
namespace {
  struct _AutoRegister {
    _AutoRegister() { tc_second_register_impl(&g_impl); }
  };
  _AutoRegister _auto_register_instance;
}
#else
__attribute__((constructor))
static void tc_second_auto_register() {
    tc_second_register_impl(&g_impl);
}
#endif
#endif // auto-register on C++ platforms
