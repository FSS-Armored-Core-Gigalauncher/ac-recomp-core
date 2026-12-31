#pragma once

#include <filesystem>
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

// Cross-game single-session mutex shared by AC4, AC:FA, AC5, and AC:VD executables.
// Prevents two recomp executables from running simultaneously and contending for GPU/VRAM.
class GameSessionGuard {
 public:
  static constexpr wchar_t kMutexName[] = L"Local\\ACRecomp.GameSession";

  GameSessionGuard() = default;
  ~GameSessionGuard() { Release(); }

  GameSessionGuard(const GameSessionGuard&) = delete;
  GameSessionGuard& operator=(const GameSessionGuard&) = delete;

  // Returns true if this process owns the exclusive session; false if another AC recomp is running.
  bool Acquire() {
#ifdef _WIN32
    if (mutex_ != nullptr) return true;
    HANDLE h = CreateMutexW(nullptr, FALSE, kMutexName);
    if (h == nullptr) return true;  // Fail open if OS refuses handle creation.
    if (GetLastError() == ERROR_ALREADY_EXISTS) {
      CloseHandle(h);
      return false;
    }
    mutex_ = h;
    return true;
#else
    return true;
#endif
  }

  void Release() {
#ifdef _WIN32
    if (mutex_ != nullptr) {
      CloseHandle(mutex_);
      mutex_ = nullptr;
    }
#endif
  }

  // Locks DLL search order to the game's own install directory, System32, and explicitly
  // registered local runtime subdirectories (streamline/, fidelityfx/, xess/, D3D12/).
  // Removes CWD and PATH from DLL resolution so sibling game installs never cross-contaminate.
  static void LockDllSearchOrder() {
#ifdef _WIN32
    SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_APPLICATION_DIR |
                             LOAD_LIBRARY_SEARCH_USER_DIRS |
                             LOAD_LIBRARY_SEARCH_SYSTEM32);
    wchar_t exe_buf[MAX_PATH * 4] = {};
    const DWORD len = GetModuleFileNameW(nullptr, exe_buf, static_cast<DWORD>(std::size(exe_buf)));
    if (len == 0 || len >= std::size(exe_buf)) {
      return;
    }
    const std::filesystem::path exe_dir = std::filesystem::path(exe_buf).parent_path();
    constexpr const wchar_t* kRuntimeSubdirs[] = {
        L"streamline",
        L"fidelityfx",
        L"xess",
        L"D3D12",
    };
    for (const wchar_t* subdir : kRuntimeSubdirs) {
      const std::filesystem::path full = exe_dir / subdir;
      std::error_code ec;
      if (std::filesystem::is_directory(full, ec)) {
        AddDllDirectory(full.c_str());
      }
    }
#endif
  }

  static void ShowAlreadyRunningDialog(const wchar_t* title) {
#ifdef _WIN32
    MessageBoxW(
        nullptr,
        L"Another Armored Core recompilation is already running.\n\n"
        L"Please close the active game before launching another title to avoid GPU/VRAM contention.",
        title ? title : L"Armored Core Recomp",
        MB_OK | MB_ICONWARNING | MB_TOPMOST);
#else
    (void)title;
#endif
  }

 private:
#ifdef _WIN32
  HANDLE mutex_ = nullptr;
#endif
};

}  // namespace ac_core
