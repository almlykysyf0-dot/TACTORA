#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
namespace edge {
using Time = uint64_t;
enum Zone { Left, Right, Top, Bottom, TL, TR, BL, BR, Center };
enum Motion {
  Up,
  Down,
  West,
  East,
  Tap,
  Twice,
  Hold,
  PinchIn,
  PinchOut,
  ScrollUp,
  ScrollDown,
  Count
};
struct Point {
  double x = 0, y = 0;
  unsigned id = 0;
};
struct Frame {
  Point p[2];
  int count = 0;
  bool safe = true;
  Time time = 0;
};
struct Binding {
  bool on = false, repeat = false;
  double gain = 1;
  int interval = 65;
  // Opposite signs of the same identifier are a reversible pair.
  int axis = 0;
  int speed = 100;
  Time delay(int ms) const { return static_cast<Time>((ms * 100 + speed / 2) / speed); }
};
struct Config {
  double width[4] = {.1, .1, .1, .1};
  double threshold = .055;
  int cooldown = 230, priority = 0;
  Binding map[8][Count]{};
  bool corner(int index) const {
    for (auto& b : map[index])
      if (b.on) return true;
    return false;
  }
};
struct Result {
  int zone = Center, motion = -1;
  double speed = 0, distance = 0;
  bool fired = false;
};
inline double dist(Point a, Point b) { return std::hypot(a.x - b.x, a.y - b.y); }
class Gesture {
  Config cfg;
  bool active = false, blocked = false;
  int vertical = Center, horizontal = Center, chosen = Center, locked = -1, fingers = 0;
  Point start{};
  double baseSpan = 0, lastAmount = 0, peak = 0;
  unsigned first = 0, second = 0;
  double turn = 0;
  Time atEnd = 0;
  bool limit = false;
  uint64_t stroke = 0;
  static double coordinate(int m, Point p) { return m <= Down ? p.y : p.x; }
  static double oriented(int m, Point p) {
    auto pos = coordinate(m, p);
    return (m == Up || m == West) ? 1 - pos : pos;
  }
  Result slide(Point p, Time t) {
    const auto& b = cfg.map[chosen][locked];
    double pos = oriented(locked, p);
    turn = std::max(turn, pos);
    int reverse = locked ^ 1;
    const auto& other = cfg.map[chosen][reverse];
    if (turn - pos >= .032 && other.on && other.repeat && other.axis == -b.axis) {
      locked = reverse;
      limit = false;
      pos = turn = oriented(locked, p);
      atEnd = 0;
      emitted = 0;
      return emit(locked, t, pos, 0);
    }
    bool end = pos >= .955 && std::abs(b.axis) <= 3;
    if (!end || turn - pos > .012)
      atEnd = 0;
    else if (!atEnd)
      atEnd = t;
    if (limit || t - emitted < b.delay(b.interval)) return {chosen, locked};
    // Auto-repeat only on fresh, safe HID reports for the same contact.
    if (atEnd && t - atEnd >= 180 && t - emitted >= b.delay(105)) {
      lastAmount = pos;
      emitted = t;
      return {chosen, locked, 0, 0, true};
    }
    if (pos - lastAmount < .034 * 100 / b.speed) return {chosen, locked};
    return emit(locked, t, pos, (pos - lastAmount) * 1000 / std::max<Time>(1, t - emitted));
  }
  Time begin = 0, previous = 0, emitted = 0, coolUntil = 0, tapTime = 0;
  int tapZone = Center;
  Point tapAt{};
  int select(double dx, double dy) const {
    if (vertical == Center) return horizontal;
    if (horizontal == Center) return vertical;
    int c = TL + (horizontal == Bottom ? 2 : 0) + (vertical == Right ? 1 : 0);
    if (cfg.corner(c)) return c;
    if (std::abs(dx) > std::abs(dy) * 1.25) return horizontal;
    if (std::abs(dy) > std::abs(dx) * 1.25) return vertical;
    return cfg.priority == 0 ? vertical : horizontal;
  }
  Result emit(int motion, Time t, double amount, double speed) {
    Result out{chosen, motion, speed, amount, false};
    if (chosen == Center || motion < 0) return out;
    const auto& b = cfg.map[chosen][motion];
    if (!b.on) return out;
    if (emitted && (!b.repeat || t - emitted < b.delay(b.interval) ||
                    std::abs(amount - lastAmount) < .023 * 100 / (b.gain * b.speed)))
      return out;
    emitted = t;
    lastAmount = amount;
    out.fired = true;
    return out;
  }

