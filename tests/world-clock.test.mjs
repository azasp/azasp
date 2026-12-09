import test from "node:test";
import assert from "node:assert/strict";
import { CLOCKS, formatClock } from "../assets/js/modules/world-clock.mjs";

test("defines the five requested IANA time zones", () => {
  assert.deepEqual(CLOCKS.map(clock => clock.zone), [
    "Asia/Kolkata", "Europe/London", "America/New_York", "Etc/UTC", "Asia/Singapore"
  ]);
});

test("formats all clocks from the same instant with correct winter offsets", () => {
  const instant = new Date("2026-12-09T12:00:00.000Z");
  const expected = [
    ["Asia/Kolkata", "5:30:00", "PM"],
    ["Europe/London", "12:00:00", "PM"],
    ["America/New_York", "7:00:00", "AM"],
    ["Etc/UTC", "12:00:00", "PM"],
    ["Asia/Singapore", "8:00:00", "PM"]
  ];
  for (const [zone, time, period] of expected) {
    const actual = formatClock(instant, zone);
    assert.equal(actual.time, time, zone);
    assert.equal(actual.period.toUpperCase(), period, zone);
  }
});

test("London and New York automatically apply summer daylight saving", () => {
  const instant = new Date("2026-07-09T12:00:00.000Z");
  assert.equal(formatClock(instant, "Europe/London").time, "1:00:00");
  assert.equal(formatClock(instant, "Europe/London").zoneName, "GMT+1");
  assert.equal(formatClock(instant, "America/New_York").time, "8:00:00");
  assert.equal(formatClock(instant, "America/New_York").zoneName, "GMT-4");
});

test("UTC remains zero-offset in winter and summer", () => {
  for (const value of ["2026-01-15T00:00:00Z", "2026-07-15T00:00:00Z"]) {
    assert.equal(formatClock(new Date(value), "Etc/UTC").time, "12:00:00");
    assert.equal(formatClock(new Date(value), "Etc/UTC").period.toUpperCase(), "AM");
  }
});

test("date labels use each location's own calendar date", () => {
  const instant = new Date("2026-12-09T20:00:00.000Z");
  assert.equal(formatClock(instant, "Asia/Kolkata").dateKey, "2026-12-10");
  assert.equal(formatClock(instant, "America/New_York").dateKey, "2026-12-09");
});
