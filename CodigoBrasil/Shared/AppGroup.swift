import Foundation

/// Container compartilhado entre o app e o widget (`CodigoBrasilWidget`).
/// O identificador precisa bater com os `.entitlements` dos dois targets.
enum AppGroup {
    static let id = "group.com.murillotorres.codigobrasil"

    /// Raiz do container. `nil` só se o entitlement faltar (ex.: build mal
    /// assinado) — aí o widget funciona sem cache.
    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }
}
