import Foundation

// MARK: - Catálogo

/// Como uma lei do acervo é citada em outros textos: tipo e número do ato, ano,
/// nomes por extenso e siglas.
struct IdentificacaoDaNorma: Sendable {
    let slug: String
    let tipo: NormaCitada.Tipo
    /// Número do ato, só dígitos ("10406"). A Constituição não tem.
    let numero: String?
    /// Ano do ato. Citado pelo nome ou pela sigla num texto mais antigo, é
    /// outra lei de mesmo nome: o "Código Civil" da CLT de 1943 é o de 1916.
    let ano: Int
    /// Nomes normalizados (minúsculas, sem acento): "codigo de processo civil".
    let nomes: [String]
    let siglas: [String]
}

/// As leis do acervo, para saber qual delas um texto cita (ver `CatalogoDeNormas.acervo`).
struct CatalogoDeNormas: Sendable {
    let normas: [IdentificacaoDaNorma]

    func norma(slug: String) -> IdentificacaoDaNorma? {
        normas.first { $0.slug == slug }
    }

    var constituicao: IdentificacaoDaNorma? {
        normas.first { $0.tipo == .constituicao }
    }

    /// A lei do acervo que a citação designa — `nil` se ela não está no app ou
    /// se a citação não basta para ter certeza.
    func identificar(_ citada: NormaCitada, anoDoTexto: Int) -> IdentificacaoDaNorma? {
        if citada.adct { return constituicao }
        if citada.anterior { return nil }

        // Pelo número, o ato é um só ("Lei nº 8.078" é o CDC em qualquer texto).
        if let numero = citada.numero {
            guard let norma = normas.first(where: { $0.numero == numero && $0.tipo == citada.tipo }) else { return nil }
            if let ano = citada.ano, ano != norma.ano { return nil }
            return norma
        }

        let candidata: IdentificacaoDaNorma?
        if let sigla = citada.sigla {
            candidata = normas.first { $0.siglas.contains(sigla) }
        } else if let nome = citada.nome {
            candidata = normas.first { $0.nomes.contains(nome) }
        } else {
            candidata = nil
        }
        guard let norma = candidata else { return nil }
        if let ano = citada.ano { return ano == norma.ano ? norma : nil }
        // Pelo nome, é a lei que já existia quando o texto foi escrito.
        return anoDoTexto >= norma.ano ? norma : nil
    }
}

// MARK: - Resolução

/// Decide para onde cada referência detectada leva, com o contexto do texto em
/// que ela aparece: a lei e o artigo abertos, o dispositivo, o ano da redação.
///
/// Referência sem destino seguro — lei fora do acervo, artigo ambíguo no ADCT,
/// trecho de outra lei entre aspas, dispositivo que não existe no artigo —
/// fica de fora, e o texto continua normal.
enum ResolvedorDeReferencias {
    /// O texto em que as referências aparecem.
    struct Contexto: Sendable {
        let leiSlug: String
        /// "permanente" ou "adct".
        let parte: String
        let artigoNumero: String
        /// Chave do texto (`Ancoragem`): "caput", "§ 1º>II".
        let chaveDoTexto: String
        /// Ano da redação do texto (`DetectorDeReferencias.anoDaRedacao`) ou da lei.
        let anoDoTexto: Int
        /// Dispositivos do artigo aberto, para as referências a ele mesmo.
        let dispositivos: [ArtigoDispositivo]
    }

    enum Motivo: Error, Equatable, Sendable {
        /// A lei citada não está no app — vale registrar.
        case normaForaDoAcervo(String)
        /// Ambígua, de outra lei não identificável, de um trecho citado, ou o
        /// próprio texto.
        case semDestino
    }

    enum Resultado: Equatable, Sendable {
        case resolvida(ReferenciaResolvida)
        case naoResolvida(ReferenciaDetectada, Motivo)
    }

    /// No ADCT, "art. 74" sem dizer a lei pode ser do próprio ADCT ou do texto
    /// permanente; acima do último artigo do ADCT, só pode ser do permanente.
    /// (Se uma emenda acrescentar artigos ao ADCT, atualizar.)
    static let ultimoArtigoDoADCT = 138

