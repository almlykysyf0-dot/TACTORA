#include "../windows/runner/native/touchpad.h"
#include <cstdio>
#include "../windows/runner/native/device_info.h"
using namespace edge;
int main(int argc, char** argv) {
  HWND w = CreateWindowExW(0, L"STATIC", L"TactoraProbe", 0, 0, 0, 0, 0, HWND_MESSAGE, nullptr,
                           nullptr, nullptr);
  Touchpad device;
  device.scan(w);
  printf("registered=%d devices=%d descriptor=%d %04x:%04x bytes=%d\n", device.registered,
         device.found, device.handle != nullptr, device.vid, device.pid, device.bytes);
  if (!device.handle) return 2;
  DeviceInfo info(device.handle);
  printf("%ls %ls %ls\n", info.name.c_str(), info.driver.c_str(), info.version.c_str());
  HIDP_CAPS c{};
  HidP_GetCaps(device.ppd(), &c);
  USHORT n = c.NumberInputButtonCaps;
  std::vector<HIDP_BUTTON_CAPS> b(n);
  HidP_GetButtonCaps(HidP_Input, b.data(), &n, device.ppd());
  for (auto& v : b)
    printf("button link %u page %u usage %x .. %x\n", v.LinkCollection, v.UsagePage,
           v.NotRange.Usage, v.IsRange ? v.Range.UsageMax : v.NotRange.Usage);
  n = c.NumberInputValueCaps;
  std::vector<HIDP_VALUE_CAPS> vals(n);
  HidP_GetValueCaps(HidP_Input, vals.data(), &n, device.ppd());
  for (auto& v : vals)
    printf("value link %u page %u usage %x bits %u max %ld\n", v.LinkCollection, v.UsagePage,
           v.NotRange.Usage, v.BitSize, v.LogicalMax);
  fflush(stdout);
  Gesture engine;
  Config config;
  for (auto& zone : config.map)
    for (auto& m : zone) m.on = true;
  for (int i = 4; i < 8; i++)
    for (auto& m : config.map[i]) m.on = false;
  engine.setup(config);
  int packets = 0, frames = 0, positions = 0, invalid = 0, actions = 0;
  SetTimer(w, 1, 1000 * (argc > 1 ? atoi(argv[1]) : 60), nullptr);
  MSG msg;
  while (GetMessage(&msg, nullptr, 0, 0) > 0) {
    if (msg.message == WM_TIMER) break;
    if (msg.message == WM_INPUT) {
      auto raw = (HRAWINPUT)msg.lParam;
      if (++packets <= 3) {
        alignas(8) BYTE buf[8192];
        UINT nb = sizeof(buf);
        if (GetRawInputData(raw, RID_INPUT, buf, &nb, sizeof(RAWINPUTHEADER)) != UINT(-1)) {
          auto p = (RAWINPUT*)buf;
          auto h = &p->data.hid;
          printf("source=%s reportSize=%d reports=%d\n",
                 p->header.hDevice == device.handle ? "match"
                 : p->header.hDevice                ? "other"
                                                    : "zero",
                 h->dwSizeHid, h->dwCount);
          for (auto slot : device.slots) {
            ULONG len = 32;
            USAGE flags[32]{};
            auto r = (PCHAR)h->bRawData;
            auto code = HidP_GetUsages(HidP_Input, 13, slot.link, flags, &len, device.ppd(), r,
                                       h->dwSizeHid);
            printf("flag status=%lx count=%lu", code, len);
            for (unsigned i = 0; i < len && i < 32; i++) printf(" %x", flags[i]);
            ULONG cnt = 0;
            auto res =
                HidP_GetUsageValue(HidP_Input, 13, 0, 0x54, &cnt, device.ppd(), r, h->dwSizeHid);
            printf(" contacts status=%lx count=%lu\n", res, cnt);
            fflush(stdout);
          }
        }
      }
      device.read(raw, true, [&](Frame frame) {
        frames++;
        if (frame.safe && frame.count) positions++;
        if (!frame.safe) invalid++;
        auto result = engine.feed(frame);
        if (result.fired && ++actions <= 12) {
          printf("swipe zone=%d motion=%d\n", result.zone, result.motion);
          fflush(stdout);
        }
      });
    }
    DispatchMessage(&msg);
  }
  printf("packets=%d frames=%d validPositions=%d rejected=%d events=%d\n", packets, frames,
         positions, invalid, actions);
}
