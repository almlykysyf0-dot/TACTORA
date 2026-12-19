#pragma once
#include <windows.h>
#include <string>
#include <algorithm>
struct Overlay {
  HWND hwnd = nullptr;
  int position = 0, size = 100, duration = 1150, opacity = 95, value = 0;
  bool enabled = true, motion = true;
  ULONGLONG since = 0, until = 0;
  std::wstring glyph;
  void hide() {
    if (hwnd) {
      KillTimer(hwnd, 1);
      ShowWindow(hwnd, SW_HIDE);
    }
  }
  static LRESULT CALLBACK proc(HWND w, UINT msg, WPARAM a, LPARAM b) {
    auto self = reinterpret_cast<Overlay*>(GetWindowLongPtrW(w, GWLP_USERDATA));
    if (self && msg == WM_TIMER) {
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
      auto fill = [&](RECT v, COLORREF color) {
        auto brush = CreateSolidBrush(color);
        FillRect(dc, &v, brush);
        DeleteObject(brush);
      };
      fill(r, RGB(17, 27, 43));
      int width = r.right, height = r.bottom;
      int left = width / 5, right = width * 3 / 4, y = height / 2, half = std::max(2, height / 22);
      fill({left, y - half, right, y + half}, RGB(46, 65, 88));
      fill({left, y - half, left + (right - left) * self->value / 100, y + half},
           RGB(53, 225, 221));
      auto text = [&](const wchar_t* face, std::wstring s, RECT v) {
        HFONT font = CreateFontW(-height / 3, 0, 0, 0, 500, 0, 0, 0, DEFAULT_CHARSET, 0, 0,
                                 CLEARTYPE_QUALITY, 0, face);
        auto prev = SelectObject(dc, font);
        SetBkMode(dc, TRANSPARENT);
        SetTextColor(dc, RGB(244, 247, 255));
        DrawTextW(dc, s.c_str(), -1, &v, DT_CENTER | DT_SINGLELINE | DT_VCENTER);
        SelectObject(dc, prev);
        DeleteObject(font);
      };
      text(L"Segoe MDL2 Assets", self->glyph, {0, 0, left, height});
      text(L"Segoe UI", std::to_wstring(self->value) + L"%", {right, 0, width, height});
      EndPaint(w, &p);
      return 0;
    }
    return DefWindowProcW(w, msg, a, b);
  }
  void show(const std::string& a, int v, HWND owner) {
    if (!enabled || v < 0 || v > 100) return;
    if (!hwnd) {
      WNDCLASSW c{};
      c.lpszClassName = L"TactoraOverlay";
      c.lpfnWndProc = proc;
      c.hInstance = GetModuleHandleW(nullptr);
      RegisterClassW(&c);
      hwnd = CreateWindowExW(
          WS_EX_TOPMOST | WS_EX_NOACTIVATE | WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_TRANSPARENT,
          c.lpszClassName, L"", WS_POPUP, 0, 0, 0, 0, nullptr, nullptr, c.hInstance, nullptr);
      if (!hwnd) return;
      SetWindowLongPtr(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(this));
    }
    glyph = a.rfind("vol", 0) == 0 ? L"\uE767" : a.rfind("key", 0) == 0 ? L"\uE765" : L"\uE706";
    value = v;
    RECT r{};
    SystemParametersInfo(SPI_GETWORKAREA, 0, &r, 0);
    int h = MulDiv(60, GetDpiForWindow(owner) * size, 9600), w = h * 5;
    int x = position == 2 ? r.right - w - 24 : (r.left + r.right - w) / 2;
    int y = position == 1 ? r.top + 30 : r.bottom - h - 38;
    SetWindowRgn(hwnd, CreateRoundRectRgn(0, 0, w + 1, h + 1, h / 2, h / 2), FALSE);
    auto now = GetTickCount64();
    if (!IsWindowVisible(hwnd)) since = now;
    until = now + duration;
    SendMessage(hwnd, WM_TIMER, 1, 0);
    SetWindowPos(hwnd, HWND_TOPMOST, x, y, w, h, SWP_SHOWWINDOW | SWP_NOACTIVATE);
    InvalidateRect(hwnd, nullptr, FALSE);
  }
  ~Overlay() {
    if (hwnd) DestroyWindow(hwnd);
  }
};
