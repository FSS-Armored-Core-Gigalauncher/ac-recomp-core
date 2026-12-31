# Shared CMake helper for embedding AC Recomp Launcher Contract build stamps into game executables.

function(_ac_core_git_sha repo_dir out_sha_var out_dirty_var)
  set(_sha "unknown")
  set(_dirty 0)
  if (EXISTS "${repo_dir}")
    execute_process(
      COMMAND git -C "${repo_dir}" rev-parse --short=12 HEAD
      OUTPUT_VARIABLE _raw_sha
      RESULT_VARIABLE _sha_rc
      OUTPUT_STRIP_TRAILING_WHITESPACE
      ERROR_QUIET
    )
    if (_sha_rc EQUAL 0 AND NOT "${_raw_sha}" STREQUAL "")
      set(_sha "${_raw_sha}")
    endif ()
    execute_process(
      COMMAND git -C "${repo_dir}" status --porcelain --ignore-submodules=all
      OUTPUT_VARIABLE _raw_status
      RESULT_VARIABLE _st_rc
      OUTPUT_STRIP_TRAILING_WHITESPACE
      ERROR_QUIET
    )
    if (_st_rc EQUAL 0 AND NOT "${_raw_status}" STREQUAL "")
      set(_dirty 1)
    endif ()
  endif ()
  set(${out_sha_var} "${_sha}" PARENT_SCOPE)
  set(${out_dirty_var} "${_dirty}" PARENT_SCOPE)
endfunction()

function(ac_core_configure_build_stamp)
  cmake_parse_arguments(ARG "" "TARGET;GAME_ID;DISPLAY_NAME;VERSION_FILE;REXSDK_DIR;CINDER_ABI" "" ${ARGN})
  if (NOT ARG_TARGET OR NOT ARG_GAME_ID OR NOT ARG_DISPLAY_NAME)
    message(FATAL_ERROR "ac_core_configure_build_stamp requires TARGET, GAME_ID, and DISPLAY_NAME")
  endif ()

  set(_version "0.1.0")
  if (ARG_VERSION_FILE AND EXISTS "${ARG_VERSION_FILE}")
    file(READ "${ARG_VERSION_FILE}" _raw_ver)
    string(STRIP "${_raw_ver}" _raw_ver)
    if (NOT "${_raw_ver}" STREQUAL "")
      set(_version "${_raw_ver}")
    endif ()
  endif ()

  set(_cinder_abi 1)
  if (ARG_CINDER_ABI)
    set(_cinder_abi "${ARG_CINDER_ABI}")
  endif ()

  _ac_core_git_sha("${CMAKE_CURRENT_SOURCE_DIR}" _game_sha _game_dirty)
  _ac_core_git_sha("${AC_CORE_SOURCE_DIR}" _core_sha _core_dirty)

  set(_sdk_dir "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/rexglue-sdk")
  if (ARG_REXSDK_DIR)
    set(_sdk_dir "${ARG_REXSDK_DIR}")
  elseif (DEFINED REXSDK_DIR AND NOT "${REXSDK_DIR}" STREQUAL "")
    set(_sdk_dir "${REXSDK_DIR}")
  endif ()
  _ac_core_git_sha("${_sdk_dir}" _sdk_sha _sdk_dirty)

  set(_any_dirty 0)
  if (_game_dirty OR _core_dirty OR _sdk_dirty)
    set(_any_dirty 1)
  endif ()

  target_compile_definitions(${ARG_TARGET} PRIVATE
    AC_CORE_GAME_ID="${ARG_GAME_ID}"
    AC_CORE_DISPLAY_NAME="${ARG_DISPLAY_NAME}"
    AC_CORE_GAME_VERSION="${_version}"
    AC_CORE_GAME_SHA="${_game_sha}"
    AC_CORE_CORE_SHA="${_core_sha}"
    AC_CORE_REXGLUE_SHA="${_sdk_sha}"
    AC_CORE_CINDER_ABI=${_cinder_abi}
    AC_CORE_BUILD_DIRTY=${_any_dirty}
  )
endfunction()
