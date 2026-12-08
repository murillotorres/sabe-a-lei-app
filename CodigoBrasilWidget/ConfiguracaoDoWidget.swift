import AppIntents

/// Uma lei do acervo, escolhível na edição do widget.
struct LeiEntity: AppEntity {
    let id: String
    let nome: String

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Lei"
    static let defaultQuery = LeiQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(nome)")
    }

    init(_ livro: LivroDoWidget) {
        id = livro.slug
        nome = livro.nome
    }
}

struct LeiQuery: EntityQuery {
    func entities(for identifiers: [LeiEntity.ID]) async throws -> [LeiEntity] {
        identifiers.compactMap { LivroDoWidget.porSlug($0).map(LeiEntity.init) }
    }

    func suggestedEntities() async throws -> [LeiEntity] {
        LivroDoWidget.todos.map(LeiEntity.init)
    }
}

enum ModoDoWidget: String, AppEnum {
    case leitura, flashcard

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Modo"
    static let caseDisplayRepresentations: [ModoDoWidget: DisplayRepresentation] = [
        .leitura: "Leitura",
        .flashcard: DisplayRepresentation(title: "Flashcard", subtitle: "Esconde o texto até tocar em Revelar"),
    ]
}

struct ConfigurarArtigoIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Artigo aleatório"
    static let description = IntentDescription("Escolha de quais leis sortear os artigos e como exibi-los.")

    /// Vazio (ou nada escolhido) sorteia entre todas.
    @Parameter(title: "Leis")
    var leis: [LeiEntity]?

    @Parameter(title: "Modo", default: .leitura)
    var modo: ModoDoWidget

    var chave: String { LoteDoWidget.chave(leis: slugs) }
    var slugs: [String] { leis?.map(\.id) ?? [] }
}
