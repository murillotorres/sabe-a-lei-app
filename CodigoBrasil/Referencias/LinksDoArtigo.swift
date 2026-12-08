import Foundation
import OSLog
import os

/// Um trecho do texto de um dispositivo que leva a outro lugar do app.
struct LinkNoTexto: Hashable, Sendable {
    let faixa: NSRange
    let destino: DestinoDoLink
}

/// Para onde um link leva — já confirmado: o artigo existe no livro.
enum DestinoDoLink: Hashable, Sendable {
    /// Um dispositivo do próprio artigo aberto: a tela só rola até ele.
    case noArtigoAberto(CaminhoDoDispositivo)
    /// Outro artigo (o resumo já mostra o caput na hora), talvez num dispositivo.
    case artigo(Artigo, leiSlug: String, dispositivo: CaminhoDoDispositivo?)
    /// "arts. 121 a 128": a tela mostra a lista para escolher.
    case intervalo(leiSlug: String, parte: String, de: Artigo, ate: Artigo)
    /// A lei inteira.
    case livro(slug: String)
}

/// Monta os links de um artigo em duas etapas: resolver (detectar as
/// referências de cada texto e decidir o destino, sem rede) e confirmar (ver no
/// livro salvo, ou na API, que o artigo citado existe). Referência sem destino
/// confirmado continua texto normal.
///
/// Se um dia a API mandar as referências prontas (`ReferenciaResolvida` tem o
/// formato para isso), só a primeira etapa deixa de rodar aqui.
enum LinksDoArtigo {
    /// As referências de cada texto do artigo, pela chave de `Ancoragem`.
    @concurrent
    static func resolver(
        textos: [TextoAncoravel], artigo: Artigo, dispositivos: [ArtigoDispositivo],
        leiSlug: String, catalogo: CatalogoDeNormas = .acervo
    ) async -> [String: [ReferenciaResolvida]] {
        guard let anoDaLei = catalogo.norma(slug: leiSlug)?.ano else { return [:] }
        var porChave: [String: [ReferenciaResolvida]] = [:]
        for texto in textos {
            let detectadas = DetectorDeReferencias.detectar(em: texto.texto)
            guard !detectadas.isEmpty else { continue }
            let contexto = ResolvedorDeReferencias.Contexto(
                leiSlug: leiSlug, parte: artigo.parte, artigoNumero: artigo.numero, chaveDoTexto: texto.chave,
                anoDoTexto: DetectorDeReferencias.anoDaRedacao(texto.texto) ?? anoDaLei, dispositivos: dispositivos
            )
            var resolvidas: [ReferenciaResolvida] = []
            for resultado in ResolvedorDeReferencias.resolver(detectadas, contexto: contexto, catalogo: catalogo) {
                switch resultado {
                case .resolvida(let referencia):
                    resolvidas.append(referencia)
                case .naoResolvida(let detectada, .normaForaDoAcervo(let norma)) where detectada.artigo != nil:
                    LogReferencias.foraDoAcervo(norma)
                case .naoResolvida:
                    break
                }
            }
            if !resolvidas.isEmpty { porChave[texto.chave] = resolvidas }
        }
        return porChave
    }

    /// Os links que não dependem de confirmação: dispositivos do próprio artigo
    /// e leis inteiras. Aparecem antes dos outros.
    static func imediatos(_ resolvidas: [String: [ReferenciaResolvida]]) -> [String: [LinkNoTexto]] {
        montar(resolvidas) { destinoImediato($0) }
    }

    /// Confirma, uma vez por destino, que os artigos citados existem e monta todos os links.
    static func confirmar(_ resolvidas: [String: [ReferenciaResolvida]], artigoAberto: Artigo) async -> [String: [LinkNoTexto]] {
        let alvos = Set(resolvidas.values.flatMap { $0.map(\.alvo) }).filter { destinoImediato($0) == nil }
        var confirmados: [AlvoDaReferencia: DestinoDoLink] = [:]
        await withTaskGroup(of: (AlvoDaReferencia, DestinoDoLink?).self) { grupo in
            for alvo in alvos {
                grupo.addTask { (alvo, await confirmar(alvo, artigoAberto: artigoAberto)) }
            }
            for await (alvo, destino) in grupo {
                if let destino { confirmados[alvo] = destino }
            }
        }
        return montar(resolvidas) { destinoImediato($0) ?? confirmados[$0] }
    }

    // MARK: Interno

    private static func montar(
        _ resolvidas: [String: [ReferenciaResolvida]], destino: (AlvoDaReferencia) -> DestinoDoLink?
    ) -> [String: [LinkNoTexto]] {
        var links: [String: [LinkNoTexto]] = [:]
        for (chave, referencias) in resolvidas {
            let doTexto = referencias.compactMap { referencia in
                destino(referencia.alvo).map { LinkNoTexto(faixa: referencia.faixa, destino: $0) }
            }
            if !doTexto.isEmpty { links[chave] = doTexto }
        }
        return links
    }

    private static func destinoImediato(_ alvo: AlvoDaReferencia) -> DestinoDoLink? {
        switch alvo.artigo {
        case .aberto?:
            return .noArtigoAberto(alvo.dispositivo ?? CaminhoDoDispositivo(passos: [.caput], ate: nil))
        case nil:
            return Livro.porSlug(alvo.leiSlug) == nil ? nil : .livro(slug: alvo.leiSlug)
        default:
            return nil
        }
    }

