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

        defaults.set("eu", forKey: "appLanguage")
        XCTAssertEqual(AODLocalization.string("language.title"), "Hizkuntza")

        defaults.set("en", forKey: "appLanguage")
        XCTAssertEqual(AODLocalization.string("language.title"), "Language")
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
}
