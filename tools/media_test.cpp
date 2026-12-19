#include "../windows/runner/native/controls.h"
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Media.Control.h>
#include <winrt/Windows.Media.Playback.h>
#include <winrt/Windows.Media.Core.h>
#include <winrt/Windows.Media.h>
#include <winrt/Windows.Storage.h>
#include <cstdio>
#include <filesystem>
using namespace winrt::Windows::Media;
int wmain(int argc, wchar_t** argv) {
  if (argc != 2) return 2;
  winrt::init_apartment();
  try {
    auto sessions = Control::GlobalSystemMediaTransportControlsSessionManager::RequestAsync().get();
    if (sessions.GetCurrentSession()) {
      puts("SKIP: existing media session");
      return 77;
    }
    Playback::MediaPlayer player;
    player.IsMuted(true);
    auto file = winrt::Windows::Storage::StorageFile::GetFileFromPathAsync(
                    std::filesystem::absolute(argv[1]).wstring())
                    .get();
    player.Source(Core::MediaSource::CreateFromStorageFile(file));
    player.Play();
    Sleep(1900);
    auto s = sessions.GetCurrentSession();
    if (!s) {
      puts("SKIP: no session");
      player.Close();
      return 77;
    }
    printf("Player source %ls\n", s.SourceAppUserModelId().c_str());
    auto session = player.PlaybackSession();
    auto time = [&] { return session.Position().count() / 1e7; };
    auto id = std::wstring(s.SourceAppUserModelId().c_str());
    if (id.find(L"TactoraMediaCheck") == std::wstring::npos || sessions.GetSessions().Size() != 1) {
      player.Close();
      return 77;
    }
    auto start = time();
    printf("Capabilities %d\n", controls::execute("media", 1).value);
    auto fwd = controls::execute("fwd", 5);
    Sleep(500);
    auto pos = time();
    auto back = controls::execute("back", 3);
    Sleep(500);
    auto end = time();
    auto pause = controls::execute("play", 1);
    Sleep(500);
    bool paused = session.PlaybackState() == Playback::MediaPlaybackState::Paused;
    auto resume = controls::execute("play", 1);
    Sleep(500);
    bool playing = session.PlaybackState() == Playback::MediaPlaybackState::Playing;
    printf("seek %.2f -> %.2f -> %.2f, fwd=%d back=%d pause=%d resume=%d\n", start, pos, end,
           fwd.ok, back.ok, pause.ok && paused, resume.ok && playing);
    player.Close();
    controls::shutdown();
    return (fwd.ok && back.ok && pos > start + 4 && end < pos - 1.9 && end > pos - 3.2 &&
            pause.ok && paused && resume.ok && playing)
               ? 0
               : 1;
  } catch (winrt::hresult_error const& e) {
    printf("Error %ls\n", e.message().c_str());
    return 3;
  }
}
