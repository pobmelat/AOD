import SwiftUI
import CoreLocation
import UIKit

struct ClockSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("windowOneEnabled") private var windowOneEnabled = true
    @AppStorage("windowOneStart") private var windowOneStart = 150
    @AppStorage("windowOneEnd") private var windowOneEnd = 240
    @AppStorage("windowTwoEnabled") private var windowTwoEnabled = true
    @AppStorage("windowTwoStart") private var windowTwoStart = 330
    @AppStorage("windowTwoEnd") private var windowTwoEnd = 420
    @AppStorage("clockStyle") private var clockStyleRawValue = ClockStyle.digital.rawValue
    @ObservedObject var weather: WeatherViewModel
    let onPreview: () -> Void

    private let accent = Color(red: 0.62, green: 0.08, blue: 0.055)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("AOD · Ajustes")
                        .font(.system(size: 25, weight: .medium, design: .rounded))
                        .foregroundStyle(accent)

                    Spacer()

                    Button {
                        onPreview()
                    } label: {
                        Label("Probar", systemImage: "eye")
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(accent)

                    Button("Listo") {
                        dismiss()
                    }
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(accent)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Estilo del reloj")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.72))

                    Picker("Estilo del reloj", selection: $clockStyleRawValue) {
                        ForEach(ClockStyle.allCases) { style in
                            Text(style.title).tag(style.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .tint(accent)
                }

                Text("Probar abre el reloj a su tamaño real, aunque el horario esté fuera de tramo. Toca el engranaje para volver a los ajustes.")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white.opacity(0.54))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Tiempo y ubicación")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.72))

                    Text(weather.temperatureCelsius.map { "Temperatura actual: \($0)°C" } ?? weather.message)
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(.white.opacity(0.58))

                    locationPermissionControl

                    Text("La ubicación aproximada se usa solo para consultar la temperatura local.")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.42))
                }

                ScheduleIntervalEditor(
                    title: "Primer tramo",
                    isEnabled: $windowOneEnabled,
                    startMinute: $windowOneStart,
                    endMinute: $windowOneEnd
                )

                ScheduleIntervalEditor(
                    title: "Segundo tramo",
                    isEnabled: $windowTwoEnabled,
                    startMinute: $windowTwoStart,
                    endMinute: $windowTwoEnd
                )

                Divider()
                    .overlay(accent.opacity(0.25))

                Text("Fuera de estos horarios se muestra una pantalla negra. iOS no permite apagar y reactivar la pantalla desde una app.")
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))

                Text("Para reducir luz y consumo, usa el brillo mínimo cómodo del iPhone. La app no cambia el brillo global.")
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))

                Text("La temperatura usa tu ubicación aproximada y Open‑Meteo. Requiere permiso de ubicación y conexión a internet.")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white.opacity(0.46))
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 22)
            .frame(maxWidth: 720, minHeight: 300, alignment: .center)
        }
        .background(.black)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var locationPermissionControl: some View {
        switch weather.authorizationStatus {
        case .notDetermined:
            Button {
                weather.requestPermission()
            } label: {
                Label("Permitir ubicación", systemImage: "location")
            }
            .buttonStyle(.bordered)
            .tint(accent)
        case .denied:
            Button(action: openAppSettings) {
                Label("Abrir Ajustes de iOS", systemImage: "gear")
            }
            .buttonStyle(.bordered)
            .tint(accent)
        case .restricted:
            Label("Ubicación restringida por el sistema", systemImage: "location.slash")
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        case .authorizedAlways, .authorizedWhenInUse:
            Button {
                weather.refresh()
            } label: {
                Label("Actualizar temperatura", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .tint(accent)
        @unknown default:
            Text("Estado de ubicación no disponible")
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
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
                timePicker(label: "Desde", minute: $startMinute)
                Spacer()
                timePicker(label: "Hasta", minute: $endMinute)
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
