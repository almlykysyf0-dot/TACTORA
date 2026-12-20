#include "../windows/runner/core/gesture.h"
#include <cstdio>
#include <chrono>
#include <cstdlib>
using namespace edge;
#define CHECK(expr)                       \
  do {                                    \
    if (!(expr)) {                        \
      printf("FAIL line %d\n", __LINE__); \
      return 1;                           \
    }                                     \
    tests++;                              \
  } while (0)
Frame one(double x, double y, Time t) { return {{{x, y, 7}, {0, 0, 0}}, 1, true, t}; }
Frame two(double x, double y, double x2, double y2, Time t) {
  return {{{x, y, 7}, {x2, y2, 9}}, 2, true, t};
}
Frame lift(Time t) {
  Frame f{};
  f.time = t;
  return f;
}
int main() {
  int tests = 0;
  Gesture g;
  Config cfg;
  for (int z = 0; z < 4; ++z)
    for (auto& m : cfg.map[z]) m = {true, true, 1, 60};
  auto swipe = [&](double x, double y, double dx, double dy) {
    g.setup(cfg);
    g.feed(one(x, y, 1000));
    return g.feed(one(x + dx, y + dy, 1100));
  };
  auto a = swipe(.95, .5, 0, -.2);
  CHECK(a.fired && a.motion == Up && a.zone == Right);
  CHECK(!g.feed(one(.95, .2, 1120)).fired);
  CHECK(g.feed(one(.95, .12, 1180)).fired);
  CHECK(!g.feed(one(.95, .7, 1250)).fired);
  g.feed(lift(1300));
  g.feed(one(.95, .4, 1340));
  CHECK(!g.feed(one(.95, .7, 1450)).fired);
  CHECK(swipe(.04, .4, 0, .2).motion == Down);
  CHECK(swipe(.5, .08, .19, 0).zone == Top);
  CHECK(swipe(.55, .96, -.15, 0).motion == West);
  CHECK(!swipe(.5, .5, .45, 0).fired);
  CHECK(!swipe(.97, .3, 0, .01).fired);
  CHECK(!swipe(.03, .05, .2, .2).fired);
  CHECK(swipe(.03, .05, .21, 0).zone == Top);
  CHECK(swipe(.03, .05, 0, .18).zone == Left);
  cfg.map[TL][East].on = true;
  CHECK(swipe(.03, .05, .21, 0).zone == TL);
  g.setup(cfg);
  auto palm = one(.97, .45, 500);
  palm.safe = false;
  g.feed(palm);
  CHECK(!g.feed(one(.97, .75, 600)).fired);
  g.setup(cfg);
  g.feed(one(.97, .45, 500));
  g.feed(one(.97, .45, 690));
  g.feed(one(.97, .45, 910));
  CHECK(g.feed(one(.97, .45, 1090)).motion == Hold);
  g.setup(cfg);
  g.feed(one(.04, .45, 500));
  CHECK(!g.feed(lift(560)).fired);
  g.feed(one(.04, .45, 640));
  CHECK(g.feed(lift(710)).motion == Twice);
  cfg.map[Left][Twice].on = false;
  g.setup(cfg);
  g.feed(one(.04, .45, 500));
  CHECK(g.feed(lift(560)).motion == Tap);
  g.setup(cfg);
  g.feed(two(.04, .2, .14, .2, 700));
  CHECK(g.feed(two(.04, .2, .35, .2, 800)).motion == PinchOut);
  g.setup(cfg);
  g.feed(two(.04, .2, .14, .2, 700));
  CHECK(g.feed(two(.04, .4, .14, .4, 800)).motion == ScrollDown);
  g.setup(cfg);
  g.feed(one(.04, .45, 500));
  CHECK(!g.feed(two(.04, .2, .14, .2, 800)).fired);
  cfg.map[Right][Up].axis = 1;
  cfg.map[Right][Down].axis = -1;
  CHECK(swipe(.95, .65, 0, -.18).fired);
  CHECK(!g.feed(one(.95, .48, 1170)).fired);
  auto back = g.feed(one(.95, .52, 1190));
  CHECK(back.fired && back.motion == Down);
  auto reverse = g.feed(one(.95, .47, 1250));
  CHECK(reverse.fired && reverse.motion == Up);
  CHECK(g.feed(one(.95, .02, 1330)).fired);
  CHECK(!g.feed(one(.95, .02, 1430)).fired);
  CHECK(g.feed(one(.95, .02, 1540)).fired);
  CHECK(g.feed(one(.95, .02, 1660)).fired);
  g.reached(g.serial(), 1);
  CHECK(!g.feed(one(.95, .02, 1790)).fired);
  auto lower = g.feed(one(.95, .09, 1850));
  CHECK(lower.fired && lower.motion == Down);
  CHECK(g.feed(one(.95, .98, 1910)).fired);
  CHECK(g.feed(one(.95, .98, 2120)).fired);
  auto previous = g.serial();
  CHECK(!g.feed(lift(2140)).fired);
  CHECK(swipe(.95, .4, 0, -.38).fired);
  g.reached(previous, 1);
  CHECK(g.feed(one(.95, .02, 1320)).fired);
  CHECK(!g.feed(one(.95, .02, 1740)).fired);
  CHECK(swipe(.95, .4, 0, -.38).fired);
  CHECK(!g.feed(two(.95, .02, .96, .02, 1300)).fired);
  cfg.map[Right][Down].axis = -2;
  CHECK(swipe(.95, .6, 0, -.15).fired);
  CHECK(!g.feed(one(.95, .68, 1210)).fired);
  cfg.map[Bottom][East].axis = 4;
  cfg.map[Bottom][West].axis = -4;
  CHECK(swipe(.5, .96, .18, 0).fired);
  CHECK(g.feed(one(.62, .96, 1200)).motion == West);
  CHECK(g.feed(one(.01, .96, 1300)).fired);
  CHECK(!g.feed(one(.01, .96, 1500)).fired);
  cfg.map[Right][Up].speed = 50;
  CHECK(swipe(.95, .6, 0, -.1).fired);
  CHECK(!g.feed(one(.95, .4, 1180)).fired);
  CHECK(g.feed(one(.95, .4, 1240)).fired);
  CHECK(g.feed(one(.95, .01, 1400)).fired);
  CHECK(!g.feed(one(.95, .01, 1590)).fired);
  CHECK(g.feed(one(.95, .01, 1620)).fired);
  cfg.map[Right][Up].speed = 200;
  CHECK(swipe(.95, .6, 0, -.1).fired);
  CHECK(g.feed(one(.95, .48, 1135)).fired);
  CHECK(g.feed(one(.95, .01, 1200)).fired);
  CHECK(g.feed(one(.95, .01, 1390)).fired);
  CHECK(g.feed(one(.95, .01, 1450)).fired);
  cfg.map[Right][Up].speed = 100;
  auto start = std::chrono::steady_clock::now();
  int issued = 0;
  g.setup(cfg);
  for (unsigned i = 0; i < 500000; i++) {
    Time t = 2000 + i * 1000ull;
    g.feed(one(.95, .65, t));
    issued += g.feed(one(.95, .5, t + 85)).fired;
    g.feed(lift(t + 125));
  }
  CHECK(issued == 500000);
  printf("checks=%d frames=1500000 elapsed_us=%lld\n", tests,
         std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now() -
                                                               start)
             .count());
}
