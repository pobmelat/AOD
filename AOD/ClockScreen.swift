import SwiftUI
import UIKit

struct ClockScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("windowOneEnabled") private var windowOneEnabled = true
    @AppStorage("windowOneStart") private var windowOneStart = 150
    @AppStorage("windowOneEnd") private var windowOneEnd = 240
    @AppStorage("windowTwoEnabled") private var windowTwoEnabled = true
    @AppStorage("windowTwoStart") private var windowTwoStart = 330
    @AppStorage("windowTwoEnd") private var windowTwoEnd = 420
    @StateObject private var weather = WeatherViewModel()
    @State private var showingSettings = false

    private let clockColor = Color(red: 0.62, green: 0.08, blue: 0.055)

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.periodic(from: .now, by: 15)) { timeline in
                let windows = activeWindows
                ZStack {
                    Color.black
                        .ignoresSafeArea()

                    if ClockSchedule.isVisible(at: timeline.date, windows: windows) {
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
            ClockSettingsView()
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            UIApplication.shared.isIdleTimerDisabled = phase == .active
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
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
        let movement = CGFloat(Calendar.current.component(.minute, from: date) % 5 - 2)

        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 18) {
                Text(
                    date.formatted(
                        .dateTime
                            .weekday(.wide)
                            .day()
                            .month(.wide)
                            .locale(Locale(identifier: "es_ES"))
                    )
                )
                .lineLimit(1)
                .minimumScaleFactor(0.7)

                Spacer(minLength: 12)

                weatherView

                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 22, weight: .regular))
                        .frame(width: 42, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Ajustes del reloj")
            }
            .font(.system(size: max(16, size.height * 0.052), weight: .regular, design: .rounded))
            .foregroundStyle(clockColor.opacity(0.82))

            Spacer(minLength: 12)

            Text(date.formatted(dateStyle))
                .font(.system(size: size.height * 0.68, weight: .regular, design: .rounded).monospacedDigit())
                .foregroundStyle(clockColor)
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .frame(maxWidth: .infinity)
                .offset(x: movement * 2, y: movement)

            Spacer(minLength: 12)
        }
        .padding(.horizontal, max(24, size.width * 0.055))
        .padding(.vertical, max(18, size.height * 0.07))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
    }

    @ViewBuilder
    private var weatherView: some View {
        VStack(alignment: .trailing, spacing: 2) {
            if let temperature = weather.temperatureCelsius {
                Text("\(temperature)°")
                    .font(.system(size: 24, weight: .regular, design: .rounded).monospacedDigit())
            } else {
                Text(weather.message)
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
