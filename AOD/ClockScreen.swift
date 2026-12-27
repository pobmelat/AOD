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
    @State private var showingSettings = false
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
                                showingSettings = true
                            }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(.black)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .fullScreenCover(isPresented: $showingSettings) {
            ClockSettingsView(weather: weather) {
                isPreviewing = true
                showingSettings = false
            }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            UIApplication.shared.isIdleTimerDisabled = phase == .active
            if phase == .active {
                if dimSystemBrightness {
                    NightBrightnessController.dimActiveScreen()
                }
                weather.refresh()
            } else {
                NightBrightnessController.restoreBrightness()
            }
        }
        .onChange(of: dimSystemBrightness) { _, shouldDim in
            if shouldDim && scenePhase == .active {
                NightBrightnessController.dimActiveScreen()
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

    private func clockFace(at date: Date, size: CGSize) -> some View {
        let dateStyle = Date.FormatStyle(
            date: .omitted,
            time: .shortened,
            locale: .current
        )
        let style = ClockStyle(rawValue: clockStyleRawValue) ?? .digital
        let horizontalPadding = max(24, size.width * 0.055)
        let displayWidth = max(1, size.width - horizontalPadding * 2)
        let headerFontSize = min(size.width * 0.026, size.height * 0.045)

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

                weatherView

                Button {
                    isPreviewing = false
                    showingSettings = true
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

            clockDisplay(style: style, date: date, dateStyle: dateStyle, size: size, displayWidth: displayWidth)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
        let dialSize = min(size.height * 0.68, displayWidth * 0.58)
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
                lineWidth: max(1.5, diameter * 0.006)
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
                        lineWidth: max(isHour ? 2 : 1, diameter * (isHour ? 0.008 : 0.004)),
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
                width: max(3, diameter * 0.018),
                color: color
            )
            strokeHand(
                in: &context,
                center: center,
                length: radius * 0.7,
                angle: (minute + second / 60) * .pi / 30 - .pi / 2,
                width: max(2, diameter * 0.012),
                color: color
            )
            strokeHand(
                in: &context,
                center: center,
                length: radius * 0.76,
                angle: second * .pi / 30 - .pi / 2,
                width: max(1, diameter * 0.004),
                color: color.opacity(0.45)
            )

            let centerDot = CGRect(
                x: center.x - diameter * 0.025,
                y: center.y - diameter * 0.025,
                width: diameter * 0.05,
                height: diameter * 0.05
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
