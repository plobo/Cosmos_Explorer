import Foundation

/// Typed navigation destinations pushed onto each tab's NavigationStack.
enum AppRoute: Hashable {
    case planet(Planet)
    case mission(Mission)
    case media(SpaceMedia)
    case imageLab(SpaceMedia)
}
