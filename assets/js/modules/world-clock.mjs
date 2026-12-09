export const CLOCKS = Object.freeze([
  { id: "delhi", city: "New Delhi", flag: "🇮🇳", zone: "Asia/Kolkata", primary: true },
  { id: "london", city: "London", flag: "🇬🇧", zone: "Europe/London" },
  { id: "new-york", city: "New York", flag: "🇺🇸", zone: "America/New_York" },
  { id: "utc", city: "UTC", flag: "🌐", zone: "Etc/UTC" },
  { id: "singapore", city: "Singapore", flag: "🇸🇬", zone: "Asia/Singapore" }
]);

const dateFormatters = new Map();
const timeFormatters = new Map();
const zoneFormatters = new Map();

function formatter(cache, zone, options) {
  if (!cache.has(zone)) cache.set(zone, new Intl.DateTimeFormat("en-IN", { timeZone: zone, ...options }));
  return cache.get(zone);
}

export function formatClock(date, zone) {
  const time = formatter(timeFormatters, zone, {
    hour: "numeric", minute: "2-digit", second: "2-digit", hour12: true
  }).formatToParts(date);
  const parts = Object.fromEntries(time.map(part => [part.type, part.value]));
  const dateParts = formatter(dateFormatters, zone, {
    year: "numeric", month: "2-digit", day: "2-digit"
  }).formatToParts(date);
  const dateValues = Object.fromEntries(dateParts.map(part => [part.type, part.value]));
  const dateKey = [dateValues.year, dateValues.month, dateValues.day].join("-");
  const dateLabel = formatter(dateFormatters, zone, {
    day: "numeric", month: "short", year: "numeric"
  }).format(date);
  const zoneName = formatter(zoneFormatters, zone, { timeZoneName: "short" })
    .formatToParts(date).find(part => part.type === "timeZoneName")?.value || zone;
  return {
    time: `${parts.hour}:${parts.minute}:${parts.second}`,
    period: parts.dayPeriod || "",
    dateKey,
    dateLabel,
    zoneName
  };
}

export function renderClocks(root, date = new Date()) {
  const homeDate = formatClock(date, "Asia/Kolkata").dateKey;
  for (const clock of CLOCKS) {
    const card = root.querySelector(`[data-clock="${clock.id}"]`);
    if (!card) continue;
    const value = formatClock(date, clock.zone);
    card.querySelector(".clock-time .digits").textContent = value.time;
    card.querySelector(".clock-time .period").textContent = value.period;
    card.querySelector(".zone").textContent = `${value.zoneName} · ${clock.zone}`;
    const dateNode = card.querySelector(".local-date");
    const showDate = value.dateKey !== homeDate;
    dateNode.textContent = showDate ? value.dateLabel : " ";
    dateNode.classList.toggle("empty", !showDate);
  }
}

export function buildClockCards(root) {
  root.replaceChildren();
  for (const clock of CLOCKS) {
    const card = document.createElement("article");
    card.className = `clock-card${clock.primary ? " primary" : ""}`;
    card.dataset.clock = clock.id;
    const top = document.createElement("div");
    top.className = "card-top";
    const location = document.createElement("div");
    location.className = "location";
    const flag = document.createElement("span");
    flag.className = "flag";
    flag.setAttribute("aria-hidden", "true");
    flag.textContent = clock.flag;
    const city = document.createElement("span");
    city.textContent = clock.city;
    location.append(flag, city);
    const zone = document.createElement("span");
    zone.className = "zone";
    top.append(location, zone);
    const time = document.createElement("div");
    time.className = "clock-time";
    time.setAttribute("aria-label", `${clock.city} local time`);
    const digits = document.createElement("span");
    digits.className = "digits";
    const period = document.createElement("span");
    period.className = "period";
    time.append(digits, period);
    const date = document.createElement("div");
    date.className = "local-date empty";
    card.append(top, time, date);
    root.append(card);
  }
}

export function startWorldClock(root) {
  buildClockCards(root);
  const tick = () => renderClocks(root, new Date());
  tick();
  let timer = setInterval(tick, 1000);
  const resync = () => {
    tick();
    clearInterval(timer);
    timer = setInterval(tick, 1000);
  };
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) resync();
  });
  window.addEventListener("focus", resync);
  window.addEventListener("pageshow", resync);
  return () => clearInterval(timer);
}

if (typeof document !== "undefined") {
  const root = document.getElementById("clock-grid");
  if (root) startWorldClock(root);
}
