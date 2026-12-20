#pragma once
#include <windows.h>
#include <commdlg.h>
#include <shellapi.h>
#include <vector>
#include <string>
#include <algorithm>
namespace shell {
inline std::string utf(const std::wstring& w) {
  std::string s(
      WideCharToMultiByte(CP_UTF8, 0, w.data(), int(w.size()), nullptr, 0, nullptr, nullptr), 0);
  WideCharToMultiByte(CP_UTF8, 0, w.data(), int(w.size()), s.data(), int(s.size()), nullptr,
                      nullptr);
  return s;
}
inline std::wstring wide(const std::string& s) {
  std::wstring w(
      MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s.data(), int(s.size()), nullptr, 0), 0);
  MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s.data(), int(s.size()), w.data(),
                      int(w.size()));
  return w;
}
inline std::wstring image(HWND window = nullptr) {
  wchar_t path[32768]{};
  DWORD len = 32768;
  if (!window) {
    GetModuleFileNameW(nullptr, path, len);
    return path;
  }
  DWORD pid = 0;
  GetWindowThreadProcessId(window, &pid);
  HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!process) return {};
  auto ok = QueryFullProcessImageNameW(process, 0, path, &len);
  CloseHandle(process);
  return ok ? path : L"";
}
inline std::wstring runValue() { return L"\"" + image() + L"\" --background"; }
constexpr auto key = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
inline bool startup() {
  wchar_t s[32768]{};
  DWORD n = sizeof(s);
  return RegGetValueW(HKEY_CURRENT_USER, key, L"TACTORA", RRF_RT_REG_SZ, nullptr, s, &n) ==
             ERROR_SUCCESS &&
         runValue() == s;
}
inline bool startup(bool enabled) {
  if (!enabled) {
    if (startup()) RegDeleteKeyValueW(HKEY_CURRENT_USER, key, L"TACTORA");
    return !startup();
  }
  auto cmd = runValue();
  return RegSetKeyValueW(HKEY_CURRENT_USER, key, L"TACTORA", REG_SZ, cmd.c_str(),
                         DWORD((cmd.size() + 1) * 2)) == ERROR_SUCCESS &&
         startup();
}
inline std::string pick(HWND w, const std::string& kind) {
  wchar_t path[32768]{};
  OPENFILENAMEW o{};
  o.lStructSize = sizeof(o);
  o.hwndOwner = w;
  o.lpstrFile = path;
  o.nMaxFile = 32768;
  o.lpstrFilter =
      kind == "app" ? L"Windows apps (*.exe)\0*.exe\0\0" : L"TACTORA (*.json)\0*.json\0\0";
  o.lpstrDefExt = kind == "app" ? L"exe" : L"json";
  o.Flags = OFN_NOCHANGEDIR | OFN_PATHMUSTEXIST | OFN_DONTADDTORECENT |
            (kind == "save" ? OFN_OVERWRITEPROMPT : OFN_FILEMUSTEXIST);
  if (kind == "save" ? GetSaveFileNameW(&o) : GetOpenFileNameW(&o)) return utf(path);
  return {};
}
inline bool launch(std::wstring path) {
  if (path.size() < 7 || path[1] != L':' || path[2] != L'\\' ||
      _wcsicmp(path.c_str() + path.size() - 4, L".exe") || path.find(L'"') != path.npos ||
      GetDriveTypeW(path.substr(0, 3).c_str()) != DRIVE_FIXED)
    return false;
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  auto work = path.substr(0, path.rfind(L'\\'));
  if (!CreateProcessW(path.c_str(), nullptr, nullptr, nullptr, FALSE, 0, nullptr, work.c_str(), &si,
                      &pi))
    return false;
  CloseHandle(pi.hThread);
  CloseHandle(pi.hProcess);
  return true;
}
inline bool chord(const std::vector<WORD>& keys, HWND target) {
  if (!target || target != GetForegroundWindow() || keys.empty()) return false;
  for (int vk : {VK_SHIFT, VK_CONTROL, VK_MENU, VK_LWIN, VK_RWIN})
    if (GetAsyncKeyState(vk) & 0x8000) return false;
  std::vector<INPUT> seq;
  auto append = [&](WORD k, DWORD flag) {
    INPUT i{};
    i.type = INPUT_KEYBOARD;
    i.ki.wVk = k;
    i.ki.dwFlags =
        flag | ((k == VK_RIGHT || k == VK_LEFT || k == VK_LWIN) ? KEYEVENTF_EXTENDEDKEY : 0);
    seq.push_back(i);
  };
  for (auto k : keys) append(k, 0);
  for (auto i = keys.rbegin(); i != keys.rend(); ++i) append(*i, KEYEVENTF_KEYUP);
  return SendInput(UINT(seq.size()), seq.data(), sizeof(INPUT)) == seq.size();
}
inline bool run(const std::string& cmd, const std::string& arg, const std::string& target,
                HWND focus) {
  if (cmd == "lock") return LockWorkStation() != 0;
  if (cmd == "app") return launch(wide(arg));
  if (cmd == "settings" || cmd == "lighting")
    return INT_PTR(ShellExecuteW(
               nullptr, L"open",
               cmd == "lighting" ? L"ms-settings:personalization-lighting" : L"ms-settings:",
               nullptr, nullptr, SW_SHOWNORMAL)) > 32;
  wchar_t dir[MAX_PATH]{};
  if (cmd == "explorer") {
    GetWindowsDirectoryW(dir, MAX_PATH);
    return launch(std::wstring(dir) + L"\\explorer.exe");
  }
  if (cmd == "calc" || cmd == "task") {
    GetSystemDirectoryW(dir, MAX_PATH);
    return launch(std::wstring(dir) + (cmd == "calc" ? L"\\calc.exe" : L"\\Taskmgr.exe"));
  }
  if (cmd == "capture") return chord({VK_LWIN, VK_SHIFT, 'S'}, focus);
  if (cmd == "desktop") return chord({VK_LWIN, 'D'}, focus);
  if (cmd == "desk+" || cmd == "desk-")
    return chord({VK_LWIN, VK_CONTROL, WORD(cmd == "desk+" ? VK_RIGHT : VK_LEFT)}, focus);
  if (cmd == "window") return chord({VK_MENU, VK_TAB}, focus);
  if (cmd == "zoom+" || cmd == "zoom-" || cmd == "shortcut") {
    if (target.empty() || _wcsicmp(wide(target).c_str(), image(focus).c_str()) != 0) return false;
    if (cmd != "shortcut")
      return chord({VK_CONTROL, WORD(cmd == "zoom+" ? VK_OEM_PLUS : VK_OEM_MINUS)}, focus);
    if (arg.empty() || arg.size() > 4 ||
        !((arg.back() >= 'A' && arg.back() <= 'Z') || (arg.back() >= '0' && arg.back() <= '9')))
      return false;
    std::vector<WORD> k;
    if (arg.find('c') != arg.npos) k.push_back(VK_CONTROL);
    if (arg.find('a') != arg.npos) k.push_back(VK_MENU);
    if (arg.find('s') != arg.npos) k.push_back(VK_SHIFT);
    if (k.empty()) return false;
    k.push_back(WORD(arg.back()));
    return chord(k, focus);
  }
  return false;
}
}  // namespace shell
