#include <flutter/dart_project.h>
#include <windows.h>
#include <algorithm>
#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(HINSTANCE, HINSTANCE, wchar_t*, int) {
  SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_APPLICATION_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
  auto args = GetCommandLineArguments();
  bool background = std::find(args.begin(), args.end(), "--background") != args.end();
  auto mutex = CreateMutexW(nullptr, FALSE, L"Local\\TACTORA.Edge.Control.v1");
  if (!mutex) return 1;
  if (GetLastError() == ERROR_ALREADY_EXISTS) {
    auto other = FindWindowW(L"TACTORA_EDGE_WINDOW", nullptr);
    if (other && !background) PostMessage(other, WM_APP + 43, 0, 0);
    CloseHandle(mutex);
    return 0;
  }
  CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  int result = 0;
  {
    flutter::DartProject project(L"data");
    project.set_dart_entrypoint_arguments(std::move(args));
    FlutterWindow window(project);
    window.background = background;
    RECT work{};
    SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0);
    int dpi = GetDpiForSystem();
    int width = MulDiv(work.right - work.left, 96, dpi),
        height = MulDiv(work.bottom - work.top, 96, dpi);
    int w = std::min(1180, width - 30), h = std::min(792, height - 28);
    if (!window.Create(L"TACTORA", Win32Window::Point((width - w) / 2, (height - h) / 2),
                       Win32Window::Size(w, h)))
      result = 1;
    else {
      window.SetQuitOnClose(true);
      MSG msg{};
      while (GetMessageW(&msg, nullptr, 0, 0) > 0) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
      }
    }
  }
  CoUninitialize();
  CloseHandle(mutex);
  return result;
}