 public:
  uint64_t serial() const { return stroke; }
  void reached(uint64_t id, int axis) {
    if (id == stroke && active && !blocked && locked >= 0 && chosen < Center &&
        cfg.map[chosen][locked].axis == axis)
      limit = true;
  }
  void setup(const Config& c) {
    auto id = stroke;
    *this = Gesture();
    stroke = id + 1;
    cfg = c;
  }
  Result feed(Frame f) {
    auto t = f.time;
    if (active && (t < previous || t - previous > 300)) {
      active = false;
      blocked = true;
    }
    previous = t;
    if (!f.safe || f.count > 2) {
      blocked = true;
      active = false;
      tapTime = 0;
      return {};
    }
    if (f.count == 0) {
      Result out;
      if (active && !blocked) {
        if (fingers == 1 && locked < 0 && peak < .022 && t - begin <= 230 && chosen != Center) {
          if (cfg.map[chosen][Twice].on) {
            if (tapTime && t - tapTime <= 360 && chosen == tapZone && dist(start, tapAt) < .055) {
              out = emit(Twice, t, 0, 0);
              tapTime = 0;
            } else {
              tapTime = t;
              tapAt = start;
              tapZone = chosen;
            }
          } else
            out = emit(Tap, t, 0, 0);
        }
        if (emitted) coolUntil = t + cfg.cooldown;
      }
      active = blocked = false;
      return out;
    }
    if (blocked) return {};
    if (active && fingers == 2 && f.count == 2 && f.p[1].id == first) std::swap(f.p[0], f.p[1]);
    Point p = f.p[0];
    if (!active) {
      if (t < coolUntil) {
        blocked = true;
        return {};
      }
      vertical = p.x <= cfg.width[0] ? Left : p.x >= 1 - cfg.width[1] ? Right : Center;
      horizontal = p.y <= cfg.width[2] ? Top : p.y >= 1 - cfg.width[3] ? Bottom : Center;
      chosen = select(0, 0);
      if (chosen == Center) {
        blocked = true;
        tapTime = 0;
        return {};
      }
      active = true;
      first = p.id;
      ++stroke;
      atEnd = 0;
      limit = false;
      begin = t;
      start = p;
      locked = -1;
      peak = 0;
      emitted = 0;
      fingers = 1;
    }
    if (fingers == 1 && f.count == 2 && locked < 0 && t - begin < 180 && f.p[0].id == first) {
      fingers = 2;
      second = f.p[1].id;
      baseSpan = dist(p, f.p[1]);
      start.y = (p.y + f.p[1].y) / 2;
    }
    if (f.count != fingers || p.id != first || (fingers == 2 && second != f.p[1].id)) {
      blocked = true;
      tapTime = 0;
      return {};
    }
    if (fingers == 1 && locked >= Up && locked <= East && emitted && cfg.map[chosen][locked].axis)
      return slide(p, t);
    double dx = p.x - start.x, dy = p.y - start.y;
    double amount = std::hypot(dx, dy);
    peak = std::max(peak, amount);
    int m = locked;
    if (fingers == 2) {
      double delta = dist(p, f.p[1]) - baseSpan;
      dy = (p.y + f.p[1].y) / 2 - start.y;
      if (m < 0)
        m = std::abs(delta) > std::abs(dy) * 1.3 ? (delta < 0 ? PinchIn : PinchOut)
                                                 : (dy < 0 ? ScrollUp : ScrollDown);
      amount = m == PinchIn ? -delta : m == PinchOut ? delta : m == ScrollUp ? -dy : dy;
    } else if (locked == Hold || (locked < 0 && peak < .022 && t - begin >= 580)) {
      if (locked == Hold) return {chosen, Hold};
      locked = Hold;
      return emit(Hold, t, 0, 0);
    } else {
      if (locked < 0) {
        chosen = select(dx, dy);
        if (std::max(std::abs(dx), std::abs(dy)) < 1.45 * std::min(std::abs(dx), std::abs(dy)))
          return {chosen};
        m = std::abs(dx) > std::abs(dy) ? (dx < 0 ? West : East) : (dy < 0 ? Up : Down);
      }
      amount = m == Up ? -dy : m == Down ? dy : m == West ? -dx : dx;
    }
    const auto& b = cfg.map[chosen][m];
    double speed = amount * 1000.0 / std::max<Time>(1, t - begin);
    if (locked < 0) {
      if (amount < cfg.threshold / b.gain || t - begin < 24 || speed < .055)
        return {chosen, -1, speed, amount};
      locked = m;
      tapTime = 0;
      if (b.on && b.repeat && m <= East && b.axis != 0) {
        turn = oriented(m, p);
        atEnd = turn >= .955 ? t : 0;
        return emit(m, t, turn, speed);
      }
    }
    if (emitted && amount <= lastAmount) return {chosen, m, speed, amount};
    return emit(m, t, amount, speed);
  }
};
}  // namespace edge
