import Foundation

/// Artigos sorteados para uma configuração do widget e a posição atual neles.
/// O artigo da vez avança sozinho a cada hora (`indiceAtual`) e o botão
/// "Próximo" adianta um (`avancar`). Fica salvo no App Group para o widget ter
/// o que mostrar sem rede.
struct LoteDoWidget: Codable, Equatable, Sendable {
    static let intervalo: TimeInterval = 60 * 60
    /// Depois disso o widget busca um lote novo mesmo que ainda haja artigos.
    static let validade: TimeInterval = 24 * 60 * 60

    var artigos: [ArtigoDoWidget]
    /// Quando o lote foi baixado.
    var baixadoEm: Date
    /// A partir de quando a contagem de horas vale para `cursorBase`.
    var inicio: Date
    var cursorBase: Int = 0
    /// Ids dos artigos já revelados no modo flashcard.
    var revelados: Set<Int> = []

    init(artigos: [ArtigoDoWidget], agora: Date) {
        self.artigos = artigos
        self.baixadoEm = agora
        self.inicio = agora
    }

    func indiceAtual(agora: Date) -> Int {
        cursorBase + max(0, Int(agora.timeIntervalSince(inicio) / Self.intervalo))
    }

    /// Artigos que ainda faltam mostrar, a partir do atual.
    func restantes(agora: Date) -> ArraySlice<ArtigoDoWidget> {
        let indice = indiceAtual(agora: agora)
        return indice < artigos.count ? artigos[indice...] : []
    }

    func precisaRenovar(agora: Date) -> Bool {
        restantes(agora: agora).isEmpty || agora.timeIntervalSince(baixadoEm) > Self.validade
    }

    /// Passa para o próximo artigo e recomeça a contagem da hora.
    mutating func avancar(agora: Date) {
        cursorBase = indiceAtual(agora: agora) + 1
        inicio = agora
        revelados = []
    }

    /// Sem rede e com o lote no fim: volta ao começo dele em vez de ficar vazio.
    mutating func reiniciar(agora: Date) {
        cursorBase = 0
        inicio = agora
        revelados = []
    }

    // MARK: - Persistência

    /// Uma configuração do widget = um conjunto de leis. A chave não depende da
    /// ordem em que foram escolhidas; vazio quer dizer todas.
    static func chave(leis: [String]) -> String {
        let ordenadas = Set(leis).sorted()
        return ordenadas.isEmpty ? "todas" : ordenadas.joined(separator: "+")
    }

    private static func arquivo(chave: String) -> URL? {
        AppGroup.containerURL?
            .appending(path: "Widget", directoryHint: .isDirectory)
            .appending(path: "lote-\(chave).json")
    }

    static func carregar(chave: String) -> LoteDoWidget? {
        guard let url = arquivo(chave: chave), let dados = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(LoteDoWidget.self, from: dados)
    }

    func salvar(chave: String) {
        guard let url = Self.arquivo(chave: chave), let dados = try? JSONEncoder().encode(self) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? dados.write(to: url, options: .atomic)
    }
}
