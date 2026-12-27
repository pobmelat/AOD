# gauOrdu

[Euskara](README.md) · [English](README-en.md) · [Castellano](README-es.md)

A nightstand clock for iPhone, built with SwiftUI. It displays the time and date in dim red on a black background, along with the local temperature and two configurable time windows:

- 02:30–04:00
- 05:30–07:00

Outside the configured time windows, the app displays a pure black screen. It prevents auto-lock while open in the foreground; iOS does not let an app turn the screen off and back on for an iPhone without an Always-On Display. When the clock is active, it can lower system brightness to the minimum and restore the previous level when you leave; the clock's red intensity has a separate control.

## Open in Xcode

1. Generate the project: `xcodegen generate`
2. Open `AOD.xcodeproj`.
3. Select your iPhone and a signing team in **Signing & Capabilities**.
4. Run the app. In **Settings > Weather and Location**, choose to use your location (permission is requested when you tap **Allow Location**) or search for a city manually. If location access was previously denied, use **Open iOS Settings**.

The project targets iOS 17 or later. The interface is available in Spanish, Basque, and English; choose one of these languages or follow the system language in the app settings. The temperature comes from Open-Meteo using approximate coordinates (rounded to two decimal places); an internet connection and either location permission or a manually selected city are required. The simulator uses the network and proxy configured in macOS.

gauOrdu's code is licensed under the [MIT License](./LICENSE). Open-Meteo weather data is subject to [CC BY 4.0](https://open-meteo.com/en/licence); the app includes attribution and a link in its settings.

## Open when the charger is connected

In **Shortcuts > Personal Automation**, create an automation for **Charger > Is Connected** and add the **Open App > gauOrdu** action. If iOS asks for confirmation, select **Run Immediately**. The automation cannot unlock your iPhone or open the app if iOS requires authentication.

With the app open, tap the black screen to change the time windows. In Settings, you can choose a digital clock, an analog clock, or both; lock the screen in landscape or enable automatic rotation; and use **Preview** to see the design outside its scheduled hours. The settings button also appears during active periods.

## Tests

`xcodebuild test -project AOD.xcodeproj -scheme AOD -destination 'platform=iOS Simulator,name=iPhone 17e'`

If that simulator is not installed, choose one available in Xcode or run `xcodebuild -showdestinations`.
