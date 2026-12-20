// Run with a fresh MPC-HC instance playing the supplied test fixture in front.
#include "../windows/runner/native/mpc.h"
#include <cstdio>
struct Clock {
  int seconds = -1;
};
BOOL CALLBACK timerControl(HWND h, LPARAM data) {
  if (GetDlgCtrlID(h) != 12027) return TRUE;
  wchar_t value[64]{};
  DWORD_PTR ignored{};
  if (SendMessageTimeoutW(h, WM_GETTEXT, 64, (LPARAM)value, SMTO_ABORTIFHUNG, 150, &ignored)) {
    int minutes = 0, seconds = 0, totalMin = 0, totalSec = 0;
    if (swscanf_s(value, L"%d:%d / %d:%d", &minutes, &seconds, &totalMin, &totalSec) == 4 &&
        totalMin == 0 && totalSec == 45)
      reinterpret_cast<Clock*>(data)->seconds = minutes * 60 + seconds;
  }
  return FALSE;
}
int main(int argc, char** argv) {
  if (argc != 2) return 77;
  auto w = GetForegroundWindow();
  DWORD pid = 0;
  GetWindowThreadProcessId(w, &pid);
  wchar_t title[256]{};
  GetWindowTextW(w, title, 256);
  if (pid != std::stoul(argv[1]) || !mpc::matches(w) || !wcsstr(title, L"silence")) return 77;
  auto time = [&] {
    Clock t;
    EnumChildWindows(w, timerControl, (LPARAM)&t);
    return t.seconds;
  };
  int before = time();
  if (before < 0 || before > 20) return 77;
  if (!mpc::send(w, true, 5)) return 1;
  Sleep(750);
  int forward = time();
  if (!mpc::send(w, false, 5)) return 1;
  Sleep(750);
  int back = time();
  printf("MPC-HC elapsed %d -> %d -> %d\n", before, forward, back);
  return forward >= before + 4 && back >= 0 && back <= forward - 3 &&
                 !mpc::matches(GetShellWindow())
             ? 0
             : 1;
}
