import Foundation

struct Astronaut: Sendable, Hashable, Codable, Identifiable {
    var id: String { name }
    let name: String
    let role: String
}

struct TimelineEvent: Sendable, Hashable, Codable, Identifiable {
    var id: String { date + title }
    let date: String
    let title: String
    let detail: String
}

/// A space mission. Well-known missions ship with curated crew/timeline
/// data; anything else is resolved as a lightweight mission whose media
/// and articles load from providers.
struct Mission: Sendable, Hashable, Codable, Identifiable {
    var id: String { name }
    let name: String
    let program: String
    let agency: String
    let launched: String?
    let summary: String
    let crew: [Astronaut]
    let timeline: [TimelineEvent]
    let relatedMissions: [String]

    static func generic(named name: String) -> Mission {
        Mission(name: name, program: "Exploration", agency: "NASA", launched: nil,
                summary: "Explore imagery, footage, and articles for \(name).",
                crew: [], timeline: [], relatedMissions: MissionCatalog.all.prefix(3).map(\.name))
    }
}

/// Curated knowledge base for headline missions — the offline backbone the
/// Mission Explorer enriches with live NASA media.
enum MissionCatalog {
    static let all: [Mission] = [
        Mission(
            name: "Apollo 11", program: "Apollo", agency: "NASA", launched: "July 16, 1969",
            summary: "The first crewed lunar landing. Neil Armstrong and Buzz Aldrin spent 21.5 hours on the Moon while Michael Collins orbited above.",
            crew: [
                Astronaut(name: "Neil Armstrong", role: "Commander"),
                Astronaut(name: "Buzz Aldrin", role: "Lunar Module Pilot"),
                Astronaut(name: "Michael Collins", role: "Command Module Pilot"),
            ],
            timeline: [
                TimelineEvent(date: "1969-07-16", title: "Launch", detail: "Saturn V lifts off from Kennedy Space Center LC-39A."),
                TimelineEvent(date: "1969-07-20", title: "Lunar landing", detail: "Eagle lands in the Sea of Tranquility."),
                TimelineEvent(date: "1969-07-21", title: "First steps", detail: "\"That's one small step for man...\""),
                TimelineEvent(date: "1969-07-24", title: "Splashdown", detail: "Columbia returns safely to the Pacific Ocean."),
            ],
            relatedMissions: ["Apollo 13", "Artemis I", "Gemini 4"]
        ),
        Mission(
            name: "Apollo 13", program: "Apollo", agency: "NASA", launched: "April 11, 1970",
            summary: "\"Houston, we've had a problem.\" An oxygen tank explosion turned a lunar landing into a legendary rescue.",
            crew: [
                Astronaut(name: "Jim Lovell", role: "Commander"),
                Astronaut(name: "Jack Swigert", role: "Command Module Pilot"),
                Astronaut(name: "Fred Haise", role: "Lunar Module Pilot"),
            ],
            timeline: [
                TimelineEvent(date: "1970-04-11", title: "Launch", detail: "Saturn V lifts off from Kennedy Space Center."),
                TimelineEvent(date: "1970-04-13", title: "Oxygen tank explosion", detail: "Service module crippled 330,000 km from Earth."),
                TimelineEvent(date: "1970-04-17", title: "Splashdown", detail: "Crew returns safely using the LM as a lifeboat."),
            ],
            relatedMissions: ["Apollo 11", "Artemis I"]
        ),
        Mission(
            name: "Artemis I", program: "Artemis", agency: "NASA", launched: "November 16, 2022",
            summary: "Uncrewed maiden flight of the Space Launch System and Orion, paving the way for humanity's return to the Moon.",
            crew: [],
            timeline: [
                TimelineEvent(date: "2022-11-16", title: "Launch", detail: "SLS lifts off from Kennedy Space Center LC-39B."),
                TimelineEvent(date: "2022-11-21", title: "Lunar flyby", detail: "Orion passes 130 km above the lunar surface."),
                TimelineEvent(date: "2022-12-11", title: "Splashdown", detail: "Orion returns after 25.5 days in space."),
            ],
            relatedMissions: ["Apollo 11", "Artemis II"]
        ),
        Mission(
            name: "Voyager 1", program: "Voyager", agency: "NASA", launched: "September 5, 1977",
            summary: "The most distant human-made object, now in interstellar space, carrying the Golden Record.",
            crew: [],
            timeline: [
                TimelineEvent(date: "1977-09-05", title: "Launch", detail: "Titan IIIE lifts off from Cape Canaveral."),
                TimelineEvent(date: "1979-03-05", title: "Jupiter flyby", detail: "Discovers volcanic activity on Io."),
                TimelineEvent(date: "1980-11-12", title: "Saturn flyby", detail: "Close encounter with Titan."),
                TimelineEvent(date: "2012-08-25", title: "Interstellar space", detail: "First spacecraft to cross the heliopause."),
            ],
            relatedMissions: ["Voyager 2", "Pioneer 10"]
        ),
        Mission(
            name: "ISS", program: "International Space Station", agency: "NASA / Roscosmos / ESA / JAXA / CSA",
            launched: "November 20, 1998",
            summary: "A continuously inhabited orbital laboratory circling Earth every 90 minutes for over 25 years.",
            crew: [],
            timeline: [
                TimelineEvent(date: "1998-11-20", title: "Zarya launch", detail: "The first ISS module reaches orbit."),
                TimelineEvent(date: "2000-11-02", title: "Expedition 1", detail: "Continuous human presence begins."),
                TimelineEvent(date: "2011-05-29", title: "Assembly complete", detail: "Final shuttle assembly flight departs."),
            ],
            relatedMissions: ["Artemis I", "Apollo 11"]
        ),
    ]

    /// Fuzzy lookup: exact name, prefix, or program keyword.
    static func lookup(_ query: String) -> Mission? {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return nil }
        if let exact = all.first(where: { $0.name.lowercased() == normalized }) {
            return exact
        }
        if let prefix = all.first(where: { $0.name.lowercased().hasPrefix(normalized) }) {
            return prefix
        }
        return all.first { $0.program.lowercased().contains(normalized) }
    }

    static func related(to mission: Mission) -> [Mission] {
        mission.relatedMissions.compactMap { name in
            all.first { $0.name == name } ?? Mission.generic(named: name)
        }
    }
}
