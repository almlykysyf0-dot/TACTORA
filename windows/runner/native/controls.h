#pragma once
#include <windows.h>
#include <string>
namespace controls {
struct Status {
  bool ok = false;
  int value = -1;
  std::string reason = "unavailable";
};
Status execute(const std::string& action, int step, bool ddc = false, bool windowsPlayer = false);
void shutdown();
}  // namespace controls
