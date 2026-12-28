import SwiftUI
import UIKit

enum ClockStyle: String, CaseIterable, Identifiable {
    case digital
    case analog
    case both

    var id: String { rawValue }

    var title: String {
        switch self {
        case .digital: AODLocalization.string("clockStyle.digital")
        case .analog: AODLocalization.string("clockStyle.analog")
        case .both: AODLocalization.string("clockStyle.both")
        }
    }
}

struct ClockScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("windowOneEnabled") private var windowOneEnabled = true
    @AppStorage("windowOneStart") private var windowOneStart = 150
    @AppStorage("windowOneEnd") private var windowOneEnd = 240
    @AppStorage("windowTwoEnabled") private var windowTwoEnabled = true
    @AppStorage("windowTwoStart") private var windowTwoStart = 330
    @AppStorage("windowTwoEnd") private var windowTwoEnd = 420
    @AppStorage("clockStyle") private var clockStyleRawValue = ClockStyle.digital.rawValue
    @AppStorage("dimSystemBrightness") private var dimSystemBrightness = true
    @AppStorage("redIntensity") private var redIntensity = 0.55
    @StateObject private var weather = WeatherViewModel()
    @State private var showingSettings = true
    @State private var isPreviewing = false

    private var clockColor: Color {
        Color(red: 0.62, green: 0.08, blue: 0.055).opacity(redIntensity)
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                let windows = activeWindows
                ZStack {
                    Color.black
                        .ignoresSafeArea()

                    if isPreviewing || ClockSchedule.isVisible(at: timeline.date, windows: windows) {
                        clockFace(at: timeline.date, size: geometry.size)
                    } else {
                        Color.black
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture {
                                presentSettings()
                            }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(.black)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .fullScreenCover(
            isPresented: $showingSettings,
            onDismiss: {
                if dimSystemBrightness && scenePhase == .active {
                    NightBrightnessController.dimActiveScreen()
                }
            }
        ) {
            ClockSettingsView(weather: weather) {
                isPreviewing = true
                showingSettings = false
            }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            UIApplication.shared.isIdleTimerDisabled = phase == .active
            if phase == .active {
                if dimSystemBrightness {
                    applyAppBrightness()
                }
                weather.refresh()
            } else {
                NightBrightnessController.restoreBrightness()
            }
        }
        .onChange(of: dimSystemBrightness) { _, shouldDim in
            if shouldDim && scenePhase == .active {
                applyAppBrightness()
            } else {
                NightBrightnessController.restoreBrightness()
            }
        }
        .onDisappear {
            if scenePhase != .active {
                UIApplication.shared.isIdleTimerDisabled = false
                NightBrightnessController.restoreBrightness()
            }
        }
        .task {
            weather.refresh()
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(1_800))
                } catch {
                    break
                }
                weather.refresh()
            }
        }
    }

    private var activeWindows: [ClockWindow] {
        var windows: [ClockWindow] = []
        if windowOneEnabled {
            windows.append(ClockWindow(startMinute: windowOneStart, endMinute: windowOneEnd))
        }
        if windowTwoEnabled {
            windows.append(ClockWindow(startMinute: windowTwoStart, endMinute: windowTwoEnd))
        }
        return windows
    }

    private func presentSettings() {
        if dimSystemBrightness {
            NightBrightnessController.setBrightness(0.1)
        }
        showingSettings = true
    }

    private func applyAppBrightness() {
        NightBrightnessController.setBrightness(showingSettings ? 0.1 : 0)
    }

    private func clockFace(at date: Date, size: CGSize) -> some View {
        let dateStyle = Date.FormatStyle(
            date: .omitted,
            time: .shortened,
            locale: .current
        )
        let style = ClockStyle(rawValue: clockStyleRawValue) ?? .digital
        let horizontalPadding = max(24, size.width * 0.055)
        let displayWidth = max(1, size.width - horizontalPadding * 2)
        let headerFontSize = min(size.width * 0.03, size.height * 0.05)

        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 18) {
                Text(
                    date.formatted(
                        .dateTime
                            .weekday(.abbreviated)
                            .day()
                            .month(.abbreviated)
                            .locale(AODLocalization.locale)
                    )
                )
                .lineLimit(1)
                .minimumScaleFactor(0.65)

                Spacer(minLength: 12)

                if size.width <= size.height {
                    weatherView
                }

                Button {
                    isPreviewing = false
                    presentSettings()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 22, weight: .regular))
                        .frame(width: 42, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AODLocalization.string("settings.title"))
            }
            .font(.system(size: max(12, headerFontSize), weight: .regular, design: .rounded))
            .foregroundStyle(clockColor.opacity(0.82))

            if size.width > size.height {
                let clockWidth = displayWidth * 0.62
                HStack(spacing: displayWidth * 0.035) {
                    clockDisplay(
                        style: style,
                        date: date,
                        dateStyle: dateStyle,
                        size: CGSize(width: clockWidth, height: size.height * 0.72),
                        displayWidth: clockWidth
                    )
                    .frame(width: clockWidth)
                    .frame(maxHeight: .infinity)
                    .offset(x: -displayWidth * 0.035)

                    weatherForecastPanel(height: size.height * 0.72)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                clockDisplay(style: style, date: date, dateStyle: dateStyle, size: size, displayWidth: displayWidth)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, max(14, size.height * 0.06))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
    }

    @ViewBuilder
    private func clockDisplay(
        style: ClockStyle,
        date: Date,
        dateStyle: Date.FormatStyle,
        size: CGSize,
        displayWidth: CGFloat
    ) -> some View {
        let dialSize = min(size.height * 0.78, displayWidth * 0.66)
        let timeFontSize = min(size.height * 0.34, displayWidth * 0.19)

        switch style {
        case .digital:
            digitalClock(date: date, dateStyle: dateStyle, fontSize: timeFontSize)
        case .analog:
            AnalogClockView(date: date, color: clockColor)
                .frame(width: dialSize, height: dialSize)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .both where size.width > size.height:
            HStack(spacing: size.width * 0.04) {
                AnalogClockView(date: date, color: clockColor)
                    .frame(width: dialSize, height: dialSize)
                digitalClock(date: date, dateStyle: dateStyle, fontSize: timeFontSize)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .both:
            VStack(spacing: size.height * 0.025) {
                AnalogClockView(date: date, color: clockColor)
                    .frame(width: dialSize * 0.78, height: dialSize * 0.78)
                digitalClock(date: date, dateStyle: dateStyle, fontSize: timeFontSize * 0.78)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func digitalClock(
        date: Date,
        dateStyle: Date.FormatStyle,
        fontSize: CGFloat
    ) -> some View {
        Text(date.formatted(dateStyle))
            .font(.system(size: fontSize, weight: .regular, design: .rounded).monospacedDigit())
            .foregroundStyle(clockColor)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity)
            .accessibilityLabel(date.formatted(dateStyle))
    }

    @ViewBuilder
    private var weatherView: some View {
        VStack(alignment: .trailing, spacing: 2) {
            if let temperature = weather.temperatureCelsius {
                Text("\(temperature)°")
                    .font(.system(size: 24, weight: .regular, design: .rounded).monospacedDigit())
            } else {
                Text(weather.localizedMessage)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Text("OPEN-METEO")
                .font(.system(size: 8, weight: .medium, design: .rounded))
                .tracking(1.2)
        }
        .frame(maxWidth: 210, alignment: .trailing)
        .accessibilityElement(children: .combine)
    }

    private func weatherForecastPanel(height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: max(12, height * 0.06)) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(AODLocalization.string("weather.now"))
                    .font(.system(size: max(11, height * 0.065), weight: .medium, design: .rounded))
                    .foregroundStyle(clockColor.opacity(0.7))
                Spacer(minLength: 0)
                if let temperature = weather.temperatureCelsius {
                    Text("\(temperature)°")
                        .font(.system(size: max(30, height * 0.2), weight: .regular, design: .rounded).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } else {
                    Text(weather.localizedMessage)
                        .font(.system(size: max(11, height * 0.06), weight: .regular, design: .rounded))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
            }

            VStack(alignment: .leading, spacing: max(8, height * 0.035)) {
                Text(AODLocalization.string("weather.todayForecast"))
                    .font(.system(size: max(11, height * 0.065), weight: .medium, design: .rounded))
                    .foregroundStyle(clockColor.opacity(0.7))

                if weather.forecasts.isEmpty {
                    Text(AODLocalization.string("weather.forecastUnavailable"))
                        .font(.system(size: max(12, height * 0.065), weight: .regular, design: .rounded))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                } else {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(weather.forecasts) { forecast in
                            VStack(spacing: max(5, height * 0.025)) {
                                Text(String(format: "%02d:00", forecast.hour))
                                    .font(.system(size: max(12, height * 0.08), weight: .medium, design: .rounded).monospacedDigit())
                                Image(systemName: forecast.symbol)
                                    .font(.system(size: max(17, height * 0.11), weight: .regular))
                                    .symbolRenderingMode(.hierarchical)
                                Text("\(forecast.temperatureCelsius)°")
                                    .font(.system(size: max(16, height * 0.1), weight: .regular, design: .rounded).monospacedDigit())
                            }
                            .frame(maxWidth: .infinity)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(
                                String(
                                    format: AODLocalization.string("weather.forecastAccessibility"),
                                    locale: AODLocalization.locale,
                                    arguments: [String(format: "%02d:00", forecast.hour), forecast.temperatureCelsius]
                                )
                            )
                        }
                    }
                }
            }
        }
        .fontDesign(.rounded)
        .foregroundStyle(clockColor)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

private struct AnalogClockView: View {
    let date: Date
    let color: Color

    var body: some View {
        Canvas { context, size in
            let diameter = min(size.width, size.height)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = diameter * 0.46
            let faceRect = CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            context.stroke(
                Path(ellipseIn: faceRect),
                with: .color(color.opacity(0.55)),
                lineWidth: max(2, diameter * 0.008)
            )

            for tick in 0..<60 {
                let angle = Double(tick) * .pi / 30 - .pi / 2
                let isHour = tick.isMultiple(of: 5)
                let outerRadius = radius * 0.9
                let innerRadius = isHour ? radius * 0.78 : radius * 0.85
                var path = Path()
                path.move(to: point(center: center, radius: outerRadius, angle: angle))
                path.addLine(to: point(center: center, radius: innerRadius, angle: angle))
                context.stroke(
                    path,
                    with: .color(color.opacity(isHour ? 0.82 : 0.4)),
                    style: StrokeStyle(
                        lineWidth: max(isHour ? 2.5 : 1.5, diameter * (isHour ? 0.011 : 0.006)),
                        lineCap: .round
                    )
                )
            }

            let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
            let hour = Double((components.hour ?? 0) % 12)
            let minute = Double(components.minute ?? 0)
            let second = Double(components.second ?? 0)

            strokeHand(
                in: &context,
                center: center,
                length: radius * 0.48,
                angle: (hour + minute / 60) * .pi / 6 - .pi / 2,
                width: max(3.5, diameter * 0.023),
                color: color
            )
            strokeHand(
                in: &context,
                center: center,
                length: radius * 0.7,
                angle: (minute + second / 60) * .pi / 30 - .pi / 2,
                width: max(2.5, diameter * 0.016),
                color: color
            )
            strokeHand(
                in: &context,
                center: center,
                length: radius * 0.76,
                angle: second * .pi / 30 - .pi / 2,
                width: max(1.2, diameter * 0.005),
                color: color.opacity(0.45)
            )

            let centerDot = CGRect(
                x: center.x - diameter * 0.03,
                y: center.y - diameter * 0.03,
                width: diameter * 0.06,
                height: diameter * 0.06
            )
            context.fill(Path(ellipseIn: centerDot), with: .color(color))
        }
        .accessibilityLabel(date.formatted(date: .omitted, time: .shortened))
        .accessibilityAddTraits(.updatesFrequently)
    }

    private func point(center: CGPoint, radius: CGFloat, angle: Double) -> CGPoint {
        CGPoint(
            x: center.x + radius * cos(angle),
            y: center.y + radius * sin(angle)
        )
    }

    private func strokeHand(
        in context: inout GraphicsContext,
        center: CGPoint,
        length: CGFloat,
        angle: Double,
        width: CGFloat,
        color: Color
    ) {
        var path = Path()
        path.move(to: center)
        path.addLine(to: point(center: center, radius: length, angle: angle))
        context.stroke(
            path,
            with: .color(color),
            style: StrokeStyle(lineWidth: width, lineCap: .round)
        )
    }
}
