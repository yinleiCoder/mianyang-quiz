# Project-level configuration.
cmake_minimum_required(VERSION 3.14)

# CMP0091 must be NEW *before* the first project()/enable_language() call for
# CMAKE_MSVC_RUNTIME_LIBRARY (set below) to take effect. The policy version
# opt-in further down runs too late for this one, so set it explicitly here.
# Without it, CMake takes the legacy path and reads the runtime selection from
# CMAKE_CXX_FLAGS_DEBUG/RELEASE, which modern CMake leaves empty: C++ targets
# then get no /M flag at all and cl falls back to /MT (the *release* static
# CRT) even in Debug builds.
if(POLICY CMP0091)
  cmake_policy(SET CMP0091 NEW)
endif()

project(mianyang_quiz LANGUAGES CXX)

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "mianyang_quiz")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# === MSVC runtime library (CRT) ===
# Pin the CRT for every target in this build: the runner, the Flutter C++
# wrapper, and all plugins (they are added in subdirectories below and inherit
# this variable).
#
# Do NOT rely on the toolchain default. With CMake 4.x (bundled with VS 2026)
# the default is left unspecified, so cl falls back to /MT (the *release*
# static CRT) while APPLY_STANDARD_SETTINGS below still defines _DEBUG for
# Debug builds. The MSVC standard library then auto-links libcpmtd (the debug
# STL) against the release CRT, and every plugin DLL fails to link with:
#   unresolved external symbol _malloc_dbg / _calloc_dbg / _CrtDbgReport ...
# Older CMake/VS toolchains injected /MDd by default, which is why the same
# tree builds on some machines and not others.
#
# Static CRT (`MultiThreaded`, Debug=`/MTd`) keeps Release self-contained (no
# VC++ redistributable needed on user machines), which is what this app has
# always shipped. The Debug variant must be the Debug one so the STL and CRT
# match.
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Treat sources and narrow string literals as UTF-8 on every target
# (directory option, inherited by the Flutter wrapper, runner and all plugins).
# The MSVC default is the system ANSI code page (936/GBK on Chinese Windows),
# which makes UTF-8 plugin sources (e.g. printing) fail with C4819, promoted to
# an error by the plugins' own /WX. This used to require CL=/utf-8 in the
# surrounding shell; setting it here makes every machine build the same way.
if(MSVC)
  add_compile_options(/utf-8)
endif()

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd"4100")
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")


# flutter_inappwebview_windows compiles with cxx_std_17, and cppwinrt's
# winrt/base.h falls back to <experimental/coroutine> under C++17. MSVC 14.51
# (VS 17.14+) promotes that header's deprecation notice from a warning to a hard
# C2338 error, so opt back in here. This must come before the plugins are added
# below, as a directory property only applies to targets created after it.
add_compile_definitions(_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS)


# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
# 2026-12-02：CMake 4.3 / VS 2026 下 `CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT`
# 不再为真（缓存里已经写过默认前缀），前缀会停在 `C:/Program Files/mianyang_quiz`，
# INSTALL 阶段因没有管理员权限直接失败（flutter build/run 报 MSB3073）。
# 无条件设成 runner 目录：genex 由生成的 cmake_install.cmake 在安装时展开，
# 与模板原本的意图一致，且多配置（Debug/Profile/Release）各自落到 runner/<Config>。
set(CMAKE_INSTALL_PREFIX "$<TARGET_FILE_DIR:${BINARY_NAME}>" CACHE PATH "..." FORCE)

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# Copy the native assets provided by the build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)