    private static func confirmar(_ alvo: AlvoDaReferencia, artigoAberto: Artigo) async -> DestinoDoLink? {
        let indice = IndiceDeArtigos.shared
        switch alvo.artigo {
        case .numero(let numero)?:
            guard let artigo = await indice.artigo(leiSlug: alvo.leiSlug, parte: alvo.parte, numero: numero) else { return nil }
            if artigo.id == artigoAberto.id {
                return .noArtigoAberto(alvo.dispositivo ?? CaminhoDoDispositivo(passos: [.caput], ate: nil))
            }
            return .artigo(artigo, leiSlug: alvo.leiSlug, dispositivo: alvo.dispositivo)
        case .intervalo(let de, let ate)?:
            async let primeiro = indice.artigo(leiSlug: alvo.leiSlug, parte: alvo.parte, numero: de)
            async let ultimo = indice.artigo(leiSlug: alvo.leiSlug, parte: alvo.parte, numero: ate)
            guard let primeiro = await primeiro, let ultimo = await ultimo, primeiro.ordem < ultimo.ordem else { return nil }
            return .intervalo(leiSlug: alvo.leiSlug, parte: alvo.parte, de: primeiro, ate: ultimo)
        case .vizinho(let direcao)?:
            guard let artigo = await indice.vizinho(
                leiSlug: alvo.leiSlug, parte: alvo.parte, ordem: artigoAberto.ordem, direcao: direcao
            ) else { return nil }
            return .artigo(artigo, leiSlug: alvo.leiSlug, dispositivo: alvo.dispositivo)
        case .aberto?, nil:
            return nil
        }
    }
}

/// Artigos citados já procurados, para cada destino ser consultado uma vez por
/// execução do app — voltar a um artigo ou citar o mesmo artigo de novo não
/// repete a consulta. Usa o livro salvo no aparelho quando há; senão, a API.
actor IndiceDeArtigos {
    static let shared = IndiceDeArtigos()

    private enum Chave: Hashable {
        case numero(leiSlug: String, parte: String, numero: String)
        case vizinho(leiSlug: String, parte: String, ordem: Int, direcao: Direcao)
    }

    /// `.some(nil)`: a consulta respondeu que o artigo não existe.
    private var conhecidos: [Chave: Artigo?] = [:]
    private var emAndamento: [Chave: Task<Artigo??, Never>] = [:]

    func artigo(leiSlug: String, parte: String, numero: String) async -> Artigo? {
        await consultar(.numero(leiSlug: leiSlug, parte: parte, numero: numero)) {
            let encontrados = try await RepositorioDeLivros.porNumero(
                leiSlug: leiSlug, parte: ParteConstitucional(rawValue: parte) ?? .permanente, numero: numero
            )
            // Uma API sem o filtro por número devolveria o livro inteiro.
            return encontrados.first { $0.numero == numero }
        }
    }

    /// O artigo antes/depois do de `ordem` ("artigo anterior").
    func vizinho(leiSlug: String, parte: String, ordem: Int, direcao: Direcao) async -> Artigo? {
        await consultar(.vizinho(leiSlug: leiSlug, parte: parte, ordem: ordem, direcao: direcao)) {
            guard direcao == .seguinte || ordem > 1 else { return nil }
            let faixa = direcao == .anterior ? max(1, ordem - 3)...(ordem - 1) : (ordem + 1)...(ordem + 3)
            let artigos = try await RepositorioDeLivros.artigos(
                leiSlug: leiSlug, parte: ParteConstitucional(rawValue: parte) ?? .permanente, ordens: faixa
            ).filter { $0.numero != "Preâmbulo" }
            return direcao == .anterior
                ? artigos.filter { $0.ordem < ordem }.max { $0.ordem < $1.ordem }
                : artigos.filter { $0.ordem > ordem }.min { $0.ordem < $1.ordem }
        }
    }

    /// Os artigos de "arts. 121 a 128", na ordem da lei — no máximo `limite`.
    func intervalo(leiSlug: String, parte: String, de: Artigo, ate: Artigo, limite: Int = 300) async throws -> [Artigo] {
        let ultimo = min(ate.ordem, de.ordem + limite - 1)
        guard ultimo >= de.ordem else { return [] }
        return try await RepositorioDeLivros.artigos(
            leiSlug: leiSlug, parte: ParteConstitucional(rawValue: parte) ?? .permanente, ordens: de.ordem...ultimo
        )
    }

    private func consultar(_ chave: Chave, _ busca: @escaping @Sendable () async throws -> Artigo?) async -> Artigo? {
        if let conhecido = conhecidos[chave] { return conhecido }
        if let tarefa = emAndamento[chave] { return await tarefa.value ?? nil }

        let tarefa = Task<Artigo??, Never> {
            do {
                return .some(try await busca())
            } catch APIError.server(_, let status) where status == 404 {
                // A lei não existe na API (ainda não publicada): para esta execução, sem link.
                return .some(nil)
            } catch {
                // Sem rede, por exemplo: não guarda, tenta de novo na próxima vez.
                return nil
            }
        }
        emAndamento[chave] = tarefa
        let resultado = await tarefa.value
        emAndamento[chave] = nil
        if let resultado { conhecidos[chave] = resultado }
        return resultado ?? nil
    }
}

/// Leis citadas com artigo que não estão no acervo — para decidir o que
/// incluir. No Console: subsystem `com.murillotorres.codigobrasil`, category
/// `Referencias`. Cada lei aparece uma vez por execução.
enum LogReferencias {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "CodigoBrasil", category: "Referencias")
    private static let registradas = OSAllocatedUnfairLock(initialState: Set<String>())

    static func foraDoAcervo(_ norma: String) {
        guard registradas.withLock({ $0.insert(norma).inserted }) else { return }
        logger.info("Lei citada fora do acervo: \(norma, privacy: .public)")
    }
}
