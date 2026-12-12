<p align="center">
  <img src="assets/banner.svg" alt="News Filter Forex Factory" width="100%">
</p>

# News Filter Forex Factory

A MQL5 library that blocks trading during high-impact Forex Factory news events. Designed for use with prop firm EAs (FTMO, FundingPips, etc.) and any custom MT5 strategy.

<p align="center">
  <img src="assets/how-it-works.svg" alt="Timeline: trading pauses for 5 minutes either side of each high-impact news event" width="100%">
</p>

---

## Features

- Downloads the weekly Forex Factory calendar automatically via API
- Caches results per day (one download per session)
- Blocks entries within a configurable time window around each event (default ±5 min)
- Detects broker GMT offset automatically
- Supports all major pairs and Gold (XAUUSD)
- Zero dependencies besides JAson.mqh (standard MQL5 community library)
- Works as a drop-in `#include` — no modification to your EA required beyond a few lines

---

## Requirements

|               |                                                                       |
| ------------- | --------------------------------------------------------------------- |
| Platform      | MetaTrader 5                                                          |
| JSON parser   | [JAson.mqh](https://www.mql5.com/en/code/13663)                       |
| WebRequest    | Enabled in MT5 → Tools → Options → Expert Advisors                    |
| URL whitelist | `https://nfs.faireconomy.media` must be added to the allowed URL list |

---

## Installation

1. Download or clone this repository.

2. Copy the `MQL5/` folder contents into your terminal's data directory:

   ```
   %AppData%\MetaQuotes\Terminal\<id>\MQL5\
   ```

   Or via **File → Open Data Folder** inside MT5.

3. Download [JAson.mqh](https://www.mql5.com/en/code/13663) and place it in:

   ```
   MQL5/Include/JAson.mqh
   ```

4. In MT5 go to **Tools → Options → Expert Advisors** and:
   - Check **Allow WebRequest for listed URL**
   - Add `https://nfs.faireconomy.media`

5. Compile your EA — no errors should appear.

---

## Quick Start

```mql5
#include <NewsFilter/NewsFilter.mqh>

CNewsFilter g_news;

int OnInit()
{
   g_news.Init(_Symbol, 300, true, 2);  // symbol, buffer secs, auto GMT, fallback GMT
   return INIT_SUCCEEDED;
}

void OnTick()
{
   g_news.Update();  // downloads once per day, cached afterwards

   string reason;
   if(g_news.IsBlocked(reason))
   {
      // skip trading during news window
      return;
   }

   // your strategy here
}
```

---

## API Reference

### `CNewsFilter`

| Method                                         | Description                                                            |
| ---------------------------------------------- | ---------------------------------------------------------------------- |
| `Init(symbol, bufferSecs, autoGMT, gmtOffset)` | Initialize the filter for a symbol                                     |
| `Update()`                                     | Download / load today's news (call on every tick or once per bar)      |
| `IsBlocked(comment)`                           | Returns `true` if current time is inside a news window; sets `comment` |
| `IsBlocked()`                                  | Same, without comment output                                           |
| `Count()`                                      | Number of high-impact events found today for this symbol               |
| `BrokerGMT()`                                  | Detected broker GMT offset                                             |
| `Status()`                                     | Last download status (`Downloaded`, `Cached`, `HTTP <code>`)           |
| `InfoLine()`                                   | Human-readable one-liner for chart comments                            |
| `GetEvent(index, evt)`                         | Access individual `SNewsEvent` by index                                |

### `SNewsEvent`

```mql5
struct SNewsEvent
{
   datetime time;      // broker local time of event
   string   currency;  // e.g. "USD", "EUR"
   string   title;     // e.g. "Non-Farm Payrolls"
};
```

---

## Parameters

| Parameter    | Default | Description                                         |
| ------------ | ------- | --------------------------------------------------- |
| `bufferSecs` | `300`   | Seconds before and after the event to block trading |
| `autoGMT`    | `true`  | Auto-detect broker GMT offset                       |
| `gmtOffset`  | `2`     | Fallback GMT if auto-detection fails                |

---

## Project Structure

```
MQL5/
├── Include/
│   └── NewsFilter/
│       └── NewsFilter.mqh      ← main library (include this in your EA)
├── Experts/
│   └── NewsFilter_Demo.mq5    ← demo EA (attach to chart to test)
└── Scripts/
    └── NewsFilter_Test.mq5    ← script to verify download & GMT
```

---

## Supported Symbols

Any 6-character currency pair (e.g. `EURUSD`, `GBPJPY`, `AUDUSD`).

Gold (`XAUUSD`) automatically includes USD, EUR, and GBP events.

---

## License

MIT — free to use in personal and commercial EAs. See [LICENSE](LICENSE).

---

## Author

Sergio Meneguzzo — [sergiomeneguzzo.dev@gmail.com](mailto:sergiomeneguzzo.dev@gmail.com)
