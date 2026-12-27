cmake_minimum_required(VERSION 3.10)
project(nitro_type_coverage_library VERSION 0.0.1 LANGUAGES C CXX)

# ── Optimization guard ───────────────────────────────────────────────────────
# The Android Gradle Plugin passes the VARIANT name (e.g. "profile") as
# CMAKE_BUILD_TYPE. CMake only defines per-config flags for
# Debug/Release/RelWithDebInfo/MinSizeRel — an unknown config has EMPTY flag
# sets, so every native source silently compiles at -O0. Flutter's release
# variant maps to RELEASE and is unaffected, but profile builds shipped
# unoptimized native code. Give any non-standard config Release-grade flags.
string(TOUPPER "${CMAKE_BUILD_TYPE}" _NITRO_CFG)
if(NOT "${_NITRO_CFG}" MATCHES "^(DEBUG|RELEASE|RELWITHDEBINFO|MINSIZEREL|)$")
  set(CMAKE_C_FLAGS_${_NITRO_CFG} "-O2 -DNDEBUG")
  set(CMAKE_CXX_FLAGS_${_NITRO_CFG} "-O2 -DNDEBUG")
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(NITRO_NATIVE "${CMAKE_CURRENT_SOURCE_DIR}/native")
# NITRO_LINK_SPEC_CHECKSUM ad675f9fbb8e7e46
set(GENERATED_CPP "${CMAKE_CURRENT_SOURCE_DIR}/../lib/src/generated/cpp")

# ── Android: keep the static libc++ private ──────────────────────────────────
# The NDK links libc++ statically into each library below and by default
# re-exports every libc++ symbol from it, which also stops the linker dropping
# the unused ones (about 150 KB per ABI). The included file hides them, but
# only in a project whose libraries share their libc++ with no other library.
# Comment the include out to keep them exported.
include("${CMAKE_CURRENT_SOURCE_DIR}/native/nitro_libcxx.cmake" OPTIONAL)

add_library(nitro_type_coverage SHARED
  "nitro_type_coverage.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../lib/src/generated/cpp/nitro_type_coverage.bridge.g.cpp"
  "dart_api_dl.c"
)

if(NOT ANDROID)
  if(DEFINED NITRO_IMPL_SRC_nitro_type_coverage)
    target_sources(nitro_type_coverage PRIVATE "${NITRO_IMPL_SRC_nitro_type_coverage}")
  else()
    target_sources(nitro_type_coverage PRIVATE "HybridNitroTypeCoverage.cpp")
  endif()
endif()
target_include_directories(nitro_type_coverage PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}"
  "${GENERATED_CPP}"
  "${NITRO_NATIVE}"
)

target_compile_definitions(nitro_type_coverage PUBLIC DART_SHARED_LIB)

if(ANDROID)
  target_link_libraries(nitro_type_coverage PRIVATE android log)
  target_link_options(nitro_type_coverage PRIVATE "-Wl,-z,max-page-size=16384")
endif()

add_library(tc_shared SHARED
  "${CMAKE_CURRENT_SOURCE_DIR}/../lib/src/generated/cpp/tc_shared.bridge.g.cpp"
  "dart_api_dl.c"
)
target_include_directories(tc_shared PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}/../lib/src/generated/cpp"
  "${NITRO_NATIVE}"
)
set_target_properties(tc_shared PROPERTIES OUTPUT_NAME "tc_shared")
target_compile_definitions(tc_shared PUBLIC DART_SHARED_LIB)
if(ANDROID)
  target_link_libraries(tc_shared PRIVATE android log)
  target_link_options(tc_shared PRIVATE "-Wl,-z,max-page-size=16384")
elseif(WIN32)
  target_link_libraries(tc_shared PRIVATE dbghelp)
elseif(UNIX AND NOT APPLE)
  target_link_libraries(tc_shared PRIVATE dl pthread)
endif()

add_library(tc_second SHARED
  "${CMAKE_CURRENT_SOURCE_DIR}/../lib/src/generated/cpp/tc_second.bridge.g.cpp"
  "dart_api_dl.c"
)
if(NOT ANDROID)
  if(DEFINED NITRO_IMPL_SRC_tc_second)
    target_sources(tc_second PRIVATE "${NITRO_IMPL_SRC_tc_second}")
  else()
    target_sources(tc_second PRIVATE "HybridTcSecond.cpp")
  endif()
endif()
target_include_directories(tc_second PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}/../lib/src/generated/cpp"
  "${NITRO_NATIVE}"
)
set_target_properties(tc_second PROPERTIES OUTPUT_NAME "tc_second")
target_compile_definitions(tc_second PUBLIC DART_SHARED_LIB)
if(ANDROID)
  target_link_libraries(tc_second PRIVATE android log)
  target_link_options(tc_second PRIVATE "-Wl,-z,max-page-size=16384")
elseif(WIN32)
  target_link_libraries(tc_second PRIVATE dbghelp)
elseif(UNIX AND NOT APPLE)
  target_link_libraries(tc_second PRIVATE dl pthread)
endif()
