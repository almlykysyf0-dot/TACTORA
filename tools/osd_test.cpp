// Test an extracted disposable portable copy with hotkeys enabled and no bindings.
// Dispatch directly to our own registered WM_HOTKEY handler. Do not inject keyboard events.
#include "../windows/runner/native/controls.h"
#include <roapi.h>
#include <cstdio>
#include <string>
int main(int argc, char** argv) {
  if (argc != 2) return 77;
  auto hwnd = FindWindowW(L"TACTORA_EDGE_WINDOW", L"TACTORA");
  DWORD pid = 0;
  GetWindowThreadProcessId(hwnd, &pid);
  if (!hwnd || pid != std::stoul(argv[1])) return 77;
  RoInitialize(RO_INIT_MULTITHREADED);
  int fail = 0;
  auto focus = GetForegroundWindow();
  for (std::string name : {"audio", "screen"}) {
    auto before = controls::execute(name, 1);
    if (!before.ok || before.value < 3 || before.value > 97) {
      ++fail;
      continue;
    }
    auto trigger = [&](int id) {
      PostMessageW(hwnd, WM_HOTKEY, id, 0);
      Sleep(550);
    };
    int id = name == "audio" ? 120 : 122;
    trigger(id + 1);
    auto after = controls::execute(name, 1);
    auto overlay = FindWindowW(L"TactoraOverlay", nullptr);
    DWORD overlayPid = 0;
    GetWindowThreadProcessId(overlay, &overlayPid);
    auto styles = GetWindowLongPtr(overlay, GWL_EXSTYLE);
    bool shown = overlay && overlayPid == pid && IsWindowVisible(overlay) &&
                 (styles & WS_EX_NOACTIVATE) && (styles & WS_EX_TOOLWINDOW);
    bool same = focus == GetForegroundWindow();
    if (after.ok && after.value == before.value + 2) trigger(id);
    auto restored = controls::execute(name, 1);
    if (!restored.ok || restored.value != before.value || after.value != before.value + 2 ||
        !same || !shown)
      fail++;
    printf("%s: %d -> %d -> %d; overlay=%d focus unchanged=%d\n", name.c_str(), before.value,
           after.value, restored.value, shown, same);
  }
  Sleep(1300);
  auto overlay = FindWindowW(L"TactoraOverlay", nullptr);
  bool hidden = overlay && !IsWindowVisible(overlay);
  printf("overlay auto-hidden=%d\n", hidden);
  controls::shutdown();
  RoUninitialize();
  PostMessageW(hwnd, WM_APP + 44, 0, 0);
  return fail || !hidden;
}
