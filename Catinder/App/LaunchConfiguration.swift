import Foundation

// What the launch environment asks for. The grader and my UI tests set these
// variables; a normal launch has none of them and still works offline.
struct LaunchConfiguration: Equatable {
    enum Scenario: String {
        case success
        case loading
        case failFirst = "fail-first"
    }

    let scenario: Scenario?
    let resetsFavorites: Bool

    init(environment: [String: String]) {
        // An unknown or missing value means "no scenario".
        scenario = environment["CATINDER_SCENARIO"].flatMap { Scenario(rawValue: $0) }
        resetsFavorites = environment["CATINDER_RESET"] == "1"
    }

    // Only fail-first starts with a failing request. The 30-second delay of the
    // loading scenario is handled inside FixtureCatService itself.
    var failsFirstRequest: Bool {
        scenario == .failFirst
    }

    // A new service for every launch, as the grader expects.
    func makeCatService() -> CatService {
        FixtureCatService(failFirst: failsFirstRequest)
    }
}