    static func resolver(
        _ referencias: [ReferenciaDetectada], contexto: Contexto, catalogo: CatalogoDeNormas
    ) -> [Resultado] {
        guard !referencias.isEmpty else { return [] }
        let localizador = LocalizadorDeDispositivo(dispositivos: contexto.dispositivos)
        return referencias.map { resolver($0, contexto: contexto, catalogo: catalogo, localizador: localizador) }
    }

    private static func resolver(
        _ referencia: ReferenciaDetectada, contexto: Contexto,
        catalogo: CatalogoDeNormas, localizador: LocalizadorDeDispositivo
    ) -> Resultado {
        let lei: (slug: String, parte: String)
        switch leiDa(referencia, contexto: contexto, catalogo: catalogo) {
        case .success(let valor): lei = valor
        case .failure(let motivo): return .naoResolvida(referencia, motivo)
        }

        func resolvida(_ artigo: ArtigoDoAlvo?, _ dispositivo: CaminhoDoDispositivo?) -> Resultado {
            .resolvida(ReferenciaResolvida(
                faixa: referencia.faixa,
                alvo: AlvoDaReferencia(leiSlug: lei.slug, parte: lei.parte, artigo: artigo, dispositivo: dispositivo)
            ))
        }

        // No próprio artigo: só existe se o dispositivo existe (e não é o próprio texto).
        func noArtigoAberto() -> Resultado {
            guard let caminho = referencia.dispositivo,
                  let concreto = localizador.caminhoConcreto(caminho, perto: contexto.chaveDoTexto),
                  localizador.chaves(concreto) != [contexto.chaveDoTexto] else {
                return .naoResolvida(referencia, .semDestino)
            }
            return resolvida(.aberto, concreto)
        }

        // Em outro artigo, o dispositivo é procurado quando ele abrir; relativo não dá.
        func emOutroArtigo(_ artigo: ArtigoDoAlvo) -> Resultado {
            if referencia.dispositivo?.passos.contains(where: { if case .relativo = $0 { true } else { false } }) == true {
                return .naoResolvida(referencia, .semDestino)
            }
            return resolvida(artigo, referencia.dispositivo)
        }

        let mesmaParte = lei.slug == contexto.leiSlug && lei.parte == contexto.parte
        guard let artigo = referencia.artigo else {
            // Só a lei. Citar a própria lei aberta não leva a lugar nenhum.
            guard lei.slug != contexto.leiSlug else { return .naoResolvida(referencia, .semDestino) }
            return resolvida(nil, nil)
        }

        switch artigo {
        case .numero(let numero):
            return mesmaParte && numero == contexto.artigoNumero ? noArtigoAberto() : emOutroArtigo(.numero(numero))
        case .intervalo(let de, let ate):
            if de == ate {
                return mesmaParte && de == contexto.artigoNumero ? noArtigoAberto() : emOutroArtigo(.numero(de))
            }
            guard referencia.dispositivo == nil else { return .naoResolvida(referencia, .semDestino) }
            return resolvida(.intervalo(de: de, ate: ate), nil)
        case .relativo(let direcao):
            guard mesmaParte else { return .naoResolvida(referencia, .semDestino) }
            return emOutroArtigo(.vizinho(direcao))
        case .atual:
            guard mesmaParte else { return .naoResolvida(referencia, .semDestino) }
            return noArtigoAberto()
        }
    }

