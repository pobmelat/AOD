import CoreLocation
import Foundation

@MainActor
final class WeatherViewModel: NSObject, ObservableObject, @preconcurrency CLLocationManagerDelegate {
    @Published private(set) var temperatureCelsius: Int?
    @Published private(set) var message = "Temperatura no disponible"
    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined

    private let locationManager = CLLocationManager()
    private var isRequestingLocation = false

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
        authorizationStatus = locationManager.authorizationStatus
    }

    func refresh() {
        authorizationStatus = locationManager.authorizationStatus
        switch authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            requestLocation()
        case .notDetermined:
            message = "Permite la ubicación desde Ajustes"
        case .denied, .restricted:
            message = "Ubicación desactivada"
        @unknown default:
            message = "No se pudo determinar la ubicación"
        }
    }

    func requestPermission() {
        guard authorizationStatus == .notDetermined else { return }
        locationManager.requestWhenInUseAuthorization()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        switch authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            requestLocation()
        case .denied, .restricted:
            message = "Ubicación desactivada"
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        isRequestingLocation = false
        guard let coordinate = locations.last?.coordinate else {
            message = "No se recibió una ubicación"
            return
        }

        message = "Consultando temperatura"
        Task {
            await loadTemperature(latitude: coordinate.latitude, longitude: coordinate.longitude)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isRequestingLocation = false
        message = "Ubicación: \(error.localizedDescription)"
    }

    private func requestLocation() {
        guard !isRequestingLocation else { return }
        isRequestingLocation = true
        message = "Buscando temperatura"
        locationManager.requestLocation()
    }

    private func loadTemperature(latitude: Double, longitude: Double) async {
        do {
            var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
            components?.queryItems = [
                URLQueryItem(name: "latitude", value: String(format: "%.2f", latitude)),
                URLQueryItem(name: "longitude", value: String(format: "%.2f", longitude)),
                URLQueryItem(name: "current", value: "temperature_2m"),
                URLQueryItem(name: "temperature_unit", value: "celsius"),
                URLQueryItem(name: "timezone", value: "auto")
            ]
            guard let url = components?.url else {
                throw WeatherError.invalidURL
            }

            let (data, response) = try await URLSession.shared.data(from: url)
            guard let response = response as? HTTPURLResponse,
                  (200..<300).contains(response.statusCode) else {
                throw WeatherError.invalidResponse
            }

            let result = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
            temperatureCelsius = Int(result.current.temperature2M.rounded())
            message = "Actualizada ahora"
        } catch {
            temperatureCelsius = nil
            message = "Tiempo: \(error.localizedDescription)"
        }
    }
}

private struct OpenMeteoResponse: Decodable {
    let current: Current

    struct Current: Decodable {
        let temperature2M: Double

        enum CodingKeys: String, CodingKey {
            case temperature2M = "temperature_2m"
        }
    }
}

private enum WeatherError: LocalizedError {
    case invalidURL
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "No se pudo preparar la consulta meteorológica."
        case .invalidResponse:
            return "El servicio meteorológico devolvió una respuesta no válida."
        }
    }
}
