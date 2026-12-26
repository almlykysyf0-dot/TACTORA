#pragma once
#include "touchpad.h"
#include "controls.h"
#include "mpc.h"
#include "brightness_overlay.h"
#include "shell.h"
#include "device_info.h"
#include <dwmapi.h>
#include <roapi.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <condition_variable>
#include <thread>
#include <mutex>
#include <deque>
#include <optional>
namespace runtime {
using V = flutter::EncodableValue;
using M = flutter::EncodableMap;
using L = flutter::EncodableList;
using Reply = std::unique_ptr<flutter::MethodResult<V>>;
inline V get(const M& m, const char* k) {
  auto it = m.find(V(k));
  return it == m.end() ? V() : it->second;
}
template <typename T>
T read(const M& m, const char* k, T def) {
  auto v = get(m, k);
  auto p = std::get_if<T>(&v);
  return p ? *p : def;
}
inline std::string str(const M& m, const char* k) { return read(m, k, std::string{}); }
inline int number(const M& m, const char* k, int d = 0) { return read(m, k, d); }
inline bool flag(const M& m, const char* k) { return read(m, k, false); }
constexpr auto toast = WM_APP + 41, complete = WM_APP + 42, activate = WM_APP + 43,
               quit = WM_APP + 44;
struct Job {
  std::string action;
  int step;
  bool external, windowsPlayer;
  HWND player;
  int axis;
  uint64_t stroke;
  Reply reply;
  controls::Status answer{};
};
class Runtime {
  HWND window;
  BrightnessOverlay brightness;
  flutter::MethodChannel<V> channel;
  edge::Touchpad pad;
  edge::Gesture engine;
  edge::Config settings;

