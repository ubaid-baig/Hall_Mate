const DAY_NAMES = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const MONTH_NAMES = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

function pad(number) {
  return String(number).padStart(2, '0');
}

// A JavaScript date -> "2026-12-19"
function toDateString(date) {
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
}

// "2026-12-19" -> a JavaScript date at 00:00
function fromDateString(value) {
  const [year, month, day] = value.split('-').map(Number);
  return new Date(year, month - 1, day);
}

function today() {
  return toDateString(new Date());
}

// A date [days] after today (a minus number = before today)
function daysFromToday(days) {
  const date = new Date();
  date.setDate(date.getDate() + days);
  return toDateString(date);
}

// The same, with a time of day (used by the demo data)
function dateTimeFromToday(days, hour, minute) {
  const date = new Date();
  date.setDate(date.getDate() + days);
  date.setHours(hour, minute, 0, 0);
  return date;
}

function isValidDate(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return false;
  }
  const [year, month, day] = value.split('-').map(Number);
  const date = new Date(year, month - 1, day);
  return date.getFullYear() === year && date.getMonth() === month - 1 && date.getDate() === day;
}

// "2026-12-19" -> "Sat 19 Dec" (same as AppFormat.shortDate in Flutter)
function shortDate(value) {
  const date = fromDateString(value);
  return `${DAY_NAMES[date.getDay()]} ${date.getDate()} ${MONTH_NAMES[date.getMonth()]}`;
}

// "2026-12-19" -> "Dec 2026"
function monthYear(value) {
  const date = fromDateString(value);
  return `${MONTH_NAMES[date.getMonth()]} ${date.getFullYear()}`;
}

module.exports = {
  today,
  daysFromToday,
  dateTimeFromToday,
  isValidDate,
  shortDate,
  monthYear,
};
