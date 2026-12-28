import XCTest
@testable import AOD

final class LocalizationAndWeatherTests: XCTestCase {
    func testAppLanguageCanSelectSpanishBasqueAndEnglish() {
        let defaults = UserDefaults.standard
        let previousLanguage = defaults.object(forKey: "appLanguage")
        defer {
            if let previousLanguage {
                defaults.set(previousLanguage, forKey: "appLanguage")
            } else {
                defaults.removeObject(forKey: "appLanguage")
            }
        }

        defaults.set("es", forKey: "appLanguage")
        XCTAssertEqual(AODLocalization.string("language.title"), "Idioma")
        XCTAssertEqual(AODLocalization.string("focus.title"), "Automatizaciones de Concentración")
        XCTAssertEqual(AODLocalization.string("focus.testShortcut"), "Ejecutar atajo de prueba")

        defaults.set("eu", forKey: "appLanguage")
        XCTAssertEqual(AODLocalization.string("language.title"), "Hizkuntza")
        XCTAssertEqual(AODLocalization.string("focus.title"), "Kontzentrazio-automatizazioak")
        XCTAssertEqual(AODLocalization.string("focus.testShortcut"), "Exekutatu proba-lasterbidea")

        defaults.set("en", forKey: "appLanguage")
        XCTAssertEqual(AODLocalization.string("language.title"), "Language")
        XCTAssertEqual(AODLocalization.string("focus.title"), "Focus automations")
        XCTAssertEqual(AODLocalization.string("focus.testShortcut"), "Run shortcut to test")
    }

    func testShortcutNameListTrimsRemovesEmptyAndDuplicateNames() {
        XCTAssertEqual(
            ShortcutNameList.parse(" Sleep \n\nHome\nSleep\n"),
            ["Home", "Sleep"]
        )
    }

    func testGeocodingResultBuildsReadableCityName() throws {
        let data = Data(
            """
            {
              "id": 3128026,
              "name": "Bilbao",
              "latitude": 43.26271,
              "longitude": -2.92528,
              "admin1": "Euskadi",
              "country": "Spain"
            }
            """.utf8
        )

        let location = try JSONDecoder().decode(WeatherLocation.self, from: data)

        XCTAssertEqual(location.displayName, "Bilbao, Euskadi, Spain")
    }

    func testOpenMeteoResponseSelectsTodayAtEightAndSixteenInLocationTimeZone() throws {
        let data = Data(
            """
            {
              "timezone": "Europe/Madrid",
              "current": { "temperature_2m": 14.2 },
              "hourly": {
                "time": [
                  "2026-07-14T08:00",
                  "2026-07-14T16:00",
                  "2026-07-15T08:00"
                ],
                "temperature_2m": [18.4, 25.6, 19.1],
                "weather_code": [1, 61, 3]
              }
            }
            """.utf8
        )
        let response = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        let formatter = ISO8601DateFormatter()
        let date = try XCTUnwrap(formatter.date(from: "2026-07-14T03:00:00+02:00"))
        let timeZone = try XCTUnwrap(TimeZone(identifier: response.timezone))

        XCTAssertEqual(
            response.forecasts(for: date, timeZone: timeZone),
            [
                WeatherForecast(hour: 8, temperatureCelsius: 18, weatherCode: 1),
                WeatherForecast(hour: 16, temperatureCelsius: 26, weatherCode: 61)
            ]
        )
    }
}
