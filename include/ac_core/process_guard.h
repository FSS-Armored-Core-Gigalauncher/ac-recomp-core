#pragma once

#include <string>
#include <string_view>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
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

  // Ensures DLLs are loaded strictly from the game's own install directory (prevents Streamline/
  // NGX/FSR/XeSS/Agility DLL cross-contamination between games).
  static void LockDllSearchOrder() {
#ifdef _WIN32
    SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_APPLICATION_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
#endif
  }

 private:
#ifdef _WIN32
  HANDLE mutex_ = nullptr;
#endif
};

}  // namespace ac_core
