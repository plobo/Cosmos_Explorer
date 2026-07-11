import Foundation

/// Build-time configuration surfaced through Info.plist (values originate
/// in Config/Base.xcconfig, optionally overridden by the gitignored
/// Config/Secrets.xcconfig).
struct AppConfig: Sendable {
    let nasaAPIKey: String

    static let shared: AppConfig = {
        let key = Bundle.main.object(forInfoDictionaryKey: "NASAAPIKey") as? String
        return AppConfig(nasaAPIKey: (key?.isEmpty == false) ? key! : "DEMO_KEY")
    }()
}
