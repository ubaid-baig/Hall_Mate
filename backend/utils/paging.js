const { toPositiveInt } = require('./validators');

// ?page=2&limit=10  ->  skip the first 10, take the next 10
// No page sent = page 1. No limit sent = 50 (and never more than 50).
function readPage(query) {
  const page = toPositiveInt(query.page) || 1;
  const limit = Math.min(toPositiveInt(query.limit) || 50, 50);
  return { page: page, limit: limit, skip: (page - 1) * limit };
}

// The "meta" part of every list answer.
// hasNext = true means the app can ask for the next page.
function pageMeta(page, limit, total) {
  return {
    page: page,
    limit: limit,
    total: total,
    hasNext: page * limit < total,
  };
}

module.exports = { readPage, pageMeta };
