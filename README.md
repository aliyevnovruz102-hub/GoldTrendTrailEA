# GoldTrendTrailEA

Initial MetaTrader 5 Expert Advisor for testing on a demo account.

- Symbol: chart symbol by default; attach to the broker's gold symbol (for example XAUUSD or XAUUSD-ECN).
- Timeframe: M5.
- Volume: 0.01 lots.
- Entry: EMA 9/21 crossover on completed candles, confirmed by RSI 14 above/below 50.
- Initial Stop Loss: 2 × ATR(14).
- Trailing activates at 2.0 account-currency units of floating profit.
- Trailing distance: 1.00 price unit; the stop only moves in the protective direction.
- One position per symbol and magic number.
- New entries are blocked after the EA's daily net result reaches -20 account-currency units.

Important:
- 2.0 and 20.0 are account-currency values, not necessarily USD unless the account is denominated in USD.
- 1.00 is a gold price distance, not one dollar of account profit.
- Broker contract size, spread, commissions, slippage and stop restrictions affect results.
- The daily limit blocks new entries; it does not close an open trade.
- This code has not been compiled or tested in a broker terminal. Use Strategy Tester and demo only; no profit is guaranteed.
