// Verify the real overlay with a read-only brightness query. Samples are rendered off-screen.
#include "../windows/runner/native/controls.h"
#include "../windows/runner/native/brightness_overlay.h"
#include <roapi.h>
#include <cstdio>
#include <vector>
bool sample(BrightnessOverlay& o, const char* out) {
  HDC dc = CreateCompatibleDC(nullptr);
  BITMAPINFO info{};
  auto& bi = info.bmiHeader;
  bi.biSize = sizeof(bi);
  bi.biWidth = 240;
  bi.biHeight = 59;
  bi.biPlanes = 1;
  bi.biBitCount = 32;
  void* pixels = nullptr;
  auto bitmap = CreateDIBSection(dc, &info, DIB_RGB_COLORS, &pixels, nullptr, 0);
  if (!bitmap) return false;
  auto prev = SelectObject(dc, bitmap);
  o.value = 100;
  o.draw(dc, 240, 59);
  GdiFlush();
  BITMAPFILEHEADER header{};
  header.bfType = 0x4d42;
  header.bfOffBits = sizeof(header) + sizeof(bi);
  header.bfSize = header.bfOffBits + 240 * 59 * 4;
  FILE* file = nullptr;
  if (fopen_s(&file, out, "wb")) return false;
  fwrite(&header, 1, sizeof(header), file);
  fwrite(&bi, 1, sizeof(bi), file);
  fwrite(pixels, 1, 240 * 59 * 4, file);
  fclose(file);
  SelectObject(dc, prev);
  DeleteObject(bitmap);
  DeleteDC(dc);
  return true;
}
int main(int argc, char** argv) {
  SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  RoInitialize(RO_INIT_MULTITHREADED);
  auto reading = controls::execute("screen", 1);
  controls::shutdown();
  RoUninitialize();
  if (!reading.ok) return 77;
  auto owner =
      CreateWindowW(L"STATIC", L"", WS_POPUP, 0, 0, 200, 100, nullptr, nullptr, nullptr, nullptr);
  auto focus = GetForegroundWindow();
  BrightnessOverlay o;
  if (argc == 2 && !sample(o, argv[1])) return 2;
  o.duration = 500;
  o.show(-1);
  if (o.hwnd) return 3;
  o.show(reading.value);
  auto dpi = GetDpiForWindow(owner);
  RECT r{};
  GetClientRect(o.hwnd, &r);
  auto styles = GetWindowLongPtrW(o.hwnd, GWL_EXSTYLE);
  bool style = (styles & WS_EX_NOACTIVATE) && (styles & WS_EX_TOOLWINDOW);
  bool shown = IsWindowVisible(o.hwnd) != 0;
  auto end = GetTickCount64() + 750;
  while (GetTickCount64() < end) {
    MSG msg{};
    while (PeekMessage(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessage(&msg);
    Sleep(5);
  }
  bool hidden = !IsWindowVisible(o.hwnd), same = focus == GetForegroundWindow();
  printf("dpi=%u dimensions=%ldx%ld no-activate/tool=%d focus=%d shown=%d hidden=%d\n", dpi,
         r.right, r.bottom, style, same, shown, hidden);
  DestroyWindow(owner);
  return !(style && same && shown && hidden && r.right == MulDiv(192, dpi, 96) &&
           r.bottom == MulDiv(47, dpi, 96));
}
