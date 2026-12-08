import Foundation

/// Link que abre um artigo no app: `codigobrasil://artigo/<id>?lei=<slug>`.
/// Usado pelo widget (`widgetURL`) e lido em `CodigoBrasilApp.onOpenURL`.
struct LinkDoArtigo: Hashable, Identifiable, Sendable {
    static let scheme = "codigobrasil"

    let artigoId: Int
    let leiSlug: String?

    var id: Int { artigoId }

    var url: URL {
        var componentes = URLComponents()
        componentes.scheme = Self.scheme
        componentes.host = "artigo"
        componentes.path = "/\(artigoId)"
        if let leiSlug {
            componentes.queryItems = [URLQueryItem(name: "lei", value: leiSlug)]
        }
        return componentes.url!
    }

    init(artigoId: Int, leiSlug: String?) {
        self.artigoId = artigoId
        self.leiSlug = leiSlug
    }

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme, url.host?.lowercased() == "artigo",
              let componentes = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else { return nil }
        let id = componentes.path.split(separator: "/").first.flatMap { Int($0) }
        guard let id, id > 0 else { return nil }
        let slug = componentes.queryItems?.first { $0.name == "lei" }?.value
        self.init(artigoId: id, leiSlug: slug?.isEmpty == false ? slug : nil)
    }
}
