// "12" or 12 -> 12. Anything else (0, -3, 'abc', 1.5) -> null
function toPositiveInt(value) {
  if (value === null || value === undefined || value === '') {
    return null;
  }
  const number = Number(value);
  if (Number.isInteger(number) && number > 0) {
    return number;
  }
  return null;
}

// true when the value is text with something in it
function isFilled(value) {
  return typeof value === 'string' && value.trim().length > 0;
}

// true for a MongoDB id like "6b0d4c907ae6591a2edbdf57" (24 letters/numbers)
function isValidId(value) {
  return typeof value === 'string' && /^[0-9a-fA-F]{24}$/.test(value);
}

// Makes typed text safe to use inside a search pattern
function escapeRegex(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

module.exports = { toPositiveInt, isFilled, isValidId, escapeRegex };