  NOTIFYICONDATAW tray{};
  UINT taskbar = RegisterWindowMessageW(L"TaskbarCreated");
  bool paused = true, live = false, ar = false, keys = false, added = false, ready = false;
  ULONGLONG last = 0;
  int generation = 0, period = 24;
  std::mutex mutex;
  std::condition_variable cv;
  bool stop = false;
  std::deque<Job> jobs, done;
  std::thread worker;
  void loop() {
    RoInitialize(RO_INIT_MULTITHREADED);
    while (true) {
      std::unique_lock<std::mutex> lock(mutex);
      cv.wait(lock, [this] { return stop || !jobs.empty(); });
      if (stop) break;
      Job j = std::move(jobs.front());
      jobs.pop_front();
      lock.unlock();
      if (j.player) {
        auto sent = mpc::send(j.player, j.action == "fwd", j.step);
        j.answer = {sent, -1, sent ? "mpcSent" : "mpcUnavailable"};
      } else
        j.answer = controls::execute(j.action, j.step, j.external, j.windowsPlayer);
      lock.lock();
      done.emplace_back(std::move(j));
      PostMessage(window, complete, 0, 0);
    }
    controls::shutdown();
    RoUninitialize();
  }
  void notify(const char* event, V data = V()) {
    if (ready) channel.InvokeMethod(event, std::make_unique<V>(std::move(data)));
  }
  M capabilities() {
    DeviceInfo info(pad.handle);
    auto slot = pad.handle ? pad.slots.front() : edge::Touchpad::Slot{};
    return {{V("name"), V(shell::utf(info.name))},
            {V("driver"), V(shell::utf(info.driver))},
            {V("version"), V(shell::utf(info.version))},
            {V("found"), V(int(pad.found))},
            {V("hid"), V(pad.handle && pad.registered)},
            {V("registered"), V(pad.registered)},
            {V("seen"), V(pad.observed)},
            {V("bg"), V(pad.background)},
            {V("vendor"), V(int(pad.vid))},
            {V("product"), V(int(pad.pid))},
            {V("report"), V(int(pad.bytes))},
            {V("x"), V(int(slot.x.max - slot.x.min))},
            {V("y"), V(int(slot.y.max - slot.y.min))},
            {V("startup"), V(shell::startup())}};
  }
  void scan() {
    pad.scan(window);
    engine.setup(settings);
    notify("device", V(capabilities()));
  }
  bool hotkeys(bool enable) {
    if (enable == keys) return keys;
    for (int i = 0; i < 4; i++) UnregisterHotKey(window, 120 + i);
    keys = false;
    if (enable) {
      for (int i = 0; i < 4; i++)
        if (!RegisterHotKey(window, 120 + i, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_F7 + i)) {
          for (int j = 0; j < i; j++) UnregisterHotKey(window, 120 + j);
          return false;
        }
      keys = true;
    }
    return keys;
  }
  void configure(const M& a, Reply r) {
    period = flag(a, "eco") ? 60 : 24;
    paused = flag(a, "paused");
    ar = flag(a, "ar");
    brightness.ar = ar;
    brightness.dark = flag(a, "dark");
    brightness.motion = flag(a, "motion");
    generation = number(a, "gen");
    BOOL dark = flag(a, "dark");
    DwmSetWindowAttribute(window, 20, &dark, sizeof(dark));
    int backdrop = 3;
    DwmSetWindowAttribute(window, 38, &backdrop, sizeof(backdrop));
    settings = {};
    settings.threshold = number(a, "threshold", 55) / 1000.;
    settings.cooldown = number(a, "cooldown", 230);
    settings.priority = number(a, "priority");
    for (int i = 0; i < 4; i++)
      settings.width[i] = number(a, ("w" + std::to_string(i)).c_str(), 10) / 100.;
    for (auto& entry : read(a, "bindings", L{})) {
      const auto& b = std::get<M>(entry);
      int z = number(b, "z"), m = number(b, "m");
      if (z < 0 || z > 7 || m < 0 || m >= edge::Count) continue;
      settings.map[z][m] = {true,
                            flag(b, "repeat"),
                            std::clamp(number(b, "gain", 100) / 100., .35, 2.5),
                            number(b, "ms", 65),
                            number(b, "axis"),
                            std::clamp(number(b, "speed", 100), 50, 200)};
    }
    engine.setup(settings);
    const bool wantsKeys = flag(a, "hotkeys");
    const bool active = hotkeys(wantsKeys && !paused);
    r->Success(V(wantsKeys && (paused || active)));
  }
  static V response(const controls::Status& s) {
    return V(M{{V("ok"), V(s.ok)}, {V("value"), V(s.value)}, {V("reason"), V(s.reason)}});
  }
  void call(const flutter::MethodCall<V>& call, Reply r) {
    auto name = call.method_name();
    M a;
    if (call.arguments() && std::holds_alternative<M>(*call.arguments()))
      a = std::get<M>(*call.arguments());
    if (name == "configure") {
      configure(a, std::move(r));
      return;
    }
    if (name == "device") {
      ready = true;
      if (flag(a, "rescan")) scan();
      r->Success(V(capabilities()));
      return;
    }
    if (name == "live") {
      live = flag(a, "on");
      r->Success();
      return;
    }
    if (name == "pick") {
      r->Success(V(shell::pick(window, str(a, "kind"))));
      return;
    }
    if (name == "startup") {
      r->Success(V(shell::startup(flag(a, "on"))));
      return;
    }
    if (name == "foreground") {
      auto w = GetForegroundWindow();
      r->Success(V(w && w != window ? shell::utf(shell::image(w)) : ""));
      return;
    }
    if (name == "exit") {
      r->Success();
      PostMessage(window, quit, 0, 0);
      return;
    }
    if (name == "run") {
      auto action = str(a, "action");
      if (flag(a, "shell")) {
        auto focus = GetForegroundWindow();
        bool ok = focus && shell::run(action, str(a, "arg"), str(a, "target"), focus);
        r->Success(response({ok, -1, ok ? "ok" : "target"}));
        return;
      }
      std::lock_guard<std::mutex> lock(mutex);
      HWND target = nullptr;
      if (!flag(a, "wmp") && (action == "fwd" || action == "back")) {
        auto focus = GetForegroundWindow();
        if (mpc::matches(focus)) target = focus;
      }
      if (jobs.size() >= 5) {
        r->Success(response({false, -1, "busy"}));
        return;
      }
      jobs.push_back({action, number(a, "step", 2), flag(a, "ddc"), flag(a, "wmp"), target,
                      number(a, "axis"), engine.serial(), std::move(r)});
      cv.notify_one();
      return;
    }
    r->NotImplemented();
  }
  void show() {
    ShowWindow(window, IsIconic(window) ? SW_RESTORE : SW_SHOW);
    SetForegroundWindow(window);
    notify("visible", V(true));
  }
  void menu() {
    HMENU menu = CreatePopupMenu();
    AppendMenuW(menu, MF_STRING, 1, ar ? L"فتح تاكتورا" : L"Open TACTORA");
    AppendMenuW(menu, MF_STRING, 2,
                paused ? (ar ? L"استئناف" : L"Resume") : (ar ? L"إيقاف مؤقت" : L"Pause"));
    AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
    AppendMenuW(menu, MF_STRING, 3, ar ? L"خروج" : L"Quit");
    POINT p{};
    GetCursorPos(&p);
    SetForegroundWindow(window);
    int choice =
        TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON, p.x, p.y, 0, window, nullptr);
    DestroyMenu(menu);
    PostMessage(window, WM_NULL, 0, 0);
    if (choice == 1) show();
    if (choice == 2) notify("toggle");
    if (choice == 3) PostMessage(window, quit, 0, 0);
  }

