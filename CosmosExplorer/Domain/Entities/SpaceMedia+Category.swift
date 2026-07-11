import Foundation

extension SpaceMedia {
    /// Best-effort category for insights: planets first, then programs and
    /// observatories, falling back to "Space".
    var inferredCategory: String {
        let haystack = ([title] + keywords).joined(separator: " ").lowercased()

        for planet in Planet.allCases where haystack.contains(planet.rawValue) {
            return planet.displayName
        }
        if RoverName.allCases.contains(where: { haystack.contains($0.rawValue) }) {
            return "Mars"
        }
        let programs = ["apollo": "Apollo", "artemis": "Artemis", "voyager": "Voyager",
                        "webb": "James Webb", "hubble": "Hubble",
                        "space station": "International Space Station",
                        "iss": "International Space Station"]
        for (needle, category) in programs where haystack.contains(needle) {
            return category
        }
        return "Space"
    }
}