    /// De que lei (e parte dela) é a referência.
    private static func leiDa(
        _ referencia: ReferenciaDetectada, contexto: Contexto, catalogo: CatalogoDeNormas
    ) -> Result<(slug: String, parte: String), Motivo> {
        let constituicao = catalogo.constituicao?.slug
        let ehConstituicao = contexto.leiSlug == constituicao

        switch referencia.diploma {
        case .implicito:
            // Num texto de outra lei citado entre aspas, "art. 5º" é da outra lei.
            guard !referencia.emCitacao else { return .failure(.semDestino) }
            guard ehConstituicao, contexto.parte == "adct" else { return .success((contexto.leiSlug, contexto.parte)) }
            switch referencia.artigo {
            case .numero(let numero)?, .intervalo(let numero, _)?:
                guard let valor = Int(numero.prefix { $0.isNumber }), valor > ultimoArtigoDoADCT else {
                    return .failure(.semDestino)
                }
                return .success((contexto.leiSlug, "permanente"))
            default:
                // "artigo anterior", "§ 2º deste artigo": do próprio ADCT.
                return .success((contexto.leiSlug, "adct"))
            }

        case .proprio(let parte):
            guard !referencia.emCitacao else { return .failure(.semDestino) }
            switch parte {
            case .mesma: return .success((contexto.leiSlug, contexto.parte))
            case .permanente: return .success((contexto.leiSlug, "permanente"))
            case .adct: return ehConstituicao ? .success((contexto.leiSlug, "adct")) : .failure(.semDestino)
            }

        case .norma(let norma):
            guard let identificada = catalogo.identificar(norma, anoDoTexto: contexto.anoDoTexto) else {
                let foraDoAcervo = norma.tipo != .outro && (norma.numero != nil || norma.sigla != nil || norma.nome != nil)
                return .failure(foraDoAcervo ? .normaForaDoAcervo(norma.texto) : .semDestino)
            }
            return .success((identificada.slug, norma.adct ? "adct" : "permanente"))

        case .desconhecido:
            return .failure(.semDestino)
        }
    }
}

// MARK: - Dispositivos de um artigo

/// Acha, nos dispositivos de um artigo, os que um caminho citado designa
/// ("§ 2º", "inciso III do caput", "alínea a do inciso IV", "incisos I a V").
/// Devolve as chaves de `Ancoragem` — as mesmas dos grifos.
struct LocalizadorDeDispositivo: Sendable {
    private let dispositivos: [ArtigoDispositivo]
    private let porId: [Int: ArtigoDispositivo]
    private let chavePorId: [Int: String]
    private let idPorChave: [String: Int]

    init(dispositivos: [ArtigoDispositivo]) {
        self.dispositivos = dispositivos
        porId = Dictionary(dispositivos.map { ($0.id, $0) }, uniquingKeysWith: { primeiro, _ in primeiro })
        let textos = Ancoragem.textos(caput: "", dispositivos: dispositivos)
        let pares = textos.compactMap { texto in texto.dispositivoId.map { ($0, texto.chave) } }
        chavePorId = Dictionary(pares, uniquingKeysWith: { primeiro, _ in primeiro })
        idPorChave = Dictionary(pares.map { ($1, $0) }, uniquingKeysWith: { primeiro, _ in primeiro })
    }

    /// As chaves que o caminho designa, em ordem de leitura (várias num
    /// intervalo); vazio se não existir. `perto`: a chave do texto que cita —
    /// "inciso III" dentro de um inciso de parágrafo é o do mesmo parágrafo.
    func chaves(_ caminho: CaminhoDoDispositivo, perto: String? = nil) -> [String] {
        guard let alvo = localizar(caminho, perto: perto) else { return [] }
        guard let dispositivos = alvo else { return [Ancoragem.chaveDoCaput] }
        return dispositivos.compactMap { chavePorId[$0.id] }
    }

    /// O mesmo caminho escrito a partir da raiz e sem passos relativos ("inciso
    /// anterior" vira "inciso III") — para valer fora do texto que cita.
    func caminhoConcreto(_ caminho: CaminhoDoDispositivo, perto: String? = nil) -> CaminhoDoDispositivo? {
        guard let alvo = localizar(caminho, perto: perto) else { return nil }
        guard let dispositivos = alvo, let primeiro = dispositivos.first else {
            return CaminhoDoDispositivo(passos: [.caput], ate: nil)
        }
        var passos: [DispositivoCitado] = []
        var atual: ArtigoDispositivo? = primeiro
        var visitados: Set<Int> = []
        while let dispositivo = atual, visitados.insert(dispositivo.id).inserted {
            passos.insert(Self.citado(dispositivo), at: 0)
            atual = dispositivo.parentId.flatMap { porId[$0] }
        }
        let ate = dispositivos.count > 1 ? dispositivos.last.map(Self.citado) : nil
        return CaminhoDoDispositivo(passos: passos, ate: ate)
    }