 public:
  Runtime(HWND w, flutter::BinaryMessenger* messenger)
      : window(w),
        channel(messenger, "tactora/edge", &flutter::StandardMethodCodec::GetInstance()),
        worker([this] { loop(); }) {
    channel.SetMethodCallHandler([this](const auto& c, auto r) { call(c, std::move(r)); });
    tray.cbSize = sizeof(tray);
    tray.hWnd = w;
    tray.uID = 1;
    tray.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
    tray.uCallbackMessage = toast;
    tray.hIcon = LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(101));
    wcscpy_s(tray.szTip, L"TACTORA  •  Edge Control");
    added = Shell_NotifyIconW(NIM_ADD, &tray) != 0;
    pad.scan(w);
  }
  ~Runtime() {
    channel.SetMethodCallHandler(nullptr);
    Shell_NotifyIconW(NIM_DELETE, &tray);
    hotkeys(false);
    RAWINPUTDEVICE rid{13, 5, RIDEV_REMOVE, nullptr};
    RegisterRawInputDevices(&rid, 1, sizeof(rid));
    {
      std::lock_guard<std::mutex> lock(mutex);
      stop = true;
    }
    cv.notify_one();
    worker.join();
  }
  bool hasTray() const { return added; }
  std::optional<LRESULT> handle(UINT m, WPARAM wp, LPARAM lp) {
    if (m == taskbar) {
      added = Shell_NotifyIconW(NIM_ADD, &tray) != 0;
      if (!added) show();
      return 0;
    }
    switch (m) {
      case WM_GETMINMAXINFO: {
        auto data = reinterpret_cast<MINMAXINFO*>(lp);
        int dpi = GetDpiForWindow(window);
        data->ptMinTrackSize = {MulDiv(650, dpi, 96), MulDiv(510, dpi, 96)};
        return 0;
      }
      case WM_CLOSE:
        if (added) {
          ShowWindow(window, SW_HIDE);
          notify("visible", V(false));
          return 0;
        }
        break;
      case WM_SIZE:
        notify("visible", V(wp != SIZE_MINIMIZED && IsWindowVisible(window) != 0));
        break;
      case WM_SHOWWINDOW:
        notify("visible", V(wp != 0));
        break;
      case WM_INPUT_DEVICE_CHANGE:
        scan();
        break;
      case WM_POWERBROADCAST:
        if (wp == PBT_APMRESUMEAUTOMATIC || wp == PBT_APMRESUMESUSPEND) scan();
        break;
      case WM_HOTKEY:
        if (keys && wp >= 120 && wp < 124 && !paused) notify("hotkey", V(int(wp - 120)));
        return 0;
      case WM_INPUT: {
        if (!ready || (paused && !live)) break;
        bool known = pad.observed, bg = pad.background;
        pad.read(reinterpret_cast<HRAWINPUT>(lp), GET_RAWINPUT_CODE_WPARAM(wp) == RIM_INPUTSINK,
                 [&](edge::Frame f) {
                   auto result = engine.feed(f);
                   bool report = live && IsWindowVisible(window) && !IsIconic(window) &&
                                 (f.time - last >= static_cast<ULONGLONG>(period) || !f.count);
                   if (report || (!paused && result.fired)) {
                     last = f.time;
                     notify("frame", V(M{{V("z"), V(result.zone)},
                                         {V("m"), V(result.motion)},
                                         {V("n"), V(f.safe ? f.count : 0)},
                                         {V("x"), V(f.p[0].x)},
                                         {V("y"), V(f.p[0].y)},
                                         {V("speed"), V(result.speed)},
                                         {V("fire"), V(!paused && result.fired)},
                                         {V("gen"), V(generation)}}));
                   }
                 });
        if (known != pad.observed || bg != pad.background) notify("device", V(capabilities()));
        break;
      }
      case complete: {
        std::unique_lock<std::mutex> lock(mutex);
        if (done.empty()) return 0;
        auto j = std::move(done.front());
        done.pop_front();
        lock.unlock();
        if (j.axis && j.answer.ok && (j.answer.value == (j.axis > 0 ? 100 : 0)))
          engine.reached(j.stroke, j.axis);
        if (j.answer.ok && (j.action == "light+" || j.action == "light-"))
          brightness.show(j.answer.value);
        else if (j.action == "vol+" || j.action == "vol-" || j.action == "mute")
          brightness.hide();
        j.reply->Success(response(j.answer));
        return 0;
      }
      case activate:
        show();
        return 0;
      case toast:
        if (lp == WM_LBUTTONUP) show();
        if (lp == WM_RBUTTONUP || lp == WM_CONTEXTMENU) menu();
        return 0;
    }
    return {};
  }
};
}  // namespace runtime
