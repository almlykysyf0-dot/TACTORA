#pragma once
#include "shell.h"
#include <array>
#include <algorithm>
namespace mpc {
// Native MPC-HC WM_COMMAND identifiers, as published in its resource.h.
// Only inspect a foreground MediaPlayerClassicW window. No global keystrokes.
inline bool matches(HWND window) {
  wchar_t cls[80]{};
  if (!window || !GetClassNameW(window, cls, 80) || wcscmp(cls, L"MediaPlayerClassicW"))
    return false;
  auto path = shell::image(window);
  auto file = path.substr(path.find_last_of(L'\\') + 1);
  return !_wcsicmp(file.c_str(), L"mpc-hc64.exe") || !_wcsicmp(file.c_str(), L"mpc-hc.exe");
}
inline bool send(HWND w, bool forward, int seconds) {
  if (!matches(w) || !IsWindowEnabled(w) || w != GetForegroundWindow()) return false;
  struct Jump {
    const wchar_t* setting;
    int milliseconds;
    int backward;
  };
  std::array<Jump, 3> jumps{
      {{L"JumpDistS", 1000, 899}, {L"JumpDistM", 5000, 901}, {L"JumpDistL", 20000, 903}}};
  for (auto& j : jumps) {
    DWORD ms = 0, size = sizeof(ms);
    if (RegGetValueW(HKEY_CURRENT_USER, L"Software\\MPC-HC\\MPC-HC\\Settings", j.setting,
                     RRF_RT_REG_DWORD, nullptr, &ms, &size) == ERROR_SUCCESS &&
        ms <= 60000)
      j.milliseconds = int(ms);
  }
  std::sort(jumps.begin(), jumps.end(),
            [](auto a, auto b) { return a.milliseconds > b.milliseconds; });
  // Compose a bounded, exact duration for default and compatible user jump sizes.
  int remaining = std::clamp(seconds, 1, 60) * 1000;
  std::array<int, 7> commands{};
  size_t n = 0;
  for (auto j : jumps) {
    if (!j.milliseconds) continue;
    while (remaining >= j.milliseconds && n < commands.size()) {
      commands[n++] = j.backward + (forward ? 1 : 0);
      remaining -= j.milliseconds;
    }
  }
  if (remaining || !n) return false;
  for (size_t i = 0; i < n; i++) {
    if (w != GetForegroundWindow() || !matches(w)) return false;
    DWORD_PTR result{};
    if (!SendMessageTimeoutW(w, WM_COMMAND, commands[i], 0, SMTO_ABORTIFHUNG | SMTO_BLOCK, 160,
                             &result))
      return false;
  }
  return true;
}
}  // namespace mpc