    /// O rótulo legível de uma chave ("§ 2º", "inciso IV", "alínea a").
    func descricao(daChave chave: String) -> String? {
        guard let id = idPorChave[chave], let dispositivo = porId[id] else { return nil }
        return Self.citado(dispositivo).descricao
    }

    // MARK: Interno

    /// `nil` = não existe; `.some(nil)` = o caput; senão, os dispositivos.
    private func localizar(_ caminho: CaminhoDoDispositivo, perto: String?) -> [ArtigoDispositivo]?? {
        var passos = caminho.passos[...]
        var doCaput = false
        if passos.first == .caput {
            doCaput = true
            passos = passos.dropFirst()
            guard !passos.isEmpty else { return .some(nil) }
        }
        guard let primeiro = passos.first else { return nil }

        var atual: ArtigoDispositivo
        if case .relativo(let tipo, let direcao) = primeiro {
            guard let vizinho = vizinho(de: perto, tipo: tipo, direcao: direcao) else { return nil }
            atual = vizinho
        } else {
            let escopos = doCaput ? [raiz] : escoposDeBusca(perto: perto)
            guard let achado = primeiroUnico(primeiro, em: escopos) else { return nil }
            atual = achado
        }
        for passo in passos.dropFirst() {
            guard let filho = unico(passo, em: filhos(de: atual.id)) else { return nil }
            atual = filho
        }

        guard let ate = caminho.ate else { return .some([atual]) }
        let irmaos = filhos(de: atual.parentId).filter { $0.tipo == atual.tipo }
        guard let inicio = irmaos.firstIndex(where: { $0.id == atual.id }),
              let fim = irmaos.firstIndex(where: { casa(ate, $0, estrito: true) }), fim >= inicio else {
            return .some([atual])
        }
        return .some(Array(irmaos[inicio...fim]))
    }

    private var raiz: [ArtigoDispositivo] { filhos(de: nil) }

    private func filhos(de pai: Int?) -> [ArtigoDispositivo] {
        dispositivos.filter { $0.parentId == pai }
    }

    /// Onde procurar um dispositivo citado sem caminho completo: primeiro perto
    /// do texto que cita (os filhos dele, os irmãos, os dos antepassados), depois
    /// a raiz do artigo, por fim o artigo inteiro.
    private func escoposDeBusca(perto chave: String?) -> [[ArtigoDispositivo]] {
        var escopos: [[ArtigoDispositivo]] = []
        if let chave, let id = idPorChave[chave], let atual = porId[id] {
            escopos.append(filhos(de: atual.id))
            var pai = atual.parentId
            var visitados: Set<Int> = []
            while let id = pai, visitados.insert(id).inserted {
                escopos.append(filhos(de: id))
                pai = porId[id]?.parentId
            }
        }
        escopos.append(raiz)
        escopos.append(dispositivos)
        return escopos
    }

    /// No primeiro escopo em que aparece, o dispositivo precisa ser único.
    private func primeiroUnico(_ passo: DispositivoCitado, em escopos: [[ArtigoDispositivo]]) -> ArtigoDispositivo? {
        for escopo in escopos {
            let estritos = escopo.filter { casa(passo, $0, estrito: true) }
            if estritos.count == 1 { return estritos[0] }
            if estritos.count > 1 { return nil }
            let aproximados = escopo.filter { casa(passo, $0, estrito: false) }
            if aproximados.count == 1 { return aproximados[0] }
            if aproximados.count > 1 { return nil }
        }
        return nil
    }

    private func unico(_ passo: DispositivoCitado, em candidatos: [ArtigoDispositivo]) -> ArtigoDispositivo? {
        primeiroUnico(passo, em: [candidatos])
    }

