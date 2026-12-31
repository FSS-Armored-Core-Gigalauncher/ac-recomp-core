cmake_minimum_required(VERSION 3.25)
project(ac_recomp_core VERSION 0.1.0 LANGUAGES CXX)

include(FetchContent)

# Pinned rexglue-sdk fss/0.15 commit SHA (updated exclusively via scripts/pin-core.ps1)
set(AC_CORE_REXGLUE_GIT_REPO "https://github.com/FSS-Armored-Core-Gigalauncher/rexglue-sdk.git"
    CACHE STRING "Git URL for unified FSS rexglue-sdk fork")
set(AC_CORE_REXGLUE_GIT_TAG "2e3ecd3454da4dcd7cd97c2ae75118f60627c967"
    CACHE STRING "Pinned full SHA of rexglue-sdk fss/0.15")

if (DEFINED FETCHCONTENT_SOURCE_DIR_REXGLUE_SDK AND NOT "${FETCHCONTENT_SOURCE_DIR_REXGLUE_SDK}" STREQUAL "")
  message(STATUS "[ac-recomp-core] REXGLUE OVERRIDE ACTIVE: ${FETCHCONTENT_SOURCE_DIR_REXGLUE_SDK} (pinned=${AC_CORE_REXGLUE_GIT_TAG})")
endif ()

# Expose header-only + lightweight shared core utilities (process isolation, build stamps, contract)
set(AC_CORE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}" CACHE INTERNAL "Path to ac-recomp-core root")
include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/ac_core_build_stamp.cmake")

add_library(ac_core INTERFACE)
add_library(ac::core ALIAS ac_core)
target_include_directories(ac_core INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_compile_features(ac_core INTERFACE cxx_std_23)
