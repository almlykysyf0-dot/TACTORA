#include "controls.h"
#include <mmdeviceapi.h>
#include <servprov.h>
#include <endpointvolume.h>
#include <wbemidl.h>
#include <highlevelmonitorconfigurationapi.h>
#include <physicalmonitorenumerationapi.h>
#include <wrl/client.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Devices.Enumeration.h>
#include <winrt/Windows.Devices.Lights.h>
#include <winrt/Windows.UI.h>
#include <winrt/Windows.Media.Control.h>
#include <algorithm>
#include <cmath>
#include <vector>

namespace controls {
using Microsoft::WRL::ComPtr;
Status success(int v = -1) { return {true, v, "ok"}; }
Status volume(int delta, bool toggle) {
  ComPtr<IMMDeviceEnumerator> en;
  ComPtr<IMMDevice> dev;
  ComPtr<IAudioEndpointVolume> audio;
  if (FAILED(
          CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL, IID_PPV_ARGS(&en))) ||
      FAILED(en->GetDefaultAudioEndpoint(eRender, eMultimedia, &dev)) ||
      FAILED(dev->Activate(__uuidof(IAudioEndpointVolume), CLSCTX_ALL, nullptr, &audio)))
    return {};
  if (toggle) {
    BOOL muted = FALSE;
    if (FAILED(audio->GetMute(&muted)) || FAILED(audio->SetMute(!muted, nullptr)) ||
        FAILED(audio->GetMute(&muted)))
      return {};
    return success(muted ? 1 : 0);
  }
  float v = 0;
  if (FAILED(audio->GetMasterVolumeLevelScalar(&v))) return {};
  if (delta) {
    const int initial = int(std::round(v * 100));
    const int desired = std::clamp(initial + delta, 0, 100);
    const int direction = delta > 0 ? 1 : -1;
    BOOL muted = FALSE;
    auto shell = GetShellWindow();
    if (desired == initial) return success(initial);
    // Let Explorer perform the last normal volume increment. The shell owns
    // its flyout. Core Audio sets the exact target on nonstandard endpoints.
    if (shell && SUCCEEDED(audio->GetMute(&muted)) && !muted && std::abs(desired - initial) >= 2) {
      int pre = desired - direction * 2;
      if (pre == initial || SUCCEEDED(audio->SetMasterVolumeLevelScalar(pre / 100.f, nullptr))) {
        DWORD_PTR result{};
        int cmd = delta > 0 ? APPCOMMAND_VOLUME_UP : APPCOMMAND_VOLUME_DOWN;
        if (SendMessageTimeoutW(shell, WM_APPCOMMAND, reinterpret_cast<WPARAM>(shell),
                                MAKELPARAM(0, cmd), SMTO_ABORTIFHUNG | SMTO_BLOCK, 120, &result)) {
          for (int i = 0; i < 5; i++) {
            Sleep(6);
            if (SUCCEEDED(audio->GetMasterVolumeLevelScalar(&v)) &&
                int(std::round(v * 100)) == desired)
              return success(desired);
          }
        }
      }
    }
    if (FAILED(audio->SetMasterVolumeLevelScalar(desired / 100.f, nullptr))) return {};
  }
  if (FAILED(audio->GetMasterVolumeLevelScalar(&v))) return {};
  return success(int(std::round(v * 100)));
}
struct B {
  BSTR s;
  explicit B(const wchar_t* str) : s(SysAllocString(str)) {}
  ~B() { SysFreeString(s); }
  operator BSTR() const { return s; }
};
struct Variant : VARIANT {
  Variant() { VariantInit(this); }
  ~Variant() { VariantClear(this); }
};
struct Backlight {
  ComPtr<IWbemServices> svc;
  bool connect() {
    ComPtr<IWbemLocator> locator;
    return SUCCEEDED(CoCreateInstance(CLSID_WbemLocator, nullptr, CLSCTX_INPROC_SERVER,
                                      IID_PPV_ARGS(&locator))) &&
           SUCCEEDED(locator->ConnectServer(B(L"ROOT\\WMI"), nullptr, nullptr, nullptr, 0, nullptr,
                                            nullptr, &svc)) &&
           SUCCEEDED(CoSetProxyBlanket(svc.Get(), RPC_C_AUTHN_WINNT, RPC_C_AUTHZ_NONE, nullptr,
                                       RPC_C_AUTHN_LEVEL_CALL, RPC_C_IMP_LEVEL_IMPERSONATE, nullptr,
                                       EOAC_NONE));
  }
  ComPtr<IWbemClassObject> query(const wchar_t* q) {
    ComPtr<IEnumWbemClassObject> rows;
    ComPtr<IWbemClassObject> obj;
    ULONG got = 0;
    if (SUCCEEDED(svc->ExecQuery(B(L"WQL"), B(q),
                                 WBEM_FLAG_FORWARD_ONLY | WBEM_FLAG_RETURN_IMMEDIATELY, nullptr,
                                 &rows)))
      rows->Next(800, 1, &obj, &got);
    return obj;
  }
  int read() {
    auto row = query(L"SELECT CurrentBrightness FROM WmiMonitorBrightness WHERE Active=TRUE");
    Variant v;
    if (!row || FAILED(row->Get(L"CurrentBrightness", 0, &v, nullptr, nullptr)) || v.vt != VT_UI1)
      return -1;
    return v.bVal;
  }
  bool write(int val) {
    auto row = query(L"SELECT * FROM WmiMonitorBrightnessMethods WHERE Active=TRUE");
    ComPtr<IWbemClassObject> cls, params, input, output;
    Variant path, level, timeout, ret;
    level.vt = VT_UI1;
    level.bVal = static_cast<BYTE>(val);
    timeout.vt = VT_I4;
    timeout.lVal = 0;
    return row && SUCCEEDED(row->Get(L"__PATH", 0, &path, nullptr, nullptr)) &&
           path.vt == VT_BSTR &&
           SUCCEEDED(
               svc->GetObject(B(L"WmiMonitorBrightnessMethods"), 0, nullptr, &cls, nullptr)) &&
           SUCCEEDED(cls->GetMethod(L"WmiSetBrightness", 0, &params, nullptr)) &&
           SUCCEEDED(params->SpawnInstance(0, &input)) &&
           SUCCEEDED(input->Put(L"Brightness", 0, &level, 0)) &&
           SUCCEEDED(input->Put(L"Timeout", 0, &timeout, 0)) &&
           SUCCEEDED(svc->ExecMethod(path.bstrVal, B(L"WmiSetBrightness"), 0, nullptr, input.Get(),
                                     &output, nullptr)) &&
           (!output || FAILED(output->Get(L"ReturnValue", 0, &ret, nullptr, nullptr)) ||
            ret.vt == VT_EMPTY ||
            (ret.vt == VT_BOOL ? ret.boolVal != VARIANT_FALSE : ret.lVal == 0));
  }
};
struct Ddc {
  int delta = 0;
  Status status{};
  static BOOL CALLBACK visit(HMONITOR m, HDC, LPRECT, LPARAM context) {
    auto& self = *reinterpret_cast<Ddc*>(context);
    DWORD n = 0;
    if (!GetNumberOfPhysicalMonitorsFromHMONITOR(m, &n) || !n || n > 64) return TRUE;
    std::vector<PHYSICAL_MONITOR> a(n);
    if (!GetPhysicalMonitorsFromHMONITOR(m, n, a.data())) return TRUE;
    bool matched = false;
    for (auto& item : a) {
      auto h = item.hPhysicalMonitor;
      DWORD flags = 0, temp = 0, low = 0, current = 0, high = 0;
      if (!GetMonitorCapabilities(h, &flags, &temp) || !(flags & MC_CAPS_BRIGHTNESS) ||
          !GetMonitorBrightness(h, &low, &current, &high) || high <= low || current < low ||
          current > high)
        continue;
      matched = true;
      double span = double(high - low);
      auto target = static_cast<DWORD>(
          std::round(std::clamp(current + self.delta * span / 100.0, double(low), double(high))));
      if (!self.delta ||
          (SetMonitorBrightness(h, target) && GetMonitorBrightness(h, &low, &current, &high)))
        self.status = success(int(std::round((current - low) * 100.0 / span)));
      break;
    }
    DestroyPhysicalMonitors(n, a.data());
    return !matched;
  }
};
// Optional Windows 11 shell integration. This service is undocumented:
// do not use it on Windows 10 or substitute a different flyout on failure.
// Compatibility reference: https://gist.github.com/qwerty12/4b3f41eb61724cd9e8f2bb5cc15c33c2
struct __declspec(uuid("41f9d2fb-7834-4ab6-8b1b-73e74064b465")) FlyoutDisplay : IUnknown {
  virtual HRESULT STDMETHODCALLTYPE Show(int kind, DWORD flags) = 0;
};
static bool supportsBrightnessFlyout() {
  wchar_t build[32]{};
  DWORD size = sizeof(build);
  if (RegGetValueW(HKEY_LOCAL_MACHINE, LR"(SOFTWARE\Microsoft\Windows NT\CurrentVersion)",
                   L"CurrentBuildNumber", RRF_RT_REG_SZ, nullptr, build, &size) != ERROR_SUCCESS)
    return false;
  return _wtoi(build) >= 22000;
}
static void showPanelBrightness() {
  static const bool supported = supportsBrightnessFlyout();
  if (!supported || !GetShellWindow()) return;
  CLSID shell{};
  ComPtr<IServiceProvider> provider;
  ComPtr<FlyoutDisplay> display;
  if (FAILED(CLSIDFromString(L"{C2F03A33-21F5-47FA-B4BB-156362A2F239}", &shell)) ||
      FAILED(CoCreateInstance(shell, nullptr, CLSCTX_LOCAL_SERVER, IID_PPV_ARGS(&provider))) ||
      FAILED(provider->QueryService(__uuidof(FlyoutDisplay), IID_PPV_ARGS(&display))) || !display)
    return;
  constexpr int brightnessKind = 3;
  display->Show(brightnessKind, 0);
}
Status brightness(int delta, bool external) {
  if (external) {
    Ddc d{delta};
    EnumDisplayMonitors(nullptr, nullptr, Ddc::visit, reinterpret_cast<LPARAM>(&d));
    return d.status;
  }
  Backlight light;
  if (!light.connect()) return {};
  auto v = light.read();
  if (v < 0) return {};
  if (delta) {
    if (!light.write(std::clamp(v + delta, 0, 100))) return {};
    for (int i = 0; i < 4; ++i) {
      int actual = light.read();
      if (actual != v || i == 3) {
        v = actual;
        break;
      }
      Sleep(20);
    }
  }
  if (delta && v >= 0 && v <= 100) showPanelBrightness();
  return v >= 0 ? success(v) : Status{};
}
using namespace winrt::Windows::Devices::Lights;
using namespace winrt::Windows::Media::Control;
thread_local LampArray keyboard{nullptr};
thread_local GlobalSystemMediaTransportControlsSessionManager manager{nullptr};
struct SeekState {
  std::wstring source;
  ULONGLONG when = 0;
  int64_t last = 0, duration = 0, stamp = 0;
};
thread_local SeekState seek;
void shutdown() {
  seek = {};
  keyboard = nullptr;
  manager = nullptr;
}
Status lighting(int delta) {
  bool detected = false;
  if (!keyboard || !delta || !keyboard.IsAvailable()) {
    keyboard = nullptr;
    using winrt::Windows::Devices::Enumeration::DeviceInformation;
    auto items = DeviceInformation::FindAllAsync(LampArray::GetDeviceSelector()).get();
    for (auto const& item : items) {
      auto k = LampArray::FromIdAsync(item.Id()).get();
      if (k && k.LampArrayKind() == LampArrayKind::Keyboard) {
        detected = true;
        if (!k.IsAvailable() || !k.IsEnabled() || !k.IsConnected()) continue;
        keyboard = k;
        break;
      }
    }
  }
  if (!keyboard || !keyboard.IsAvailable())
    return {false, -1, detected ? "lightBusy" : "noKeyboard"};
  if (delta) {
    auto previous = keyboard.BrightnessLevel();
    auto level = std::clamp(previous + delta / 100.0, 0.0, 1.0);
    keyboard.BrightnessLevel(level);
    // A lamp array needs an actual color frame. Only write when the OS grants control.
    keyboard.SetColor(winrt::Windows::UI::Color{255, 255, 255, 255});
    if (!keyboard.IsAvailable() || std::abs(level - keyboard.BrightnessLevel()) > .01)
      return {false, -1, "lightBusy"};
  }
  return success(int(std::round(keyboard.BrightnessLevel() * 100)));
}
using Session = GlobalSystemMediaTransportControlsSession;
constexpr auto playerId = L"Microsoft.ZuneMusic_8wekyb3d8bbwe!Microsoft.ZuneMusic";
Session selectedSession(bool windowsPlayer) {
  if (!manager) manager = GlobalSystemMediaTransportControlsSessionManager::RequestAsync().get();
  auto current = manager.GetCurrentSession();
  if (!windowsPlayer && current) return current;
  // Never substitute an unrelated app for an explicitly selected player.
  Session match{nullptr};
  for (auto const& candidate : manager.GetSessions()) {
    if (windowsPlayer && candidate.SourceAppUserModelId() != playerId) continue;
    if (match) return nullptr;
    match = candidate;
  }
  return match;
}
Status media(const std::string& cmd, int step, bool windowsPlayer) {
  auto s = selectedSession(windowsPlayer);
  if (!s) {
    seek = {};
    return {false, -1, windowsPlayer ? "noPlayer" : "noSession"};
  }
  auto info = s.GetPlaybackInfo();
  if (!info) return {};
  auto c = info.Controls();
  if (cmd == "media")
    return success((c.IsPlaybackPositionEnabled() ? 1 : 0) | (c.IsPlaybackRateEnabled() ? 2 : 0) |
                   (c.IsPlayPauseToggleEnabled() ? 4 : 0) | (c.IsNextEnabled() ? 8 : 0) |
                   (c.IsPreviousEnabled() ? 16 : 0));
  if ((cmd == "fwd" || cmd == "back") && !c.IsPlaybackPositionEnabled()) {
    seek = {};
    return {false, -1, "noSeek"};
  }
  bool done = false;
  if (cmd != "fwd" && cmd != "back") seek = {};
  if (cmd == "play" && c.IsPlayPauseToggleEnabled()) done = s.TryTogglePlayPauseAsync().get();
  if (cmd == "next" && c.IsNextEnabled()) done = s.TrySkipNextAsync().get();
  if (cmd == "prev" && c.IsPreviousEnabled()) done = s.TrySkipPreviousAsync().get();
  if ((cmd == "fwd" || cmd == "back") && c.IsPlaybackPositionEnabled()) {
    auto tl = s.GetTimelineProperties();
    auto min = tl.MinSeekTime().count(), max = tl.MaxSeekTime().count();
    if (max <= min) max = tl.EndTime().count();
    if (max <= min) return {false, -1, "noTimeline"};
    auto pos = tl.Position().count();
    auto rate = info.PlaybackRate();
    if (info.PlaybackStatus() == GlobalSystemMediaTransportControlsSessionPlaybackStatus::Playing) {
      auto elapsed = (winrt::clock::now() - tl.LastUpdatedTime()).count();
      if (elapsed > 0 && elapsed < 864000000000LL)
        pos += static_cast<int64_t>(elapsed * (rate ? rate.Value() : 1.0));
    }
    // Some GSMTC publishers batch timeline updates for several seconds.
    // Accumulate only acknowledged seeks while the same snapshot is stale.
    auto now = GetTickCount64();
    std::wstring src{s.SourceAppUserModelId().c_str()};
    auto stamp = tl.LastUpdatedTime().time_since_epoch().count();
    if (seek.when && seek.source == src && now - seek.when < (src == playerId ? 10000u : 2000u) &&
        seek.duration == max && seek.stamp == stamp) {
      pos = seek.last;
      if (info.PlaybackStatus() == GlobalSystemMediaTransportControlsSessionPlaybackStatus::Playing)
        pos += static_cast<int64_t>((now - seek.when) * 10000.0 * (rate ? rate.Value() : 1.0));
    }
    auto target = std::clamp<int64_t>(pos + (cmd == "fwd" ? 1 : -1) * 10000000LL * step, min, max);
    done = s.TryChangePlaybackPositionAsync(target).get();
    if (done)
      seek = {src, now, target, max, stamp};
    else
      seek = {};
  }
  if ((cmd == "faster" || cmd == "slower") && c.IsPlaybackRateEnabled()) {
    auto r = info.PlaybackRate();
    if (r)
      done = s.TryChangePlaybackRateAsync(
                  std::clamp(r.Value() + (cmd == "faster" ? .25 : -.25), .25, 4.))
                 .get();
  }
  return done ? success() : Status{false, -1, "declined"};
}
Status execute(const std::string& a, int step, bool ddc, bool windowsPlayer) {
  step = std::clamp(step, 1, 60);
  try {
    if (a == "audio" || a == "vol+" || a == "vol-" || a == "mute")
      return volume(a == "vol+" ? step : a == "vol-" ? -step : 0, a == "mute");
    if (a == "screen" || a == "light+" || a == "light-")
      return brightness(a == "light+" ? step : a == "light-" ? -step : 0, ddc);
    if (a == "keys" || a == "key+" || a == "key-")
      return lighting(a == "key+" ? step : a == "key-" ? -step : 0);
    return media(a, step, windowsPlayer);
  } catch (...) {
    if (a == "keys" || a == "key+" || a == "key-")
      keyboard = nullptr;
    else
      manager = nullptr;
    return {};
  }
}
}  // namespace controls