    /// "inciso anterior" no texto do inciso IV (ou de uma alínea dele) é o III.
    private func vizinho(de chave: String?, tipo: TipoDeDispositivo, direcao: Direcao) -> ArtigoDispositivo? {
        guard let chave, let id = idPorChave[chave] else { return nil }
        var atual = porId[id]
        var visitados: Set<Int> = []
        while let dispositivo = atual, dispositivo.tipo != tipo.rawValue, visitados.insert(dispositivo.id).inserted {
            atual = dispositivo.parentId.flatMap { porId[$0] }
        }
        guard let referencia = atual, referencia.tipo == tipo.rawValue else { return nil }
        let irmaos = filhos(de: referencia.parentId).filter { $0.tipo == referencia.tipo }
        guard let indice = irmaos.firstIndex(where: { $0.id == referencia.id }) else { return nil }
        let alvo = direcao == .anterior ? indice - 1 : indice + 1
        return irmaos.indices.contains(alvo) ? irmaos[alvo] : nil
    }

    /// `estrito`: só o mesmo tipo. Sem ele, "item I" acha o inciso I e "inciso
    /// 1" acha o item 1 — leis antigas misturam os nomes.
    private func casa(_ passo: DispositivoCitado, _ dispositivo: ArtigoDispositivo, estrito: Bool) -> Bool {
        let rotulo = Self.rotuloNormalizado(dispositivo)
        switch passo {
        case .paragrafo(let numero):
            return dispositivo.tipo == "paragrafo" && rotulo == numero
        case .paragrafoUnico:
            return dispositivo.tipo == "paragrafo" && rotulo == "unico"
        case .inciso(let valor):
            return (dispositivo.tipo == "inciso" || (!estrito && dispositivo.tipo == "item")) && rotulo == valor
        case .alinea(let letra):
            return dispositivo.tipo == "alinea" && rotulo == letra
        case .item(let valor):
            return (dispositivo.tipo == "item" || (!estrito && dispositivo.tipo == "inciso")) && rotulo == valor
        case .caput, .relativo:
            return false
        }
    }

    /// O rótulo do banco no formato de `DispositivoCitado`: "§ 10º" → "10",
    /// "§ 1º-A" → "1-A", "Parágrafo único" → "unico", "a)" → "a".
    static func rotuloNormalizado(_ dispositivo: ArtigoDispositivo) -> String {
        var rotulo = dispositivo.rotulo.trimmingCharacters(in: .whitespaces)
        switch dispositivo.tipo {
        case "paragrafo":
            if rotulo.range(of: "único", options: [.caseInsensitive, .diacriticInsensitive]) != nil { return "unico" }
            rotulo = rotulo.filter { !"§º°ª ".contains($0) }
            return rotulo.uppercased()
        case "alinea":
            return rotulo.trimmingCharacters(in: CharacterSet(charactersIn: ")")).lowercased()
        default:
            return rotulo.replacingOccurrences(of: " ", with: "").uppercased()
        }
    }

    private static func citado(_ dispositivo: ArtigoDispositivo) -> DispositivoCitado {
        let rotulo = rotuloNormalizado(dispositivo)
        switch dispositivo.tipo {
        case "paragrafo": return rotulo == "unico" ? .paragrafoUnico : .paragrafo(rotulo)
        case "inciso": return .inciso(rotulo)
        case "alinea": return .alinea(rotulo)
        default: return .item(rotulo)
        }
    }
}

extension DispositivoCitado {
    /// Como se escreve no texto: "§ 2º", "parágrafo único", "inciso IV", "alínea a".
    var descricao: String {
        switch self {
        case .caput: "caput"
        case .paragrafo(let numero):
            // Até o nono, ordinal ("§ 2º", "§ 1º-A"); do décimo em diante, cardinal ("§ 10").
            Self.descricaoDoParagrafo(numero)
        case .paragrafoUnico: "parágrafo único"
        case .inciso(let valor): "inciso \(valor)"
        case .alinea(let letra): "alínea \(letra)"
        case .item(let valor): "item \(valor)"
        case .relativo(let tipo, let direcao): "\(tipo.rawValue) \(direcao.rawValue)"
        }
    }

    private static func descricaoDoParagrafo(_ numero: String) -> String {
        let partes = numero.split(separator: "-", maxSplits: 1)
        let base = partes.first.map(String.init) ?? numero
        let letra = partes.count > 1 ? "-\(partes[1])" : ""
        let ordinal = (Int(base) ?? 10) < 10 ? "º" : ""
        return "§ \(base)\(ordinal)\(letra)"
    }
}
