// The day count and the grid. No QML in here, so node can test it.

// Counted in UTC, where every day has 24 hours.
function count(date) {
  var year = date.getFullYear(), start = Date.UTC(year, 0, 1)
  return { year: year, day: (Date.UTC(year, date.getMonth(), date.getDate()) - start) / 864e5 + 1, days: (Date.UTC(year + 1, 0, 1) - start) / 864e5 }
}

// Dots are 0.6 of the pitch, so the grid ends at a dot and not at a gap.
// With a height, the fewest columns that fit in it, which makes the largest dots. Without, about the wanted pitch.
function grid(days, width, height, wanted) {
  var at = columns => ({ columns: columns, pitch: width / (columns - 0.4), height: (Math.ceil(days / columns) - 0.4) * width / (columns - 0.4) })
  if (!(height > 0)) return at(Math.max(1, Math.min(days, Math.round(width / wanted))))
  var columns = 1
  while (columns < days && at(columns).height > height) columns++
  return at(columns)
}

if (typeof module !== "undefined") module.exports = { count, grid }
