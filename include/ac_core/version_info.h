#pragma once

#include <cstdio>
#include <string>
#include <string_view>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <Windows.h>
#endif

namespace ac_core {

struct BuildStamp {
  std::string_view game_id;
  std::string_view display_name;
  std::string_view version;
  std::string_view game_sha;
  std::string_view core_sha;
  std::string_view rexglue_sha;
  int cinder_abi = 1;
  int launcher_api = 1;
  bool dirty = false;
};

inline std::string EscapeJsonString(std::string_view s) {
  std::string out;
  out.reserve(s.size() + 4);
  for (char c : s) {
    switch (c) {
      case '"':  out += "\\\""; break;
      case '\\': out += "\\\\"; break;
      case '\n': out += "\\n";  break;
      case '\r': out += "\\r";  break;
      case '\t': out += "\\t";  break;
      default:   out.push_back(c); break;
    }
  }
  return out;
}

inline std::string FormatVersionJson(const BuildStamp& stamp) {
  std::string json;
  json.reserve(320);
  json += "{\"schema\":1";
  json += ",\"gameId\":\"" + EscapeJsonString(stamp.game_id) + "\"";
  json += ",\"displayName\":\"" + EscapeJsonString(stamp.display_name) + "\"";
  json += ",\"version\":\"" + EscapeJsonString(stamp.version) + "\"";
  json += ",\"launcherApi\":" + std::to_string(stamp.launcher_api);
  json += ",\"build\":{";
  json += "\"gameSha\":\"" + EscapeJsonString(stamp.game_sha) + "\"";
  json += ",\"coreSha\":\"" + EscapeJsonString(stamp.core_sha) + "\"";
  json += ",\"rexglueSha\":\"" + EscapeJsonString(stamp.rexglue_sha) + "\"";
  json += ",\"cinderAbi\":" + std::to_string(stamp.cinder_abi);
  json += ",\"dirty\":";
  json += (stamp.dirty ? "true" : "false");
  json += "}}\n";
  return json;
}

inline void EmitVersionJsonToStdout(const BuildStamp& stamp) {
  const std::string payload = FormatVersionJson(stamp);
#ifdef _WIN32
  HANDLE h_out = GetStdHandle(STD_OUTPUT_HANDLE);
  bool attached_console = false;
  if (h_out == nullptr || h_out == INVALID_HANDLE_VALUE) {
    if (AttachConsole(ATTACH_PARENT_PROCESS)) {
      attached_console = true;
      h_out = GetStdHandle(STD_OUTPUT_HANDLE);
    }
  }
  if (h_out != nullptr && h_out != INVALID_HANDLE_VALUE) {
    DWORD written = 0;
    WriteFile(h_out, payload.data(), static_cast<DWORD>(payload.size()), &written, nullptr);
  }
  if (attached_console) {
    FreeConsole();
  }
#else
  std::fwrite(payload.data(), 1, payload.size(), stdout);
  std::fflush(stdout);
#endif
}

inline BuildStamp MakeBuildStampFromMacros() {
  BuildStamp stamp{};
#ifdef AC_CORE_GAME_ID
  stamp.game_id = AC_CORE_GAME_ID;
#else
  stamp.game_id = "unknown";
#endif
#ifdef AC_CORE_DISPLAY_NAME
  stamp.display_name = AC_CORE_DISPLAY_NAME;
#else
  stamp.display_name = "Armored Core Recomp";
#endif
#ifdef AC_CORE_GAME_VERSION
  stamp.version = AC_CORE_GAME_VERSION;
#else
  stamp.version = "0.0.0";
#endif
#ifdef AC_CORE_GAME_SHA
  stamp.game_sha = AC_CORE_GAME_SHA;
#else
  stamp.game_sha = "unknown";
#endif
#ifdef AC_CORE_CORE_SHA
  stamp.core_sha = AC_CORE_CORE_SHA;
#else
  stamp.core_sha = "unknown";
#endif
#ifdef AC_CORE_REXGLUE_SHA
  stamp.rexglue_sha = AC_CORE_REXGLUE_SHA;
#else
  stamp.rexglue_sha = "unknown";
#endif
#ifdef AC_CORE_CINDER_ABI
  stamp.cinder_abi = AC_CORE_CINDER_ABI;
#endif
#ifdef AC_CORE_BUILD_DIRTY
  stamp.dirty = (AC_CORE_BUILD_DIRTY != 0);
#endif
  return stamp;
}

}  // namespace ac_core
