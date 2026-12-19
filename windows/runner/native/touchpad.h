#pragma once
#include <windows.h>
extern "C" {
#include <hidsdi.h>
}
#include <vector>
#include <string>
#include "../core/gesture.h"

namespace edge {
// Only the digitizer touchpad TLC is registered. Do not suppress legacy input.
struct Touchpad {
  HANDLE handle = nullptr;
  std::vector<BYTE> descriptor;
  struct Axis {
    LONG min = 0, max = 0;
  };
  struct Slot {
    USHORT link = 0;
    Axis x, y;
  };
  std::vector<Slot> slots;
  USHORT bytes = 0;
  DWORD vid = 0, pid = 0;
  bool registered = false, observed = false, background = false;
  unsigned found = 0;
  Frame pending{};
  ULONG remaining = 0;
  PHIDP_PREPARSED_DATA ppd() { return reinterpret_cast<PHIDP_PREPARSED_DATA>(descriptor.data()); }
  bool open(HANDLE h) {
    UINT n = 0;
    if (GetRawInputDeviceInfoW(h, RIDI_PREPARSEDDATA, nullptr, &n) != 0 || !n || n > 65536)
      return false;
    descriptor.resize(n);
    if (GetRawInputDeviceInfoW(h, RIDI_PREPARSEDDATA, descriptor.data(), &n) != n) return false;
    HIDP_CAPS c{};
    if (HidP_GetCaps(ppd(), &c) != HIDP_STATUS_SUCCESS || c.UsagePage != 13 || c.Usage != 5)
      return false;
    USHORT count = c.NumberInputValueCaps;
    std::vector<HIDP_VALUE_CAPS> values(count);
    if (!count ||
        HidP_GetValueCaps(HidP_Input, values.data(), &count, ppd()) != HIDP_STATUS_SUCCESS)
      return false;
    slots.clear();
    bytes = c.InputReportByteLength;
    for (auto& v : values) {
      if (v.UsagePage != 1 || !v.LinkCollection || v.LogicalMax <= v.LogicalMin) continue;
      auto has = [&](int id) {
        return v.IsRange ? (v.Range.UsageMin <= id && v.Range.UsageMax >= id)
                         : v.NotRange.Usage == id;
      };
      if (!has(48) && !has(49)) continue;
      auto s = std::find_if(slots.begin(), slots.end(),
                            [&](auto& a) { return a.link == v.LinkCollection; });
      if (s == slots.end()) {
        slots.push_back({v.LinkCollection, {}, {}});
        s = slots.end() - 1;
      }
      if (has(48)) s->x = {v.LogicalMin, v.LogicalMax};
      if (has(49)) s->y = {v.LogicalMin, v.LogicalMax};
    }
    if (slots.empty() || slots.size() > 32) return false;
    for (auto& s : slots)
      if (s.x.max <= s.x.min || s.y.max <= s.y.min) return false;
    handle = h;
    return true;
  }
  void scan(HWND w) {
    const bool listening = registered;
    *this = Touchpad{};
    RAWINPUTDEVICE rid{13, 5, RIDEV_INPUTSINK | RIDEV_DEVNOTIFY, w};
    registered = listening || RegisterRawInputDevices(&rid, 1, sizeof(rid)) != 0;
    UINT n = 0;
    if (GetRawInputDeviceList(nullptr, &n, sizeof(RAWINPUTDEVICELIST)) != 0 || !n || n > 4096)
      return;
    std::vector<RAWINPUTDEVICELIST> list(n);
    if (GetRawInputDeviceList(list.data(), &n, sizeof(list[0])) == UINT(-1)) return;
    for (auto& d : list) {
      RID_DEVICE_INFO info{};
      UINT size = info.cbSize = sizeof(info);
      if (d.dwType != RIM_TYPEHID ||
          GetRawInputDeviceInfoW(d.hDevice, RIDI_DEVICEINFO, &info, &size) == UINT(-1))
        continue;
      auto& h = info.hid;
      if (h.usUsagePage != 13 || h.usUsage != 5) continue;
      ++found;
      if (!handle && open(d.hDevice)) {
        vid = h.dwVendorId;
        pid = h.dwProductId;
      }
    }
  }
  template <class Fn>
  void read(HRAWINPUT raw, bool bg, Fn onFrame) {
    UINT n = 0;
    if (!handle || GetRawInputData(raw, RID_INPUT, nullptr, &n, sizeof(RAWINPUTHEADER)) != 0 ||
        n < sizeof(RAWINPUTHEADER) + 8 || n > 65536)
      return;
    std::vector<BYTE> data(n);
    if (GetRawInputData(raw, RID_INPUT, data.data(), &n, sizeof(RAWINPUTHEADER)) != n) return;
    decode(*reinterpret_cast<RAWINPUT*>(data.data()), n, bg, onFrame);
  }
  template <class Fn>
  void decode(RAWINPUT& in, UINT n, bool bg, Fn onFrame) {
    if (!handle || n < sizeof(RAWINPUTHEADER) + 8) return;
    auto& hid = in.data.hid;
    if (in.header.dwType != RIM_TYPEHID ||
        (in.header.hDevice ? in.header.hDevice != handle : found != 1) || !bytes ||
        hid.dwSizeHid != bytes || hid.dwCount > (n - sizeof(RAWINPUTHEADER) - 8) / bytes)
      return;
    for (DWORD i = 0; i < hid.dwCount; ++i) {
      auto r = reinterpret_cast<PCHAR>(hid.bRawData + i * bytes);
      auto value = [&](USHORT page, USHORT link, USHORT key, ULONG& out) {
        return HidP_GetUsageValue(HidP_Input, page, link, key, &out, ppd(), r, bytes) ==
               HIDP_STATUS_SUCCESS;
      };
      ULONG count = 0;
      if (!value(13, 0, 0x54, count) || count > 32) {
        remaining = 0;
        continue;
      }
      auto t = GetTickCount64();
      if (count) {
        bool incomplete = remaining != 0;
        pending = {};
        pending.time = t;
        pending.safe = !incomplete;
        remaining = count;
      }
      if (!remaining || t - pending.time > 55) {
        remaining = 0;
        continue;
      }
      for (auto& slot : slots) {
        USAGE flags[32]{};
        ULONG len = 32;
        if (HidP_GetUsages(HidP_Input, 13, slot.link, flags, &len, ppd(), r, bytes) !=
            HIDP_STATUS_SUCCESS) {
          pending.safe = false;
          break;
        }
        auto set = [&](USAGE k) { return std::find(flags, flags + len, k) != flags + len; };
        if (set(0x42)) {
          ULONG x = 0, y = 0, id = 0;
          if (!set(0x47) || !value(1, slot.link, 48, x) || !value(1, slot.link, 49, y) ||
              !value(13, slot.link, 0x51, id))
            pending.safe = false;
          double nx = (double(x) - slot.x.min) / (slot.x.max - slot.x.min);
          double ny = (double(y) - slot.y.min) / (slot.y.max - slot.y.min);
          if (nx < 0 || nx > 1 || ny < 0 || ny > 1) pending.safe = false;
          if (pending.count < 2) pending.p[pending.count] = {nx, ny, id};
          pending.count++;
        }
        if (!--remaining) break;
      }
      if (!remaining) {
        if (pending.safe && pending.count > 0) {
          observed = true;
          background |= bg;
        }
        onFrame(pending);
      }
    }
  }
};
}  // namespace edge
