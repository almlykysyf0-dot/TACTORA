#include "../windows/runner/native/touchpad.h"
#include <cstdio>
using namespace edge;
// Build in-memory reports from the current device's descriptor. No OS injection.
int main() {
  HWND w = CreateWindowExW(0, L"STATIC", L"Test", 0, 0, 0, 0, 0, HWND_MESSAGE, nullptr, nullptr,
                           nullptr);
  Touchpad d;
  d.scan(w);
  if (!d.handle) return 77;
  USHORT n = 256;
  HIDP_VALUE_CAPS v[256]{};
  if (HidP_GetValueCaps(HidP_Input, v, &n, d.ppd()) != HIDP_STATUS_SUCCESS) return 2;
  auto slot = d.slots.front();
  auto send = [&](int x, int y, bool tip, bool trusted) {
    alignas(8) BYTE bytes[8192]{};
    auto& raw = *reinterpret_cast<RAWINPUT*>(bytes);
    raw.header.dwType = RIM_TYPEHID;
    raw.header.hDevice = d.handle;
    auto& h = raw.data.hid;
    h.dwSizeHid = d.bytes;
    h.dwCount = 1;
    PCHAR p = reinterpret_cast<PCHAR>(h.bRawData);
    HidP_InitializeReportForID(HidP_Input, v[0].ReportID, d.ppd(), p, d.bytes);
    auto set = [&](USHORT page, USHORT link, USHORT id, ULONG value) {
      return HidP_SetUsageValue(HidP_Input, page, link, id, value, d.ppd(), p, d.bytes);
    };
    set(13, 0, 0x54, 1);
    set(13, slot.link, 0x51, 1);
    set(1, slot.link, 48, x);
    set(1, slot.link, 49, y);
    USAGE flags[2]{0x42, 0x47};
    ULONG count = trusted ? 2 : 1;
    if (tip) HidP_SetUsages(HidP_Input, 13, slot.link, flags, &count, d.ppd(), p, d.bytes);
    Frame result{};
    result.count = -1;
    d.decode(raw, sizeof(bytes), false, [&](Frame f) { result = f; });
    return result;
  };
  auto a = send(slot.x.max * 96 / 100, slot.y.max / 2, true, true);
  auto b = send(slot.x.max * 96 / 100, slot.y.max / 4, true, true);
  auto up = send(0, 0, false, true);
  auto palm = send(10, 10, true, false);
  Gesture g;
  Config cfg;
  cfg.map[Right][Up].on = true;
  g.setup(cfg);
  a.time = 1000;
  b.time = 1090;
  g.feed(a);
  auto act = g.feed(b);
  printf("Descriptor synthesis: %.3f,%.3f to %.3f,%.3f fired=%d lift=%d palmRejected=%d\n",
         a.p[0].x, a.p[0].y, b.p[0].x, b.p[0].y, act.fired, up.count, !palm.safe);
  return !act.fired || up.count != 0 || palm.safe;
}
