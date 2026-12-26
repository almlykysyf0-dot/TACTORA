#pragma once
#include <windows.h>
#include <string>
#include <algorithm>
struct BrightnessOverlay {
  HWND hwnd = nullptr;
  int duration = 1150, opacity = 95, value = 0;
  bool motion = true, ar = true, dark = true;
  ULONGLONG since = 0, until = 0;
  void hide() {
    if (hwnd) {
      KillTimer(hwnd, 1);
      ShowWindow(hwnd, SW_HIDE);
    }
  }
  // The rail grows from the sun. Mirror the entire layout for Arabic.
  void draw(HDC dc, int w, int h) const {
    const auto px = [w](int dip) { return MulDiv(dip, w, 192); };
    const auto ink = dark ? RGB(251, 251, 252) : RGB(26, 27, 30);
    const auto base = dark ? RGB(41, 44, 50) : RGB(246, 246, 248);
    const auto accent = dark ? RGB(81, 194, 255) : RGB(0, 103, 178);
    const auto track = dark ? RGB(154, 157, 162) : RGB(117, 121, 129);
    auto brush = CreateSolidBrush(base);
    RECT r{0, 0, w, h};
    FillRect(dc, &r, brush);
    DeleteObject(brush);
    const int x = px(ar ? 50 : 36), length = w - px(86), thick = std::max(3, px(4));
    const int y = (h - thick) / 2, filled = MulDiv(value, length, 100);
    auto rail = [&](COLORREF color) {
      auto b = CreateSolidBrush(color);
      auto old = SelectObject(dc, b);
      auto pen = SelectObject(dc, GetStockObject(NULL_PEN));
      RoundRect(dc, x, y, x + length + 1, y + thick + 1, thick, thick);
      SelectObject(dc, pen);
      SelectObject(dc, old);
      DeleteObject(b);
    };
    rail(track);
    if (filled > 0) {
      auto state = SaveDC(dc);
      IntersectClipRect(dc, ar ? x + length - filled : x, y, ar ? x + length : x + filled,
                        y + thick);
      rail(accent);
      RestoreDC(dc, state);
    }
    auto label = [&](const wchar_t* face, const std::wstring& str, int center, int size) {
      auto font = CreateFontW(-px(size), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0,
                              ANTIALIASED_QUALITY, 0, face);
      auto prev = SelectObject(dc, font);
      SetBkMode(dc, TRANSPARENT);
      SetTextColor(dc, ink);
      RECT rc{center - px(22), 0, center + px(22), h};
      DrawTextW(dc, str.c_str(), -1, &rc, DT_CENTER | DT_SINGLELINE | DT_VCENTER | DT_NOPREFIX);
      SelectObject(dc, prev);
      DeleteObject(font);
    };
    auto digits = std::to_wstring(value);
    if (ar)
      for (auto& n : digits) n = static_cast<wchar_t>(n - L'0' + 0x660);
    label(L"Segoe MDL2 Assets", L"\uE706", ar ? w - px(19) : px(19), 15);
    label(L"Segoe UI", digits + (ar ? L"\u066A" : L"%"), ar ? px(25) : w - px(25), 13);
  }
  static LRESULT CALLBACK proc(HWND w, UINT msg, WPARAM a, LPARAM b) {
    auto self = reinterpret_cast<BrightnessOverlay*>(GetWindowLongPtrW(w, GWLP_USERDATA));
    if (self && msg == WM_TIMER) {
      if (!IsWindowVisible(w)) return 0;
      auto now = GetTickCount64();
      if (now >= self->until) {
        self->hide();
        return 0;
      }
      double t =
          self->motion ? std::min({1., (now - self->since) / 110., (self->until - now) / 170.}) : 1;
      SetLayeredWindowAttributes(w, 0, BYTE(2.55 * self->opacity * t), LWA_ALPHA);
      auto wait = self->until - now;
      SetTimer(w, 1,
               !self->motion ? UINT(wait)
               : t < 1       ? 16
                             : UINT(std::max<ULONGLONG>(wait, 170) - 169),
               nullptr);
      return 0;
    }
    if (self && msg == WM_PAINT) {
      PAINTSTRUCT p{};
      HDC dc = BeginPaint(w, &p);
      RECT r;
      GetClientRect(w, &r);
      self->draw(dc, r.right, r.bottom);
      EndPaint(w, &p);
      return 0;
    }
    return DefWindowProcW(w, msg, a, b);
  }
  void show(int v) {
    if (v < 0 || v > 100) return;
    if (!hwnd) {
      WNDCLASSW c{};
      c.lpszClassName = L"TactoraBrightnessOverlay";
      c.lpfnWndProc = proc;
      c.hInstance = GetModuleHandleW(nullptr);
      RegisterClassW(&c);
      hwnd = CreateWindowExW(
          WS_EX_TOPMOST | WS_EX_NOACTIVATE | WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_TRANSPARENT,
          c.lpszClassName, L"", WS_POPUP, 0, 0, 0, 0, nullptr, nullptr, c.hInstance, nullptr);
      if (!hwnd) return;
      SetWindowLongPtr(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(this));
    }
    value = v;
    RECT r{};
    SystemParametersInfo(SPI_GETWORKAREA, 0, &r, 0);
    const int dpi = int(GetDpiForSystem());
    const auto px = [=](int dip) { return MulDiv(dip, dpi, 96); };
    const int h = px(47), w = px(192);
    int x = (r.left + r.right - w) / 2;
    int y = r.bottom - h - px(24);
    auto region = CreateRoundRectRgn(0, 0, w + 1, h + 1, px(16), px(16));
    if (region && !SetWindowRgn(hwnd, region, FALSE)) DeleteObject(region);
    auto now = GetTickCount64();
    if (!IsWindowVisible(hwnd)) since = now;
    until = now + duration;
    if (!IsWindowVisible(hwnd)) SetLayeredWindowAttributes(hwnd, 0, motion ? 0 : 242, LWA_ALPHA);
    SetWindowPos(hwnd, HWND_TOPMOST, x, y, w, h, SWP_SHOWWINDOW | SWP_NOACTIVATE);
    InvalidateRect(hwnd, nullptr, FALSE);
    SendMessage(hwnd, WM_TIMER, 1, 0);
  }
  ~BrightnessOverlay() {
    if (hwnd) DestroyWindow(hwnd);
  }
};
