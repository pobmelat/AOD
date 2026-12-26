import CoreLocation
import Foundation

struct WeatherLocation: Decodable, Identifiable {
    let id: Int
    let name: String
    let latitude: Double
    let longitude: Double
    let admin1: String?
    let country: String?

    var displayName: String {
        [name, admin1, country]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}

@MainActor
final class WeatherViewModel: NSObject, ObservableObject, @preconcurrency CLLocationManagerDelegate {
    @Published private(set) var temperatureCelsius: Int?
    @Published private(set) var message = "weather.unavailable"
    @Published private(set) var messageArgument: String?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published private(set) var usesManualLocation = UserDefaults.standard.bool(forKey: "weather.usesManualLocation")
    @Published private(set) var selectedCity: WeatherLocation?
    @Published private(set) var cityResults: [WeatherLocation] = []
    @Published private(set) var isSearchingCities = false

    private let locationManager = CLLocationManager()
    private let defaults = UserDefaults.standard
    private var isRequestingLocation = false

    var localizedMessage: String {
        let format = AODLocalization.string(message)
        guard let messageArgument else { return format }
        return String(format: format, locale: AODLocalization.locale, arguments: [messageArgument])
    }

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
        authorizationStatus = locationManager.authorizationStatus
        selectedCity = loadSelectedCity()
    }

    func refresh() {
        if usesManualLocation {
            guard let selectedCity else {
                setMessage("weather.chooseCityMessage")
                return
            }
            loadTemperature(for: selectedCity)
            return
        }

        authorizationStatus = locationManager.authorizationStatus
        switch authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            requestLocation()
        case .notDetermined:
            setMessage("weather.permissionRequired")
        case .denied, .restricted:
            setMessage("weather.locationDisabled")
        @unknown default:
            setMessage("weather.locationUnknown")
        }
    }

    func setUsesManualLocation(_ useManualLocation: Bool) {
        usesManualLocation = useManualLocation
        defaults.set(useManualLocation, forKey: "weather.usesManualLocation")
        cityResults = []
        isRequestingLocation = false
        refresh()
    }

    func requestPermission() {
        authorizationStatus = locationManager.authorizationStatus
        guard authorizationStatus == .notDetermined else {
            refresh()
            return
        }
        setMessage("weather.permissionPrompt")
        locationManager.requestWhenInUseAuthorization()
    }

    func searchCities(matching query: String) async {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            cityResults = []
            setMessage("weather.enterCity")
            return
        }

        isSearchingCities = true
        cityResults = []
        setMessage("weather.searchingCities")
        defer { isSearchingCities = false }

        do {
            var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
            components?.queryItems = [
                URLQueryItem(name: "name", value: query),
                URLQueryItem(name: "count", value: "8"),
                URLQueryItem(name: "language", value: AODLocalization.locale.language.languageCode?.identifier ?? "en"),
                URLQueryItem(name: "format", value: "json")
            ]
            guard let url = components?.url else {
                throw WeatherError.invalidURL
            }

            let (data, response) = try await URLSession.shared.data(from: url)
            guard let response = response as? HTTPURLResponse,
                  (200..<300).contains(response.statusCode) else {
                throw WeatherError.invalidResponse
            }

            let result = try JSONDecoder().decode(GeocodingResponse.self, from: data)
            cityResults = result.results ?? []
            setMessage(cityResults.isEmpty ? "weather.noCitiesFound" : "weather.selectCity")
        } catch {
            setMessage("weather.citySearchFailed")
        }
    }

    func selectCity(_ city: WeatherLocation) {
        selectedCity = city
        usesManualLocation = true
        cityResults = []
        defaults.set(true, forKey: "weather.usesManualLocation")
        defaults.set(city.id, forKey: "weather.city.id")
        defaults.set(city.name, forKey: "weather.city.name")
        defaults.set(city.latitude, forKey: "weather.city.latitude")
        defaults.set(city.longitude, forKey: "weather.city.longitude")
        defaults.set(city.admin1, forKey: "weather.city.admin1")
        defaults.set(city.country, forKey: "weather.city.country")
        refresh()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        guard !usesManualLocation else { return }

        switch authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            requestLocation()
        case .denied, .restricted:
            setMessage("weather.locationDisabled")
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        isRequestingLocation = false
        guard !usesManualLocation else { return }
        guard let coordinate = locations.last?.coordinate else {
            setMessage("weather.locationUnavailable")
            return
        }

        setMessage("weather.fetching")
        Task {
            await loadTemperature(latitude: coordinate.latitude, longitude: coordinate.longitude)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isRequestingLocation = false
        setMessage("weather.locationUnavailable")
    }

    private func requestLocation() {
        guard !isRequestingLocation, !usesManualLocation else { return }
        isRequestingLocation = true
        setMessage("weather.searchingLocation")
        locationManager.requestLocation()
    }

    private func loadTemperature(for city: WeatherLocation) {
        setMessage("weather.citySelected", argument: city.name)
        Task {
            await loadTemperature(latitude: city.latitude, longitude: city.longitude)
        }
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
            setMessage("weather.updated")
        } catch {
            temperatureCelsius = nil
            setMessage("weather.fetchFailed")
        }
    }

    private func setMessage(_ key: String, argument: String? = nil) {
        message = key
        messageArgument = argument
    }

    private func loadSelectedCity() -> WeatherLocation? {
        guard let name = defaults.string(forKey: "weather.city.name"),
              defaults.object(forKey: "weather.city.latitude") != nil,
              defaults.object(forKey: "weather.city.longitude") != nil else {
            return nil
        }

        return WeatherLocation(
            id: defaults.integer(forKey: "weather.city.id"),
            name: name,
            latitude: defaults.double(forKey: "weather.city.latitude"),
            longitude: defaults.double(forKey: "weather.city.longitude"),
            admin1: defaults.string(forKey: "weather.city.admin1"),
            country: defaults.string(forKey: "weather.city.country")
        )
    }
}

private struct GeocodingResponse: Decodable {
    let results: [WeatherLocation]?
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
            AODLocalization.string("weather.invalidURL")
        case .invalidResponse:
            AODLocalization.string("weather.invalidResponse")
        }
    }
}
