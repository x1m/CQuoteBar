# CQuoteBar

Minimal macOS menu bar utility that shows full whole-number Bitcoin and Ethereum spot prices in the menu bar:

`₿ 98412  Ξ 2732`

It uses Kraken's public ticker API to fetch both assets in one request, without an API key:

`https://api.kraken.com/0/public/Ticker?pair=XBTUSD,ETHUSD`

Quotes are the latest trade prices on Kraken's BTC/USD and ETH/USD markets, not a multi-exchange average. The app reads the first value of each ticker's `c` array and rejects missing or invalid prices and API errors. The update time is when the response was received.

CoinGecko was replaced after its endpoint began returning HTTP 403 from this network.

## Project shape

- Native AppKit menu bar app (`NSStatusItem`)
- No Dock icon (`LSUIElement`)
- Launch-at-login toggle using `SMAppService.mainApp`
- Polls prices on a configurable interval (`15s`, `30s`, `1m`, or `5m`)

## Running it

For the built app, quit any running copy, copy `CQuoteBar.app` from the project root into `/Applications`, and open it. Enable `Launch at Login` from its menu if desired.

To run from source:

1. Open `/Users/x1m/Development/CQuoteBar/CQuoteBar.xcodeproj` in Xcode.
2. Build and run the `CQuoteBar` target.
3. The app appears in the macOS menu bar with full whole-number BTC and ETH prices.

## Running tests

Run the unit tests from Xcode, or from Terminal:

`xcodebuild -project /Users/x1m/Development/CQuoteBar/CQuoteBar.xcodeproj -scheme CQuoteBar -destination 'platform=macOS,arch=arm64' -derivedDataPath /tmp/CQuoteBarDerivedDataTests CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO test`

## Login item note

The login-item toggle uses Apple's modern ServiceManagement API. In practice, macOS handles this most reliably when the app is code signed and installed as a normal app bundle (typically in `/Applications`). Running directly from Xcode is fine for development, but login-item registration may prompt for approval or may not persist the same way as an installed build.

## Next version

The current build uses configurable polling against Kraken's REST API. A continuous WebSocket price feed is planned for a later version, likely using Coinbase Advanced Trade or Kraken.
