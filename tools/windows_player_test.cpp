// Open a generated 45 s silent WAV named silence.wav in the Windows 11 Media Player.
// Use only with the fixture. Skip on a different title, duration or additional player instance.
#include "../windows/runner/native/controls.h"
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Media.Control.h>
#include <cstdio>
using namespace winrt::Windows::Media::Control;
using Session = GlobalSystemMediaTransportControlsSession;
bool fixture(const Session& s) {
  if (!s || s.SourceAppUserModelId() != L"Microsoft.ZuneMusic_8wekyb3d8bbwe!Microsoft.ZuneMusic")
    return false;
  auto title = s.TryGetMediaPropertiesAsync().get().Title();
  return (title == L"silence" || title == L"silence.wav") &&
         s.GetTimelineProperties().EndTime().count() == 450000000;
}
double position(const Session& s) {
  auto t = s.GetTimelineProperties();
  double sec = t.Position().count() / 1e7;
  if (s.GetPlaybackInfo().PlaybackStatus() ==
      GlobalSystemMediaTransportControlsSessionPlaybackStatus::Playing)
    sec += (winrt::clock::now() - t.LastUpdatedTime()).count() / 1e7;
  return sec;
}
int main() {
  winrt::init_apartment();
  auto m = GlobalSystemMediaTransportControlsSessionManager::RequestAsync().get();
  auto run = [](const char* cmd, int step) { return controls::execute(cmd, step, false, true); };
  auto caps = run("media", 1);
  printf("Windows Player flags=%d reason=%s\n", caps.value, caps.reason.c_str());
  for (const auto& s : m.GetSessions()) {
    if (!fixture(s) || !caps.ok) continue;
    double start = position(s);
    if (start > 9 || start < 0) break;
    auto fwd = run("fwd", 12);
    Sleep(7200);
    double mid = position(s);
    if (!fixture(s)) break;
    auto back = run("back", 10);
    Sleep(7200);
    double end = position(s);
    printf("Windows Media Player %.2fs -> %.2fs -> %.2fs. fwd %s back %s\n", start, mid, end,
           fwd.reason.c_str(), back.reason.c_str());
    controls::shutdown();
    return fwd.ok && back.ok && mid > start + 17 && mid < start + 21 && end < mid - 1 &&
                   end > mid - 5
               ? 0
               : 1;
  }
  controls::shutdown();
  puts("SKIP - no matching test fixture");
  return 77;
}
