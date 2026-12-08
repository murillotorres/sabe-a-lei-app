import AppIntents

/// Botão "Próximo": passa para o artigo seguinte do lote. Ao terminar, o
/// WidgetKit recarrega a timeline sozinho (e, no fim do lote, sorteia outro).
struct ProximoArtigoIntent: AppIntent {
    static let title: LocalizedStringResource = "Próximo artigo"
    static let isDiscoverable = false

    @Parameter(title: "Configuração")
    var chave: String

    init() {}
    init(chave: String) { self.chave = chave }

    func perform() async throws -> some IntentResult {
        if var lote = LoteDoWidget.carregar(chave: chave) {
            lote.avancar(agora: .now)
            lote.salvar(chave: chave)
        }
        return .result()
    }
}

/// Botão "Revelar" do modo flashcard: mostra o texto do artigo da vez.
struct RevelarArtigoIntent: AppIntent {
    static let title: LocalizedStringResource = "Revelar artigo"
    static let isDiscoverable = false

    @Parameter(title: "Configuração")
    var chave: String

    @Parameter(title: "Artigo")
    var artigoId: Int

    init() {}
    init(chave: String, artigoId: Int) {
        self.chave = chave
        self.artigoId = artigoId
    }

    func perform() async throws -> some IntentResult {
        if var lote = LoteDoWidget.carregar(chave: chave) {
            lote.revelados.insert(artigoId)
            lote.salvar(chave: chave)
        }
        return .result()
    }
}
