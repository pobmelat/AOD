# gauOrdu

[Euskara](README.md) · [English](README-en.md) · [Castellano](README-es.md)

<p align="center"><img src="AOD/Assets.xcassets/AppIcon.appiconset/gauOrduIcon.png" alt="gauOrdu logo" width="160"></p>

A nightstand clock for iPhone, built with SwiftUI. It displays the time and date in dim red on a black background, along with the local temperature and two configurable time windows:

In landscape, it places the analog clock, digital clock, or both on the left, and the current temperature plus today's 08:00 and 16:00 forecasts on the right when data is available.

- 02:30–04:00
- 05:30–07:00

gauOrdu opens to Settings; **Eginda** closes them. Outside the configured hours, the clock view is black; tap it to open Settings, or use **Preview** to show the clock outside its schedule. The app prevents auto-lock while active in the foreground; iOS does not let an app turn the screen off and back on for an iPhone without an Always-On Display. When enabled, system brightness is minimum on the clock screen and temporarily 10% in Settings; the previous level is restored when the app moves to the background. The clock's red intensity has a separate control.

## Open in Xcode

1. Generate the project: `xcodegen generate`
2. Open `AOD.xcodeproj`.
3. Select your iPhone and a signing team in **Signing & Capabilities**.
4. Run the app. In **Settings > Weather and Location**, choose to use your location (permission is requested when you tap **Allow Location**) or search for a city manually. If location access was previously denied, use **Open iOS Settings**.

The project targets iOS 17 or later. The interface is available in Spanish, Basque, and English; choose one of these languages or follow the system language in the app settings. The temperature comes from Open-Meteo using approximate coordinates (rounded to two decimal places); an internet connection and either location permission or a manually selected city are required. The simulator uses the network and proxy configured in macOS.

gauOrdu's code is licensed under the [MIT License](./LICENSE). Open-Meteo weather data is subject to [CC BY 4.0](https://open-meteo.com/en/licence); the app includes attribution and a link in its settings.

## Optional: open when the charger is connected

gauOrdu does not detect charger connection or launch itself. If you want this behavior, configure a Personal Automation on the iPhone in **Shortcuts > Automation > Charger > Is Connected**, then add **Open App > gauOrdu**. Choose **Run Immediately** if that option is available. iOS may defer opening the app until you unlock the device; the automation cannot unlock your iPhone.

With the app open, tap the black screen to change the time windows. In Settings, you can choose a digital clock, an analog clock, or both; lock the screen in landscape or enable automatic rotation; and use **Preview** to see the design outside its scheduled hours. The settings button also appears during active periods.

## Focus automations

gauOrdu opens to Settings; tap **Eginda** to return to the clock. **Eginda** does not change Focus. iOS doesn't let the app change Focus directly: to enable Sleep, create a Personal Automation under **Shortcuts > Automation**, with the App trigger for gauOrdu opening and the action **Set Focus: Sleep**. Optionally create another for gauOrdu closing and **Set Focus: Etxea/Home**. Choose **Run Immediately**. Automations must be configured on each device; the app cannot create them.

To populate the shortcut pickers on a device, run a helper shortcut there: **Get Shortcuts → Combine Text (New Lines) → gauOrdu: Actualizar lista de atajos de gauOrdu**, passing the text containing the names. The list is stored only on that device. Manually testing a shortcut opens Shortcuts; it does not create an automation and may send gauOrdu to the background.

## Tests

`xcodebuild test -project AOD.xcodeproj -scheme AOD -destination 'platform=iOS Simulator,name=iPhone 17e'`

If that simulator is not installed, choose one available in Xcode or run `xcodebuild -showdestinations`.
