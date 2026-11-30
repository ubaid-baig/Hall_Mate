// 300000 -> "Rs 3,00,000" (Pakistani style, same as AppFormat.rupees in Flutter)
function rupees(amount) {
  return 'Rs ' + Number(amount).toLocaleString('en-IN');
}

// The advance is 25% of the price, without decimals (Dart: amount ~/ 4)
function advanceOf(amount) {
  return Math.floor(amount / 4);
}

// What is left to pay at the venue
function balanceOf(amount) {
  return amount - advanceOf(amount);
}

module.exports = { rupees, advanceOf, balanceOf };
