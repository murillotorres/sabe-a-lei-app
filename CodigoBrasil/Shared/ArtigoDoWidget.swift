import Foundation

/// Artigo como o widget guarda e exibe: só o necessário, para o lote em cache
/// ficar pequeno (o widget tem pouca memória).
struct ArtigoDoWidget: Codable, Hashable, Identifiable, Sendable {
    struct Dispositivo: Codable, Hashable, Sendable {
        let rotulo: String
        let texto: String
        let nivel: Int
    }

    let id: Int
    let leiSlug: String
    let leiTitulo: String
    let numero: String
    let rubrica: String?
    /// Cabeçalho estrutural mais específico (ex.: "Dos Crimes contra a Vida"),
    /// a dica do flashcard quando o artigo não tem rubrica.
    let contexto: String?
    let caput: String
    let dispositivos: [Dispositivo]

    var titulo: String {
        numero == "Preâmbulo" ? "Preâmbulo" : "Art. \(numero)"
    }

    var link: LinkDoArtigo { LinkDoArtigo(artigoId: id, leiSlug: leiSlug) }
}

/// Resposta de `GET /artigos/aleatorio`.
struct RespostaDeArtigosAleatorios: Decodable, Sendable {
    struct Item: Decodable, Sendable {
        struct Artigo: Decodable, Sendable {
            let id: Int
            let numero: String
            let rubrica: String?
            let descricaoEstrutural: String?
            let capituloEstrutural: String?
            let tituloEstrutural: String?
            let caput: String
            let leiSlug: String?
            let leiTitulo: String?
        }

        struct Dispositivo: Decodable, Sendable {
            let rotulo: String
            let texto: String
            let nivel: Int
            let revogado: Bool
        }

        let artigo: Artigo
        let dispositivos: [Dispositivo]
    }

    let artigos: [Item]

    /// Os itens já no formato do widget. Dispositivos revogados ficam de fora,
    /// e só os primeiros são guardados — o widget grande mostra poucos.
    var artigosDoWidget: [ArtigoDoWidget] {
        artigos.compactMap { item in
            let a = item.artigo
            guard let slug = a.leiSlug else { return nil }
            return ArtigoDoWidget(
                id: a.id,
                leiSlug: slug,
                leiTitulo: a.leiTitulo ?? LivroDoWidget.porSlug(slug)?.nome ?? "",
                numero: a.numero,
                rubrica: a.rubrica,
                contexto: a.descricaoEstrutural ?? a.capituloEstrutural ?? a.tituloEstrutural,
                caput: a.caput,
                dispositivos: item.dispositivos
                    .filter { !$0.revogado }
                    .prefix(8)
                    .map { .init(rotulo: $0.rotulo, texto: $0.texto, nivel: $0.nivel) }
            )
        }
    }
}
