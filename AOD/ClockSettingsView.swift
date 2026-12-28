import SwiftUI
import CoreLocation
import UIKit

struct ClockSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage("windowOneEnabled") private var windowOneEnabled = true
    @AppStorage("windowOneStart") private var windowOneStart = 150
    @AppStorage("windowOneEnd") private var windowOneEnd = 240
    @AppStorage("windowTwoEnabled") private var windowTwoEnabled = true
    @AppStorage("windowTwoStart") private var windowTwoStart = 330
    @AppStorage("windowTwoEnd") private var windowTwoEnd = 420
    @AppStorage("clockStyle") private var clockStyleRawValue = ClockStyle.digital.rawValue
    @AppStorage("autoRotation") private var autoRotation = false
    @AppStorage("appLanguage") private var appLanguage = "system"
    @AppStorage("dimSystemBrightness") private var dimSystemBrightness = true
    @AppStorage("redIntensity") private var redIntensity = 0.55
    @AppStorage("gauOrdu.shortcutNames") private var shortcutNamesText = ""
    @AppStorage("gauOrdu.sleepShortcut") private var sleepShortcutName = ""
    @AppStorage("gauOrdu.homeShortcut") private var homeShortcutName = ""
    @ObservedObject var weather: WeatherViewModel
    let onPreview: () -> Void
    @State private var cityQuery = ""

    private let accent = Color(red: 0.62, green: 0.08, blue: 0.055)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(AODLocalization.string("settings.title"))
                        .font(.system(size: 25, weight: .medium, design: .rounded))
                        .foregroundStyle(accent)

                    Spacer()

                    Button {
                        onPreview()
                    } label: {
                        Label(AODLocalization.string("settings.preview"), systemImage: "eye")
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(accent)

                    Button(AODLocalization.string("settings.done")) {
                        dismiss()
                    }
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(accent)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(AODLocalization.string("language.title"))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.72))

                    Picker(AODLocalization.string("language.title"), selection: $appLanguage) {
                        Text(AODLocalization.string("language.system")).tag("system")
                        Text(AODLocalization.string("language.spanish")).tag("es")
                        Text(AODLocalization.string("language.basque")).tag("eu")
                        Text(AODLocalization.string("language.english")).tag("en")
                    }
                    .pickerStyle(.segmented)
                    .tint(accent)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(AODLocalization.string("settings.clockStyle"))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.72))

                    Picker(AODLocalization.string("settings.clockStyle"), selection: $clockStyleRawValue) {
                        ForEach(ClockStyle.allCases) { style in
                            Text(style.title).tag(style.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .tint(accent)
                }

                focusSettings

                Text(AODLocalization.string("settings.previewHelp"))
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white.opacity(0.54))

                VStack(alignment: .leading, spacing: 8) {
                    Toggle(
                        AODLocalization.string("brightness.systemMinimum"),
                        isOn: $dimSystemBrightness
                    )
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .tint(accent)

                    Text(AODLocalization.string("brightness.systemHelp"))
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.45))

                    HStack {
                        Text(AODLocalization.string("brightness.redIntensity"))
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.72))
                        Spacer()
                        Text("\(Int(redIntensity * 100))%")
                            .font(.system(size: 14, design: .rounded).monospacedDigit())
                            .foregroundStyle(accent)
                    }

                    Slider(value: $redIntensity, in: 0.08...1)
                        .tint(accent)

                    Text(AODLocalization.string("brightness.redHelp"))
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.45))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(AODLocalization.string("orientation.title"))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.72))

                    Picker(
                        AODLocalization.string("orientation.title"),
                        selection: Binding(
                            get: { autoRotation },
                            set: { value in
                                autoRotation = value
                                OrientationController.setAutomaticRotation(value)
                            }
                        )
                    ) {
                        Text(AODLocalization.string("orientation.landscape")).tag(false)
                        Text(AODLocalization.string("orientation.automatic")).tag(true)
                    }
                    .pickerStyle(.segmented)
                    .tint(accent)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(AODLocalization.string("weather.title"))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.72))

                    Picker(
                        AODLocalization.string("weather.locationMode"),
                        selection: Binding(
                            get: { weather.usesManualLocation },
                            set: { weather.setUsesManualLocation($0) }
                        )
                    ) {
                        Text(AODLocalization.string("weather.myLocation")).tag(false)
                        Text(AODLocalization.string("weather.chooseCity")).tag(true)
                    }
                    .pickerStyle(.segmented)
                    .tint(accent)

                    Text(temperatureStatus)
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(.white.opacity(0.58))

                    if weather.usesManualLocation, let selectedCity = weather.selectedCity {
                        Text(selectedCity.displayName)
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(.white.opacity(0.46))
                    }

                    if weather.usesManualLocation {
                        citySearchControls
                    } else {
                        locationPermissionControl
                    }

                    Text(
                        AODLocalization.string(
                            weather.usesManualLocation ? "weather.manualPrivacyNote" : "weather.privacyNote"
                        )
                    )
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.42))
                }

                ScheduleIntervalEditor(
                    title: AODLocalization.string("schedule.first"),
                    isEnabled: $windowOneEnabled,
                    startMinute: $windowOneStart,
                    endMinute: $windowOneEnd
                )

                ScheduleIntervalEditor(
                    title: AODLocalization.string("schedule.second"),
                    isEnabled: $windowTwoEnabled,
                    startMinute: $windowTwoStart,
                    endMinute: $windowTwoEnd
                )

                Divider()
                    .overlay(accent.opacity(0.25))

                Text(AODLocalization.string("settings.scheduleHelp"))
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))

                Text(AODLocalization.string("settings.brightnessHelp"))
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))

                Text(AODLocalization.string("weather.providerHelp"))
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white.opacity(0.46))

                if let attributionURL = URL(string: "https://open-meteo.com/en/licence") {
                    Link(AODLocalization.string("weather.attribution"), destination: attributionURL)
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(accent)
                }
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 22)
            .frame(maxWidth: 720, minHeight: 300, alignment: .center)
        }
        .background(.black)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
        .onAppear {
            cityQuery = weather.selectedCity?.name ?? ""
        }
    }

    private var focusSettings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AODLocalization.string("focus.title"))
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.72))

            FocusModeRow(
                symbol: "moon.zzz.fill",
                title: AODLocalization.string("focus.sleep"),
                detail: AODLocalization.string("focus.onOpen"),
                color: accent
            )
            FocusModeRow(
                symbol: "house.fill",
                title: AODLocalization.string("focus.home"),
                detail: AODLocalization.string("focus.onClose"),
                color: accent
            )

            Text(AODLocalization.string("focus.automationHelp"))
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(.white.opacity(0.48))

            shortcutSelector(
                title: AODLocalization.string("focus.sleepShortcut"),
                selection: $sleepShortcutName
            )
            shortcutSelector(
                title: AODLocalization.string("focus.homeShortcut"),
                selection: $homeShortcutName
            )

            Text(AODLocalization.string("focus.shortcutTestHelp"))
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(.white.opacity(0.48))

            if shortcutNames.isEmpty {
                Text(AODLocalization.string("focus.shortcutListHelp"))
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
            }

            if let shortcutsURL = URL(string: "shortcuts://") {
                Link(destination: shortcutsURL) {
                    Label(AODLocalization.string("focus.openShortcuts"), systemImage: "arrow.up.forward.app")
                }
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(accent)
            }
        }
    }

    private var shortcutNames: [String] {
        ShortcutNameList.parse(shortcutNamesText)
    }

    private func shortcutSelector(title: String, selection: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.72))

            Picker(title, selection: selection) {
                Text(AODLocalization.string("focus.shortcutSelect")).tag("")
                if !selection.wrappedValue.isEmpty,
                   !shortcutNames.contains(selection.wrappedValue) {
                    Text(
                        String(
                            format: AODLocalization.string("focus.shortcutNotListed"),
                            locale: AODLocalization.locale,
                            arguments: [selection.wrappedValue]
                        )
                    )
                        .tag(selection.wrappedValue)
                }
                ForEach(shortcutNames, id: \.self) { name in
                    Text(name).tag(name)
                }
            }
            .pickerStyle(.menu)
            .tint(accent)

            TextField(AODLocalization.string("focus.shortcutNamePlaceholder"), text: selection)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if let shortcutURL = shortcutURL(for: selection.wrappedValue) {
                Link(destination: shortcutURL) {
                    Label(AODLocalization.string("focus.testShortcut"), systemImage: "play.fill")
                }
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(accent)
            }
        }
    }

    private func shortcutURL(for name: String) -> URL? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        var components = URLComponents()
        components.scheme = "shortcuts"
        components.host = "run-shortcut"
        components.queryItems = [URLQueryItem(name: "name", value: name)]
        return components.url
    }

    private var temperatureStatus: String {
        guard let temperature = weather.temperatureCelsius else { return weather.localizedMessage }
        return String(
            format: AODLocalization.string("weather.currentTemperature"),
            locale: AODLocalization.locale,
            arguments: [temperature]
        )
    }

    private var citySearchControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                TextField(AODLocalization.string("weather.cityPlaceholder"), text: $cityQuery)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit(searchCities)

                Button(action: searchCities) {
                    if weather.isSearchingCities {
                        ProgressView()
                            .tint(accent)
                    } else {
                        Text(AODLocalization.string("weather.search"))
                    }
                }
                .buttonStyle(.bordered)
                .tint(accent)
                .disabled(weather.isSearchingCities)
            }

            ForEach(weather.cityResults) { city in
                Button {
                    weather.selectCity(city)
                    cityQuery = city.name
                } label: {
                    HStack {
                        Text(city.displayName)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        if weather.selectedCity?.id == city.id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(accent)
                        }
                    }
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func searchCities() {
        Task {
            await weather.searchCities(matching: cityQuery)
        }
    }

    @ViewBuilder
    private var locationPermissionControl: some View {
        switch weather.authorizationStatus {
        case .notDetermined:
            Button {
                weather.requestPermission()
            } label: {
                Label(AODLocalization.string("weather.allowLocation"), systemImage: "location")
            }
            .buttonStyle(.bordered)
            .tint(accent)
        case .denied:
            Button(action: openAppSettings) {
                Label(AODLocalization.string("weather.openSystemSettings"), systemImage: "gear")
            }
            .buttonStyle(.bordered)
            .tint(accent)
        case .restricted:
            Label(AODLocalization.string("weather.locationRestricted"), systemImage: "location.slash")
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        case .authorizedAlways, .authorizedWhenInUse:
            Button {
                weather.refresh()
            } label: {
                Label(AODLocalization.string("weather.refresh"), systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .tint(accent)
        @unknown default:
            Text(AODLocalization.string("weather.locationUnknown"))
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

private struct FocusModeRow: View {
    let symbol: String
    let title: String
    let detail: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                Text(detail)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
            }
            Spacer(minLength: 0)
        }
    }
}

private struct ScheduleIntervalEditor: View {
    let title: String
    @Binding var isEnabled: Bool
    @Binding var startMinute: Int
    @Binding var endMinute: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Toggle(title, isOn: $isEnabled)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                        .tint(Color(red: 0.62, green: 0.08, blue: 0.055))

            HStack(spacing: 12) {
                timePicker(label: AODLocalization.string("schedule.start"), minute: $startMinute)
                Spacer()
                timePicker(label: AODLocalization.string("schedule.end"), minute: $endMinute)
            }
            .disabled(!isEnabled)
            .opacity(isEnabled ? 1 : 0.45)
        }
    }

    private func timePicker(label: String, minute: Binding<Int>) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(.white.opacity(0.58))

            DatePicker(
                label,
                selection: timeBinding(for: minute),
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()
            .datePickerStyle(.compact)
            .tint(Color(red: 0.72, green: 0.2, blue: 0.16))
        }
    }

    private func timeBinding(for minute: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                let value = min(max(minute.wrappedValue, 0), 1_439)
                return Calendar.current.date(
                    bySettingHour: value / 60,
                    minute: value % 60,
                    second: 0,
                    of: .now
                ) ?? .now
            },
            set: { date in
                let components = Calendar.current.dateComponents([.hour, .minute], from: date)
                minute.wrappedValue = (components.hour ?? 0) * 60 + (components.minute ?? 0)
            }
        )
    }
}
