import XCTest
@testable import Catinder

// The app target is MainActor by default, so these tests run on the main actor too.
@MainActor
final class LaunchConfigurationTests: XCTestCase {
    func testScenariosOtherThanFailFirstDoNotFailFirst() {
        for value in ["success", "loading"] {
            let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": value])
            XCTAssertNotNil(configuration.scenario, value)
            XCTAssertFalse(configuration.failsFirstRequest, value)
        }
    }

    func testFailFirstScenarioFailsFirstRequest() {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "fail-first"])

        XCTAssertEqual(configuration.scenario, .failFirst)
        XCTAssertTrue(configuration.failsFirstRequest)
    }

    func testMissingOrUnknownScenarioStillWorks() {
        XCTAssertNil(LaunchConfiguration(environment: [:]).scenario)
        XCTAssertNil(LaunchConfiguration(environment: ["CATINDER_SCENARIO": "Success"]).scenario)
        XCTAssertFalse(LaunchConfiguration(environment: [:]).failsFirstRequest)
    }

    func testResetOnlyWhenFlagIsOne() {
        XCTAssertTrue(LaunchConfiguration(environment: ["CATINDER_RESET": "1"]).resetsFavorites)
        XCTAssertFalse(LaunchConfiguration(environment: ["CATINDER_RESET": "0"]).resetsFavorites)
        XCTAssertFalse(LaunchConfiguration(environment: [:]).resetsFavorites)
    }

    // Uses the real fixture service, which waits one second per request.
    func testFailFirstServiceFailsOnceThenReturnsMilo() async throws {
        let service = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "fail-first"]).makeCatService()

        do {
            _ = try await service.nextCat(breedID: nil)
            XCTFail("The first request should fail in the fail-first scenario")
        } catch {
            XCTAssertEqual(error as? FixtureFailure, .unavailable)
        }
        let cat = try await service.nextCat(breedID: nil)

        XCTAssertEqual(cat.id, "milo")
    }
}
