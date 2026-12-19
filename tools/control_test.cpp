#include "../windows/runner/native/controls.h"
#include <roapi.h>
#include <iostream>
#include <cmath>
using namespace controls;
int main(int argc, char** argv) {
  if (FAILED(RoInitialize(RO_INIT_MULTITHREADED))) return 2;
  int failures = 0;
  for (std::string a : {"audio", "screen", "keys", "media"}) {
    auto first = execute(a, 1);
    std::cout << a << " " << first.reason << " read=" << first.value << std::endl;
    if (!first.ok || a == "media" || argc < 2 || std::string(argv[1]) != "--roundtrip") continue;
    std::string prefix = a == "audio" ? "vol" : a == "screen" ? "light" : "key";
    auto change = [&](int step) {
      return execute(prefix + (step > 0 ? "+" : "-"), std::abs(step));
    };
    int delta = first.value > 95 ? -2 : 2;
    auto changed = change(delta);
    Sleep(180);
    auto read = execute(a, 1);
    if (read.ok && read.value != first.value && std::abs(read.value - first.value) <= 5)
      change(first.value - read.value);
    Sleep(180);
    auto restored = execute(a, 1);
    std::cout << "write=" << changed.value << " readback=" << read.value
              << " restore=" << restored.value << std::endl;
    if (!changed.ok || read.value == first.value || restored.value != first.value) failures++;
  }
  shutdown();
  RoUninitialize();
  return failures;
}
