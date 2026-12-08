import Foundation

/// Reconhece, num texto de lei, as referências a artigos, dispositivos e leis:
/// "art. 23", "arts. 121 a 128", "§ 1º do art. 5º", "art. 5º, XXXIX, da
/// Constituição Federal", "Lei nº 13.709/2018", "inciso anterior"…
///
/// Só há referência quando uma palavra a introduz (art., §, inciso, alínea,
/// Lei, Código, CF…): número solto — "30 dias", "R$ 5.000", "ano de 1988" —
/// nunca é. A detecção também não decide para onde a referência leva: isso é
/// do `ResolvedorDeReferencias`, que conhece as leis do app e o artigo aberto.
///
/// Cada alvo vira um trecho próprio: em "arts. 46, 47 e 48" são três ("arts.
/// 46", "47", "48"); quando o grupo tem um alvo só, o trecho inclui a lei
/// ("art. 121 do Código Penal").
enum DetectorDeReferencias {
    static func detectar(em texto: String) -> [ReferenciaDetectada] {
        guard !texto.isEmpty else { return [] }
        var analise = Analise(texto)
        return analise.executar()
    }

    /// Ano da redação do texto pelas notas do Planalto — "(Redação dada pela
    /// Lei nº 13.467, de 2017)", "(Incluído pela Emenda Constitucional nº 42, de
    /// 19.12.2003)". `nil` = texto original da lei.
    ///
    /// Serve para saber qual "Código de Processo Civil" o texto cita: na CLT de
    /// 1943 é o CPC de 1939, não o de 2015.
    static func anoDaRedacao(_ texto: String) -> Int? {
        let ns = texto as NSString
        var maior: Int?
        for nota in Padroes.notaDeRedacao.matches(in: texto, range: NSRange(location: 0, length: ns.length)) {
            for ano in Padroes.ano.matches(in: texto, range: nota.range) {
                if let valor = Int(ns.substring(with: ano.range)) { maior = max(maior ?? valor, valor) }
            }
        }
        return maior
    }
}

// MARK: - Padrões

/// Pedaços de expressão regular (ICU) usados pela análise. `E` é espaço,
/// inclusive o não separável que aparece nos textos do Planalto.
private enum Padroes {
    static let E = #"[\s\u00A0]"#
    private static let ordinal = #"(?:\.?[\s\u00A0]?[º°ª]|o(?![\p{L}\d]))"#
    private static let sufixo = #"(?:[-‐‑–—]([A-Z])(?![\p{L}\d]))"#
    private static let fimDaPalavra = #"(?![\p{L}])"#

    static func re(_ padrao: String) -> NSRegularExpression {
        // Padrões fixos: um erro aqui aparece no primeiro teste.
        try! NSRegularExpression(pattern: padrao)
    }

    /// Onde uma referência pode começar.
    static let gatilho = re(
        #"(?<![\p{L}\d])(?:(?i:arts?\.|artigos?(?![\p{L}])|par[áa]grafos?(?![\p{L}])|incisos?(?![\p{L}])|inc\.|al[ií]neas?(?![\p{L}])|letras?(?![\p{L}])|ite(?:m|ns)(?![\p{L}])|caput(?![\p{L}]))"#
        + #"|§|n[º°]s?\.?(?=[\s\u00A0]*[IVXLC])|Lei(?![\p{L}])|LEI(?![\p{L}])|Decreto|Medida[\s\u00A0]+Provis|Emenda[\s\u00A0]+Constitucional"#
        + #"|C[óo]digo|Consolida[çc][ãa]o|Constitui[çc][ãa]o|Estatuto|Ato[\s\u00A0]+das"#
        + #"|(?:CRFB|CPPM|CPP|CPM|CPC|CP|CF|CC|CTN|CDC|CLT|CTB|ECA|LINDB|LEP|ADCT|LC|DL|MP|EC|Del|DEL)(?![\p{L}]))"#
    )

    // Artigos
    /// "art.", "arts.", "artigo", "artigos" — grupos 2 ou 4 dizem se é plural.
    static let palavraArtigo = re(#"(?i:(art)(s)?\.|(artigo)(s)?(?![\p{L}]))[\s\u00A0]*"#)
    /// "5º", "1.010", "103-A", "1º-A" — grupo 1 número, grupo 2 letra.
    static let numeroDeArtigo = re(#"(\d{1,3}(?:\.\d{3})+|\d+)"# + ordinal + "?" + sufixo + #"?(?!\d)"#)
    static let intervaloDeArtigos = re(E + #"+(?:a|ao|até)"# + E + #"+(?:o"# + E + #"+)?(?:(?i:arts?\.|artigos?)"# + E + "*)?")
    static let eSeguintes = re(E + "+e" + E + #"+(?:seguintes|ss\.)"# + fimDaPalavra)
    static let possessivo = re(E + "+e" + E + #"+(?:seu|sua|seus|suas|respectiv[oa]s?)"# + E + "+")
    static let artigoRelativo = re(#"(?i:artigo[\s\u00A0]+(?:imediatamente[\s\u00A0]+)?(anterior|antecedente|precedente|seguinte|subsequente|subseqüente))"# + fimDaPalavra)
    static let esteArtigo = re(E + #"*,?"# + E + #"+(?i:(?:dest[ea]|nest[ea]|d[oa][\s\u00A0]+presente|n[oa][\s\u00A0]+presente)[\s\u00A0]+artigo)"# + fimDaPalavra + #"(?![\s\u00A0]*\d)"#)
    static let mesmoArtigo = re(#"(?i:(?:mesmo|referido|citado|aludido|precitado)[\s\u00A0]+artigo)"# + fimDaPalavra + #"(?![\s\u00A0]*\d)"#)

    // Dispositivos
    static let paragrafoUnico = re(#"(?:(?i:par[áa]grafo)|§)[\s\u00A0]*(?i:[úu]nico)"# + fimDaPalavra)
    /// "único" depois de "§" ("§ único").
    static let unico = re(#"(?i:[úu]nico)"# + fimDaPalavra)
    /// Grupo 1: "parágrafos" (plural por extenso).
    static let palavraParagrafo = re(#"(?:§§?|(?i:par[áa]grafo(s)?)(?![\p{L}]))[\s\u00A0]*"#)
    static let valorParagrafo = re(#"(\d+)"# + ordinal + "?" + sufixo + #"?(?!\d)"#)
    static let palavraInciso = re(#"(?:(?i:incisos?)(?![\p{L}])|(?i:inc)\.|n[º°]s?\.?)[\s\u00A0]*"#)
    static let romano = re(#"(?=[IVXLC])(C?(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3}))(?:[-‐‑–—]([A-Z]))?(?![\p{L}\d])"#)
    static let palavraAlinea = re(#"(?:(?i:al[ií]neas?)(?![\p{L}])|(?i:al)\.)[\s\u00A0]*"#)
    static let palavraLetra = re(#"(?i:letras?)(?![\p{L}])[\s\u00A0]*"#)
    /// Letra depois de "alínea": "a", "“b”", "c)".
    static let letra = re(#"["“'‘]?([a-z])["”'’]?\)?(?![\p{L}\d])"#)
    /// Letra sem a palavra "alínea" ("art. 146, III, d, da…"): entre aspas, ou
    /// seguida de pontuação — "a lei" não é alínea, e "e" solto é a conjunção
    /// ("do art. 997, e, se for o caso").
    static let letraSolta = re(
        #"(?:["“'‘]([a-z])["”'’]|(?!e[\s\u00A0,])([a-z])\)?(?=[\s\u00A0]*(?:[,;:.)]|$)|[\s\u00A0]+(?:e|ou)[\s\u00A0]+["“'‘]?[a-z]["”'’]?\)?[\s\u00A0]*(?:[,;:.)]|$)))(?![\p{L}\d])"#
    )
    static let palavraItem = re(#"(?i:ite(?:m|ns))(?![\p{L}])[\s\u00A0]*"#)
    static let valorItem = re(#"(\d+)(?![\d\p{L}])"#)
    static let caput = re(#"(?i:caput)"# + fimDaPalavra)
    /// "art. 74, II, b, segunda parte, do Código Penal": trecho do dispositivo, sem link próprio.
    static let parteDoDispositivo = re(#"(?i:(?:primeira|segunda|terceira|[úu]ltima)[\s\u00A0]+parte|in[\s\u00A0]+fine)"# + fimDaPalavra)
    static let dispositivoRelativo = re(#"(?i:(par[áa]grafo|inciso|al[ií]nea|item)[\s\u00A0]+(?:imediatamente[\s\u00A0]+)?(anterior|antecedente|precedente|seguinte|subsequente|subseqüente))"# + fimDaPalavra)

    // Separadores. Os grupos 1/2 marcam "e"/"ou": o último item de uma lista.
    static let separadorDeLista = re(E + #"*,"# + E + #"*(?:(e|ou)"# + E + #"+)?|"# + E + #"+(e|ou)"# + E + "+")
    static let separadorDeIntervalo = re(E + #"+(?:a|ao|até)"# + E + "+")
    /// Entre conjuntos de dispositivos citados juntos: "no caput e nos §§ 1º e 2º
    /// do art. 240", "incisos II e III, e §§ 1º e 2º". Grupos 1/2: "e"/"ou".
    static let separadorDeConjuntos = re(
        E + #"*,"# + E + #"*(?:(e|ou)"# + E + #"+)?(?:(?:no|na|nos|nas|o|a|os|as|ao|aos|à|às)"# + E + #"+)?|"#
        + E + #"+(e|ou)"# + E + #"+(?:(?:no|na|nos|nas|o|a|os|as|ao|aos|à|às)"# + E + "+)?"
    )
    /// Entre dispositivos de uma cadeia ("art. 5º, XXXIX"). Grupo 1: vírgula
    /// (aceita inciso/alínea sem a palavra); 2: "e"/"ou" depois da vírgula. Sem
    /// vírgula, só com a palavra ("art. 5º inciso XXXIX", "I e § 2º").
    static let separadorDeCadeia = re("(" + E + "*," + E + "*)((?:e|ou)" + E + "+)?|" + E + "+(?:(?:e|ou)" + E + "+)?")
    /// "do art.", "do inciso", "do caput" — de um dispositivo para o que o contém.
    static let conectorDePai = re(E + "*,?" + E + #"+(?:d[oa]s?)"# + E + "+")

    // Leis
    /// Grupo 1: "todos"/"ambos" (vale para as citações anteriores); grupo 2: o conector.
    static let conectorDeQualificador = re(E + "*,?" + E + #"*(?:(?i:(todos|todas|ambos|ambas))"# + E + #"+)?(?i:(d[oa]s?|dest[ea]s?|nest[ea]s?))"# + E + "+")
    /// Depois de "deste/desta": grupo 1 = Ato (ADCT), grupo 2 = Constituição.
    static let unidadePropria = re(
        #"(?i:(ato)(?:[\s\u00A0]+das[\s\u00A0]+disposi[çc][õo]es[\s\u00A0]+constitucionais[\s\u00A0]+transit[óo]rias)?|(constitui[çc][ãa]o)(?:[\s\u00A0]+federal)?"#
        + #"|c[óo]digo|lei[\s\u00A0]+complementar|lei|decreto[\s\u00A0]*-?[\s\u00A0]*lei|consolida[çc][ãa]o|estatuto|cap[íi]tulo|subse[çc][ãa]o|se[çc][ãa]o|t[íi]tulo|livro|parte|regulamento)"#
        + fimDaPalavra
    )
    static let presenteUnidade = re(#"(?i:presente[\s\u00A0]+(?:c[óo]digo|lei|consolida[çc][ãa]o|decreto[\s\u00A0]*-?[\s\u00A0]*lei|estatuto))"# + fimDaPalavra)
    static let anaforaDeNorma = re(
        #"(?i:(?:mesm[oa]|referid[oa]|citad[oa]|aludid[oa]|precitad[oa])[\s\u00A0]+(?:c[óo]digo|lei[\s\u00A0]+complementar|lei|decreto[\s\u00A0]*-?[\s\u00A0]*lei|consolida[çc][ãa]o|constitui[çc][ãa]o|estatuto|diploma|norma))"#
        + fimDaPalavra
    )
    /// Qualquer outra lei ou ato depois de "do/da": não identificável, mas
    /// mostra que o artigo NÃO é da lei aberta ("art. 48 da Lei nº 9.099…").
    static let normaGenerica = re(
        #"(?:(?i:leis?|decretos?|regulamento|regimento|resolu[çc][ãa]o|portaria|instru[çc][ãa]o|estatuto|c[óo]digo|consolida[çc][ãa]o|constitui[çc][ãa]o|emenda|medida|tratado|conven[çc][ãa]o|anexo|tabela|lista|norma|diploma|s[úu]mula|ato|protocolo|pacto|carta)(?![\p{L}])|[A-Z]{2,8}(?![\p{L}]))"#
    )
    static let adct = re(#"(?i:ato[\s\u00A0]+das[\s\u00A0]+disposi[çc][õo]es[\s\u00A0]+constitucionais[\s\u00A0]+transit[óo]rias)(?![\p{L}])|ADCT(?![\p{L}])"#)
    /// Grupo 1: "Federal"; 2: ano "/88"; 3: ano "de 1967".
    static let constituicao = re(
        #"Constitui[çc][ãa]o(?:[\s\u00A0]+(Federal))?(?:[\s\u00A0]+da[\s\u00A0]+Rep[úu]blica(?:[\s\u00A0]+Federativa[\s\u00A0]+do[\s\u00A0]+Brasil)?)?"#
        + #"(?:[\s\u00A0]*/[\s\u00A0]*(\d{4}|\d{2})(?!\d)|[\s\u00A0]+de[\s\u00A0]+(\d{4})(?!\d))?"#
    )
    /// Nome que continua depois de "Constituição" — "Estadual", "do Estado…": outra constituição.
    static let continuacaoDeNome = re(E + #"+(?:(?:de|do|da|dos|das)"# + E + #"+)?[A-ZÀ-Ú]"#)
    /// Grupo 1: palavra inicial; 2: o resto do nome; 3/4: ano; 5: "anterior".
    static let nomeDeCodigo = re(
        #"(C[óo]digo|Consolida[çc][ãa]o|Estatuto)((?:[\s\u00A0]+(?:(?:de|do|da|dos|das|e)[\s\u00A0]+){0,2}(?!(?:C[óo]digo|Consolida[çc][ãa]o|Constitui[çc][ãa]o|Estatuto|Lei|Decreto)(?![\p{L}]))[A-ZÀ-Ú][\p{L}]*)+)"#
        + #"(?:[\s\u00A0]*/[\s\u00A0]*(\d{4}|\d{2})(?!\d)|[\s\u00A0]+de[\s\u00A0]+(\d{4})(?!\d))?(?:[\s\u00A0]+(anterior|antigo|revogado)(?![\p{L}]))?"#
    )
    /// "Lei nº 8.078, de 11 de setembro de 1990", "Lei 13.709/18", "Decreto-Lei nº
    /// 2.848, de 1940". Grupo 1: tipo; 2: número; 3: ano "/18"; 4: ano "de 1990".
    static let normaNumerada = re(
        #"(Lei[\s\u00A0]+Complementar|Decreto[\s\u00A0]*[-‐‑–][\s\u00A0]*[Ll]ei|Decreto[\s\u00A0]+[Ll]ei|Del|DEL|Lei|LEI|Decreto|Medida[\s\u00A0]+Provis[óo]ria|Emenda[\s\u00A0]+Constitucional(?:[\s\u00A0]+de[\s\u00A0]+Revis[ãa]o)?|LC|DL|MP|EC)"#
        + #"[\s\u00A0]*(?:[nN](?:[\s\u00A0]*[º°o]|\.|(?=[\s\u00A0]+\d))[\s\u00A0]*[º°]?\.?[\s\u00A0]*)?(\d{1,3}(?:\.\d{3})+|\d+)(?:-\d+)?(?!\d)"#
        + #"(?:[\s\u00A0]*/[\s\u00A0]*(\d{4}|\d{2})(?!\d))?"#
        + #"(?:[\s\u00A0]*,?[\s\u00A0]*de[\s\u00A0]+(?:\d{1,2}[º°]?[\s\u00A0]+de[\s\u00A0]+\p{L}+[\s\u00A0]+de[\s\u00A0]+|\d{1,2}\.\d{1,2}\.)?(\d{4})(?!\d))?"#
        // Aposto: "– Código Civil", "(Código de Processo Civil)", "(CLT)" — é o mesmo ato.
        + #"(?:[\s\u00A0]*[-–—][\s\u00A0]*(?:C[óo]digo|Consolida[çc][ãa]o|Estatuto)[^,;.()]*|[\s\u00A0]*\((?:C[óo]digo|Consolida[çc][ãa]o|Estatuto|Lei|[A-Z]{2,8}(?![\p{L}]))[^)]*\))?"#
    )
    /// Grupo 1: sigla; 2: ano ("CF/88").
    static let sigla = re(#"(CRFB|CPPM|CPP|CPM|CPC|CP|CF|CC|CTN|CDC|CLT|CTB|ECA|LINDB|LEP)(?:[\s\u00A0]*/[\s\u00A0]*(\d{4}|\d{2})(?!\d))?(?![\p{L}\d])"#)
    static let espacoOuVirgula = re(E + "*,?" + E + "*")
    /// O que pode separar citações que dividem a mesma lei: ", e no", " e o", ", nos".
    static let soConectivos = re(
        E + #"*,?"# + E + #"*(?:(?:e|ou)"# + E + #"+)?(?:(?:no|na|nos|nas|o|a|os|as|ao|aos|à|às|do|da|dos|das|pelo|pela|pelos|pelas|em)"# + E + "+)?"
    )
    /// "(CLT)" logo depois do nome por extenso.
    static let siglaEntreParenteses = re(E + #"*\([\s\u00A0]*[A-Z]{2,8}[\s\u00A0]*\)"#)

    // Texto
    /// Início de um texto de outra lei citado entre aspas: “Art. 14. …”, “§ 2º …”.
    static let inicioDeCitacao = re(#"[“"][\s\u00A0]*(?:Art\.|§|Par[áa]grafo[\s\u00A0]+[úu]nico|[IVXLC]+[\s\u00A0]*[-–—]|[a-z]\))"#)
    static let notaDeRedacao = re(#"\((?i:reda[çc][ãa]o[\s\u00A0]+dada|inclu[ií]d[oa]|acrescid[oa]|acrescentad[oa]|renumerad[oa]|inserid[oa]|alterad[oa])[^)]*\)"#)
    static let ano = re(#"(?<!\d)(?:1[89]\d{2}|20\d{2})(?!\d)"#)
    /// Palavra (ou abreviatura) logo antes de um ponto.
    static let abreviatura = re(#"^(?i:arts?|n|inc|al|cf|p|pág|fls?|ex|obs)$"#)
}

// MARK: - Análise

private enum Distribuicao { case ambos, todos }

/// Um dispositivo lido do texto.
private struct DispositivoLido {
    var dispositivo: DispositivoCitado
    var ate: DispositivoCitado?
    var inicio: Int
    var fim: Int
}

/// Dispositivos lidos de uma vez ("incisos I e II"), com o que os separa do anterior.
private struct ConjuntoLido {
    var itens: [DispositivoLido]
    var fim: Int
}

/// Um alvo e o trecho que vira link.
private struct Folha {
    var inicio: Int
    var fim: Int
    var artigo: ArtigoCitado?
    var caminho: CaminhoDoDispositivo?
}

/// Tudo o que uma citação diz junto: "arts. 46, 47 e 48 do Código Penal" é um
/// grupo de três folhas com a mesma lei.
private struct Grupo {
    var inicio: Int
    var fim: Int
    var folhas: [Folha] = []
    var diploma: DiplomaCitado = .implicito
    var distribuicao: Distribuicao?
    /// Cita "art. N" pelo número (para "do mesmo artigo" e para os dispositivos soltos).
    var artigoExplicito: ArtigoCitado?
    /// "no § 2º", sem dizer de qual artigo.
    var dispositivoSolto = false
    /// "do mesmo artigo": o artigo é o da citação anterior.
    var mesmoArtigo = false
    /// "do mesmo Código", "da referida Lei": a lei é a da citação anterior.
    var anaforico = false
}

private struct Qualificador {
    var diploma: DiplomaCitado
    var fim: Int
    var distribuicao: Distribuicao?
    var anaforico = false
}

private struct Analise {
    private let ns: NSString
    private let s: String
    private let tamanho: Int
    private var grupos: [Grupo] = []
    private let finsDeFrase: [Int]

    init(_ texto: String) {
        let ns = NSString(string: texto)
        self.ns = ns
        self.s = ns as String
        self.tamanho = ns.length
        self.finsDeFrase = Analise.finsDeFrase(ns)
    }

    mutating func executar() -> [ReferenciaDetectada] {
        var pos = 0
        while pos < tamanho,
              let gatilho = Padroes.gatilho.firstMatch(
                in: s, options: [.withTransparentBounds], range: NSRange(location: pos, length: tamanho - pos)
              ) {
            let inicio = gatilho.range.location
            if let grupo = lerGrupo(em: inicio) {
                grupos.append(grupo)
                pos = max(grupo.fim, inicio + 1)
            } else {
                pos = inicio + max(gatilho.range.length, 1)
            }
        }
        distribuirQualificadores()
        compartilharArtigoEliptico()
        estenderQualificadoresElipticos()
        resolverAnaforas()
        descartarDispositivosAmbiguos()
        return montarReferencias()
    }

    // MARK: Utilidades

    private func casar(_ regex: NSRegularExpression, em pos: Int) -> NSTextCheckingResult? {
        guard pos <= tamanho else { return nil }
        return regex.firstMatch(
            in: s, options: [.anchored, .withTransparentBounds, .withoutAnchoringBounds],
            range: NSRange(location: pos, length: tamanho - pos)
        )
    }

    private func trecho(_ m: NSTextCheckingResult, _ grupo: Int) -> String? {
        let faixa = m.range(at: grupo)
        return faixa.location == NSNotFound ? nil : ns.substring(with: faixa)
    }

    private func fim(_ m: NSTextCheckingResult) -> Int { NSMaxRange(m.range) }

    private func temGrupo(_ m: NSTextCheckingResult, _ grupo: Int) -> Bool {
        m.range(at: grupo).location != NSNotFound
    }

    /// "1.010" → "1010"; com a letra: "1358-A".
    private func numeroNormalizado(_ numero: String, letra: String?) -> String {
        let digitos = numero.replacingOccurrences(of: ".", with: "")
        return letra.map { "\(digitos)-\($0.uppercased())" } ?? digitos
    }

    private func anoCompleto(_ texto: String?) -> Int? {
        guard let texto, let valor = Int(texto) else { return nil }
        guard texto.count == 2 else { return valor }
        // "13.709/18": dois dígitos até o ano corrente são deste século.
        let seculoAtual = Calendar(identifier: .gregorian).component(.year, from: Date()) % 100
        return valor <= seculoAtual ? 2000 + valor : 1900 + valor
    }

    /// Unidades que mostram que um número não é dispositivo nem artigo ("§ 1º a 3 dias").
    private func seguidoDeUnidade(_ pos: Int) -> Bool {
        guard pos < tamanho else { return false }
        let resto = ns.substring(from: pos).prefix(16).lowercased()
        let unidades = ["dias", "dia ", "anos", "ano ", "meses", "mês", "horas", "minutos", "vezes", "salários", "por cento", "%"]
        let aparado = resto.drop { $0 == " " || $0 == "\u{00A0}" }
        guard aparado.count < resto.count || resto.hasPrefix("%") else { return false }
        return unidades.contains { aparado.hasPrefix($0) }
    }

    private static func finsDeFrase(_ ns: NSString) -> [Int] {
        var fins: [Int] = []
        let tamanho = ns.length
        var i = 0
        while i < tamanho {
            let c = ns.character(at: i)
            if c == 0x3B || c == 0x3A { // ; :
                fins.append(i)
            } else if c == 0x2E, i + 2 < tamanho { // . seguido de espaço e maiúscula
                let depois = ns.character(at: i + 1)
                let inicioDaProxima = ns.substring(with: NSRange(location: i + 2, length: 1))
                if (depois == 0x20 || depois == 0xA0), inicioDaProxima.first.map({ $0.isUppercase || $0 == "§" }) == true {
                    var j = i
                    while j > 0, let u = UnicodeScalar(ns.character(at: j - 1)), CharacterSet.letters.contains(u) { j -= 1 }
                    let palavra = ns.substring(with: NSRange(location: j, length: i - j))
                    let ehAbreviatura = palavra.count == 1
                        || Padroes.abreviatura.firstMatch(in: palavra, range: NSRange(location: 0, length: (palavra as NSString).length)) != nil
                    if !ehAbreviatura { fins.append(i) }
                }
            }
            i += 1
        }
        return fins
    }

    private func mesmaFrase(_ a: Int, _ b: Int) -> Bool {
        let (menor, maior) = (min(a, b), max(a, b))
        return !finsDeFrase.contains { $0 >= menor && $0 < maior }
    }

    // MARK: Grupos

    private func lerGrupo(em inicio: Int) -> Grupo? {
        if let grupo = lerGrupoDeDispositivos(em: inicio) { return grupo }
        if let grupo = lerGrupoDeArtigos(em: inicio) { return grupo }
        if let grupo = lerArtigoRelativo(em: inicio) { return grupo }
        if let grupo = lerNormaSolta(em: inicio) { return grupo }
        return nil
    }

    /// "§ 1º do art. 23", "incisos I e II do caput deste artigo", "alínea a do
    /// inciso III", "parágrafo único do art. 10", "no § 2º".
    private func lerGrupoDeDispositivos(em inicio: Int) -> Grupo? {
        guard let primeiro = lerConjunto(em: inicio) else { return nil }
        var conjuntos: [(ConjuntoLido, filho: Bool)] = [(primeiro, false)]
        var pos = primeiro.fim
        // "incisos II e III, e §§ 1º e 2º…", "inciso I, alínea a, do art. 5º".
        while let sep = casar(Padroes.separadorDeConjuntos, em: pos) {
            // Só a vírgula sozinha: "§ 1º, II" é o inciso II do § 1º.
            let filho = !temGrupo(sep, 1) && !temGrupo(sep, 2) && !ns.substring(with: sep.range).contains { $0.isLetter }
            guard let outro = lerConjunto(em: fim(sep), aceitaSolto: filho) else { break }
            conjuntos.append((outro, filho))
            pos = outro.fim
        }

        // Os "pais": do inciso…, do § …, do caput, do art. N, do artigo anterior, deste artigo.
        var pais: [DispositivoCitado] = []
        var artigo: ArtigoCitado?
        var grupo = Grupo(inicio: inicio, fim: pos)
        repetir: while true {
            if let m = casar(Padroes.esteArtigo, em: pos) {
                artigo = .atual
                pos = fim(m)
                break
            }
            guard let conector = casar(Padroes.conectorDePai, em: pos) else { break }
            let q = fim(conector)
            if let m = casar(Padroes.caput, em: q) {
                pais.insert(.caput, at: 0)
                pos = fim(m)
                continue
            }
            if let pai = lerDispositivoUnico(em: q) {
                pais.insert(pai.dispositivo, at: 0)
                pos = pai.fim
                continue
            }
            if let m = casar(Padroes.artigoRelativo, em: q) {
                artigo = .relativo(direcao(trecho(m, 1)))
                grupo.artigoExplicito = artigo
                pos = fim(m)
                break
            }
            if let m = casar(Padroes.mesmoArtigo, em: q) {
                artigo = .atual
                grupo.mesmoArtigo = true
                pos = fim(m)
                break
            }
            if let palavra = casar(Padroes.palavraArtigo, em: q) {
                // "dos arts. 5º e 6º": não dá para distribuir os dispositivos; o
                // grupo de artigos é lido sozinho a partir do "arts.".
                guard !ehPlural(palavra), let numero = lerNumeroDeArtigo(em: fim(palavra)) else { return nil }
                artigo = .numero(numero.valor)
                grupo.artigoExplicito = artigo
                pos = numero.fim
                break
            }
            break repetir
        }

        if artigo == nil {
            // "seu parágrafo único", "respectivos §§": de um artigo citado antes — não se sabe qual.
            if precedidoDePossessivo(inicio) { return Grupo(inicio: inicio, fim: pos) }
            // Dispositivo de outra lei sem dizer o artigo ("§ 2º da Lei X"): não dá para ligar.
            if let qualificador = lerQualificador(em: pos) { return Grupo(inicio: inicio, fim: qualificador.fim) }
            grupo.dispositivoSolto = true
        } else if case .numero = artigo, let qualificador = lerQualificador(em: pos) {
            aplicar(qualificador, em: &grupo)
            pos = qualificador.fim
        }

        grupo.fim = pos
        grupo.folhas = montarFolhas(conjuntos, pais: pais, artigo: artigo ?? .atual, inicio: inicio)
        return grupo
    }

    /// "art. 23", "arts. 46, 47 e 48", "arts. 121 a 128", "art. 5º, XXXIX, da CF".
    private func lerGrupoDeArtigos(em inicio: Int) -> Grupo? {
        guard let palavra = casar(Padroes.palavraArtigo, em: inicio),
              var primeiro = lerElementoDeArtigo(em: fim(palavra)) else { return nil }
        primeiro.folhas[0].inicio = inicio
        var folhas = primeiro.folhas
        var pos = primeiro.fim
        var grupo = Grupo(inicio: inicio, fim: pos)
        grupo.artigoExplicito = primeiro.artigo

        let plural = ehPlural(palavra)
        while let sep = casar(Padroes.separadorDeLista, em: pos),
              // No singular, só "art. 477 e 497" (com "e"): "art. 5º, 30 (trinta) dias" não é lista.
              plural || temGrupo(sep, 1) || temGrupo(sep, 2),
              let proximo = lerElementoDeArtigo(em: fim(sep)),
              !seguidoDeUnidade(proximo.fim) {
            folhas += proximo.folhas
            pos = proximo.fim
            if temGrupo(sep, 1) || temGrupo(sep, 2) { break }
        }
        if folhas.count == primeiro.folhas.count, case .numero = primeiro.artigo,
                  let posse = casar(Padroes.possessivo, em: pos),
                  let conjunto = lerConjunto(em: fim(posse)) {
            // "art. 618 e seu parágrafo único".
            for item in conjunto.itens {
                folhas.append(Folha(
                    inicio: item.inicio, fim: item.fim, artigo: primeiro.artigo,
                    caminho: CaminhoDoDispositivo(passos: [item.dispositivo], ate: item.ate)
                ))
            }
            pos = conjunto.fim
        }
        if let m = casar(Padroes.eSeguintes, em: pos) { pos = fim(m) }

        if let qualificador = lerQualificador(em: pos) {
            aplicar(qualificador, em: &grupo)
            pos = qualificador.fim
        }
        grupo.fim = pos
        grupo.folhas = folhas
        return grupo
    }

    /// "artigo anterior", "artigo antecedente", "artigo seguinte".
    private func lerArtigoRelativo(em inicio: Int) -> Grupo? {
        guard let m = casar(Padroes.artigoRelativo, em: inicio) else { return nil }
        let artigo = ArtigoCitado.relativo(direcao(trecho(m, 1)))
        var grupo = Grupo(inicio: inicio, fim: fim(m))
        grupo.artigoExplicito = artigo
        grupo.folhas = [Folha(inicio: inicio, fim: fim(m), artigo: artigo, caminho: nil)]
        return grupo
    }

    /// "Lei nº 13.709/2018", "Código Civil", "Constituição Federal", "CLT" — e
    /// a lei antes do artigo, como nas notas "(Vide Constituição Federal Art.7 inciso XIII)".
    private func lerNormaSolta(em inicio: Int) -> Grupo? {
        guard let (norma, fimDaNorma) = lerNorma(em: inicio) else { return nil }
        if let espaco = casar(Padroes.espacoOuVirgula, em: fimDaNorma),
           var artigos = lerGrupoDeArtigos(em: fim(espaco)), artigos.diploma == .implicito {
            artigos.inicio = inicio
            artigos.folhas[0].inicio = inicio
            artigos.diploma = .norma(norma)
            return artigos
        }
        var grupo = Grupo(inicio: inicio, fim: fimDaNorma)
        grupo.diploma = .norma(norma)
        grupo.folhas = [Folha(inicio: inicio, fim: fimDaNorma, artigo: nil, caminho: nil)]
        return grupo
    }

    // MARK: Artigos

    private struct ElementoDeArtigo {
        var artigo: ArtigoCitado
        var folhas: [Folha]
        var fim: Int
    }

    private func lerNumeroDeArtigo(em pos: Int) -> (valor: String, fim: Int)? {
        guard let m = casar(Padroes.numeroDeArtigo, em: pos), let numero = trecho(m, 1) else { return nil }
        return (numeroNormalizado(numero, letra: trecho(m, 2)), fim(m))
    }

    /// Um número de artigo com o que vier junto: intervalo ("121 a 128") ou
    /// dispositivos (", § 2º, I").
    private func lerElementoDeArtigo(em pos: Int) -> ElementoDeArtigo? {
        guard let numero = lerNumeroDeArtigo(em: pos) else { return nil }

        if let sep = casar(Padroes.intervaloDeArtigos, em: numero.fim),
           let ultimo = lerNumeroDeArtigo(em: fim(sep)), !seguidoDeUnidade(ultimo.fim) {
            let artigo = ArtigoCitado.intervalo(de: numero.valor, ate: ultimo.valor)
            return ElementoDeArtigo(artigo: artigo, folhas: [Folha(inicio: pos, fim: ultimo.fim, artigo: artigo, caminho: nil)], fim: ultimo.fim)
        }

        let artigo = ArtigoCitado.numero(numero.valor)
        let cadeia = lerCadeia(em: numero.fim, artigo: artigo)
        guard var folhas = cadeia.folhas.isEmpty ? nil : cadeia.folhas else {
            return ElementoDeArtigo(artigo: artigo, folhas: [Folha(inicio: pos, fim: numero.fim, artigo: artigo, caminho: nil)], fim: numero.fim)
        }
        folhas[0].inicio = pos
        return ElementoDeArtigo(artigo: artigo, folhas: folhas, fim: cadeia.fim)
    }

    /// Dispositivos depois do número: ", § 2º, inciso I", ", XXXIX", ", I,
    /// “b”, e IV", ", caput".
    private func lerCadeia(em inicio: Int, artigo: ArtigoCitado) -> (folhas: [Folha], fim: Int) {
        var conjuntos: [(ConjuntoLido, filho: Bool)] = []
        var pos = inicio
        while let sep = casar(Padroes.separadorDeCadeia, em: pos) {
            let comVirgula = temGrupo(sep, 1)
            if comVirgula, let parte = casar(Padroes.parteDoDispositivo, em: fim(sep)) {
                pos = fim(parte)
                continue
            }
            guard let conjunto = lerConjunto(em: fim(sep), aceitaSolto: comVirgula) else { break }
            // "art. 751, e nº I do art. 752": o inciso é do outro artigo.
            if let conector = casar(Padroes.conectorDePai, em: conjunto.fim),
               casar(Padroes.palavraArtigo, em: fim(conector)) != nil || lerDispositivoUnico(em: fim(conector)) != nil {
                break
            }
            // Só a vírgula sozinha faz do seguinte um "filho" (", I, “b”" = inciso I, alínea b).
            conjuntos.append((conjunto, comVirgula && !temGrupo(sep, 2)))
            pos = conjunto.fim
        }
        guard !conjuntos.isEmpty else { return ([], inicio) }
        // A primeira folha começa no próprio número (ajustado por quem chama).
        return (montarFolhas(conjuntos, pais: [], artigo: artigo, inicio: conjuntos[0].0.itens[0].inicio), pos)
    }

    // MARK: Dispositivos

    /// Uma palavra de dispositivo com seus valores: "§ 2º", "§§ 1º a 4º",
    /// "incisos I e II", "alínea “a”", "parágrafo único", "caput", "inciso
    /// anterior". Com `aceitaSolto`, também "XXXIX" (inciso) e "“b”" (alínea).
    private func lerConjunto(em pos: Int, aceitaSolto: Bool = false) -> ConjuntoLido? {
        if let m = casar(Padroes.paragrafoUnico, em: pos) {
            return ConjuntoLido(itens: [DispositivoLido(dispositivo: .paragrafoUnico, inicio: pos, fim: fim(m))], fim: fim(m))
        }
        if let m = casar(Padroes.dispositivoRelativo, em: pos) {
            let dispositivo = DispositivoCitado.relativo(tipo(trecho(m, 1)), direcao(trecho(m, 2)))
            return ConjuntoLido(itens: [DispositivoLido(dispositivo: dispositivo, inicio: pos, fim: fim(m))], fim: fim(m))
        }
        if let m = casar(Padroes.caput, em: pos) {
            return ConjuntoLido(itens: [DispositivoLido(dispositivo: .caput, inicio: pos, fim: fim(m))], fim: fim(m))
        }
        if let palavra = casar(Padroes.palavraParagrafo, em: pos) {
            // "§ 15, 166": depois de um "§" só, o número seguinte é outro artigo, não outro parágrafo.
            let plural = ns.substring(with: palavra.range).hasPrefix("§§") || temGrupo(palavra, 1)
            return lerValores(em: fim(palavra), inicioDoConjunto: pos, lista: plural, ler: lerParagrafo)
        }
        if let palavra = casar(Padroes.palavraInciso, em: pos) {
            return lerValores(em: fim(palavra), inicioDoConjunto: pos, ler: lerInciso)
        }
        if let palavra = casar(Padroes.palavraAlinea, em: pos) {
            return lerValores(em: fim(palavra), inicioDoConjunto: pos, ler: lerAlinea)
        }
        if let palavra = casar(Padroes.palavraLetra, em: pos) {
            return lerValores(em: fim(palavra), inicioDoConjunto: pos, ler: lerAlineaSolta)
        }
        if let palavra = casar(Padroes.palavraItem, em: pos) {
            return lerValores(em: fim(palavra), inicioDoConjunto: pos, ler: lerItem)
        }
        guard aceitaSolto else { return nil }
        if let conjunto = lerValores(em: pos, inicioDoConjunto: pos, ler: lerInciso) { return conjunto }
        return lerValores(em: pos, inicioDoConjunto: pos, ler: lerAlineaSolta)
    }

    /// Um dispositivo só, para os "pais" ("do inciso III", "do § 1º").
    private func lerDispositivoUnico(em pos: Int) -> DispositivoLido? {
        if let m = casar(Padroes.paragrafoUnico, em: pos) {
            return DispositivoLido(dispositivo: .paragrafoUnico, inicio: pos, fim: fim(m))
        }
        let leitores: [(NSRegularExpression, (Int) -> (DispositivoCitado, Int)?)] = [
            (Padroes.palavraParagrafo, lerParagrafo), (Padroes.palavraInciso, lerInciso),
            (Padroes.palavraAlinea, lerAlinea), (Padroes.palavraLetra, lerAlineaSolta), (Padroes.palavraItem, lerItem),
        ]
        for (palavra, ler) in leitores {
            if let m = casar(palavra, em: pos), let valor = ler(fim(m)) {
                return DispositivoLido(dispositivo: valor.0, inicio: pos, fim: valor.1)
            }
        }
        return nil
    }

    /// Valores de um tipo: um, uma lista ("I, II e III") ou intervalos ("I a IV").
    private func lerValores(
        em pos: Int, inicioDoConjunto: Int, lista: Bool = true, ler: (Int) -> (DispositivoCitado, Int)?
    ) -> ConjuntoLido? {
        guard let primeiro = ler(pos) else { return nil }
        var itens = [DispositivoLido(dispositivo: primeiro.0, inicio: inicioDoConjunto, fim: primeiro.1)]
        var p = primeiro.1

        // "I a IV": o último item lido vira o começo de um intervalo.
        func lerIntervalo() {
            guard let sep = casar(Padroes.separadorDeIntervalo, em: p),
                  let ultimo = ler(fim(sep)), !seguidoDeUnidade(ultimo.1) else { return }
            itens[itens.count - 1].ate = ultimo.0
            itens[itens.count - 1].fim = ultimo.1
            p = ultimo.1
        }

        lerIntervalo()
        while lista, let sep = casar(Padroes.separadorDeLista, em: p), let proximo = ler(fim(sep)), !seguidoDeUnidade(proximo.1) {
            itens.append(DispositivoLido(dispositivo: proximo.0, inicio: fim(sep), fim: proximo.1))
            p = proximo.1
            lerIntervalo()
            // "e"/"ou" fecham a lista: em "§§ 9º, 12 e 17, e 198", o 198 já é outro artigo.
            if temGrupo(sep, 1) || temGrupo(sep, 2) { break }
        }
        return ConjuntoLido(itens: itens, fim: p)
    }

    private func lerParagrafo(em pos: Int) -> (DispositivoCitado, Int)? {
        if let m = casar(Padroes.unico, em: pos) { return (.paragrafoUnico, fim(m)) }
        guard let m = casar(Padroes.valorParagrafo, em: pos), let numero = trecho(m, 1) else { return nil }
        return (.paragrafo(numeroNormalizado(numero, letra: trecho(m, 2))), fim(m))
    }

    private func lerInciso(em pos: Int) -> (DispositivoCitado, Int)? {
        guard let m = casar(Padroes.romano, em: pos), let romano = trecho(m, 1), !romano.isEmpty else { return nil }
        let valor = trecho(m, 2).map { "\(romano)-\($0)" } ?? romano
        return (.inciso(valor), fim(m))
    }

    private func lerAlinea(em pos: Int) -> (DispositivoCitado, Int)? {
        guard let m = casar(Padroes.letra, em: pos), let letra = trecho(m, 1) else { return nil }
        return (.alinea(letra), fim(m))
    }

    private func lerAlineaSolta(em pos: Int) -> (DispositivoCitado, Int)? {
        guard let m = casar(Padroes.letraSolta, em: pos), let letra = trecho(m, 1) ?? trecho(m, 2) else { return nil }
        return (.alinea(letra), fim(m))
    }

    private func lerItem(em pos: Int) -> (DispositivoCitado, Int)? {
        if let m = casar(Padroes.valorItem, em: pos), let numero = trecho(m, 1) { return (.item(numero), fim(m)) }
        // Leis antigas chamam de "item I" o que hoje é inciso.
        if let inciso = lerInciso(em: pos), case .inciso(let valor) = inciso.0 { return (.item(valor), inciso.1) }
        return nil
    }

    /// Transforma os conjuntos lidos em folhas, montando o caminho de cada uma:
    /// um dispositivo mais fundo que o anterior, separado só por vírgula, é
    /// filho dele (", I, “b”" = inciso I, alínea b) e os dois viram uma folha só.
    private func montarFolhas(
        _ conjuntos: [(ConjuntoLido, filho: Bool)], pais: [DispositivoCitado],
        artigo: ArtigoCitado, inicio: Int
    ) -> [Folha] {
        var folhas: [Folha] = []
        var caminhoAtual = pais
        for (indiceDoConjunto, (conjunto, filho)) in conjuntos.enumerated() {
            for (indice, item) in conjunto.itens.enumerated() {
                let base = caminhoAtual.filter { $0.nivel < item.dispositivo.nivel }
                let caminho = CaminhoDoDispositivo(passos: base + [item.dispositivo], ate: item.ate)
                if indice == 0, indiceDoConjunto > 0, filho,
                   let anterior = folhas.last, anterior.caminho?.passos == base, anterior.caminho?.ate == nil {
                    folhas[folhas.count - 1] = Folha(inicio: anterior.inicio, fim: item.fim, artigo: artigo, caminho: caminho)
                } else {
                    folhas.append(Folha(inicio: folhas.isEmpty ? inicio : item.inicio, fim: item.fim, artigo: artigo, caminho: caminho))
                }
                caminhoAtual = caminho.passos
            }
        }
        return folhas
    }

    // MARK: Leis

    private func lerQualificador(em pos: Int) -> Qualificador? {
        guard let conector = casar(Padroes.conectorDeQualificador, em: pos), let palavra = trecho(conector, 2) else { return nil }
        let q = fim(conector)
        let distribuicao: Distribuicao? = trecho(conector, 1).map { $0.lowercased().hasPrefix("amb") ? .ambos : .todos }
        let palavraMinuscula = palavra.lowercased()

        if palavraMinuscula.hasPrefix("dest") || palavraMinuscula.hasPrefix("nest") {
            guard let m = casar(Padroes.unidadePropria, em: q) else { return nil }
            let parte: ParteDoProprio = temGrupo(m, 1) ? .adct : temGrupo(m, 2) ? .permanente : .mesma
            return Qualificador(diploma: .proprio(parte), fim: fim(m), distribuicao: distribuicao)
        }
        if let m = casar(Padroes.presenteUnidade, em: q) {
            return Qualificador(diploma: .proprio(.mesma), fim: fim(m), distribuicao: distribuicao)
        }
        if let m = casar(Padroes.anaforaDeNorma, em: q) {
            return Qualificador(diploma: .desconhecido, fim: fim(m), distribuicao: distribuicao, anaforico: true)
        }
        if let (norma, fimDaNorma) = lerNorma(em: q) {
            return Qualificador(diploma: .norma(norma), fim: fimDaNorma, distribuicao: distribuicao)
        }
        if let m = casar(Padroes.normaGenerica, em: q) {
            return Qualificador(diploma: .desconhecido, fim: fim(m), distribuicao: distribuicao)
        }
        return nil
    }

    private func aplicar(_ qualificador: Qualificador, em grupo: inout Grupo) {
        grupo.diploma = qualificador.diploma
        grupo.distribuicao = qualificador.distribuicao
        grupo.anaforico = qualificador.anaforico
    }

    /// Uma lei designada pelo nome, número ou sigla.
    private func lerNorma(em pos: Int) -> (NormaCitada, Int)? {
        if let m = casar(Padroes.adct, em: pos) {
            return (NormaCitada(tipo: .constituicao, nome: "constituicao", adct: true, texto: ns.substring(with: m.range)), fim(m))
        }
        if let m = casar(Padroes.constituicao, em: pos) {
            var norma = NormaCitada(
                tipo: .constituicao, ano: anoCompleto(trecho(m, 2) ?? trecho(m, 3)),
                nome: "constituicao", texto: ns.substring(with: m.range)
            )
            // "Constituição Estadual", "Constituição do Estado…": não é a Federal.
            if !temGrupo(m, 1), casar(Padroes.continuacaoDeNome, em: fim(m)) != nil {
                norma.tipo = .outro
                norma.nome = nil
            }
            var fimDaNorma = fim(m)
            if let sigla = casar(Padroes.siglaEntreParenteses, em: fimDaNorma) { fimDaNorma = fim(sigla) }
            return (norma, fimDaNorma)
        }
        if let m = casar(Padroes.nomeDeCodigo, em: pos), let inicial = trecho(m, 1), let resto = trecho(m, 2) {
            let norma = NormaCitada(
                tipo: .codigo, ano: anoCompleto(trecho(m, 3) ?? trecho(m, 4)),
                nome: Self.normalizarNome(inicial + resto), anterior: temGrupo(m, 5),
                texto: ns.substring(with: m.range)
            )
            var fimDaNorma = fim(m)
            if let sigla = casar(Padroes.siglaEntreParenteses, em: fimDaNorma) { fimDaNorma = fim(sigla) }
            return (norma, fimDaNorma)
        }
        if let m = casar(Padroes.normaNumerada, em: pos), let tipo = trecho(m, 1), let numero = trecho(m, 2) {
            let norma = NormaCitada(
                tipo: Self.tipoDoAto(tipo), numero: numero.replacingOccurrences(of: ".", with: ""),
                ano: anoCompleto(trecho(m, 3) ?? trecho(m, 4)), texto: ns.substring(with: m.range)
            )
            return (norma, fim(m))
        }
        if let m = casar(Padroes.sigla, em: pos), let sigla = trecho(m, 1) {
            return (NormaCitada(tipo: .codigo, ano: anoCompleto(trecho(m, 2)), sigla: sigla, texto: ns.substring(with: m.range)), fim(m))
        }
        return nil
    }

    static func normalizarNome(_ nome: String) -> String {
        nome.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    private static func tipoDoAto(_ texto: String) -> NormaCitada.Tipo {
        let t = normalizarNome(texto).replacingOccurrences(of: " ", with: "")
        switch t {
        case "leicomplementar", "lc": return .leiComplementar
        case "decreto-lei", "decretolei", "dl", "del": return .decretoLei
        case "lei": return .lei
        case "decreto": return .decreto
        case "medidaprovisoria", "mp": return .medidaProvisoria
        default:
            if t.hasPrefix("decreto") && t.hasSuffix("lei") { return .decretoLei }
            if t.hasPrefix("emenda") || t == "ec" { return .emendaConstitucional }
            return .outro
        }
    }

    // MARK: Depois de ler tudo

    /// ", ambos da Constituição Federal": vale também para a citação anterior
    /// da frase; ", todos da…", para todas as anteriores sem lei.
    private mutating func distribuirQualificadores() {
        for i in grupos.indices {
            guard let distribuicao = grupos[i].distribuicao else { continue }
            var j = i - 1
            while j >= 0, grupos[j].diploma == .implicito, grupos[j].artigoExplicito != nil,
                  !grupos[j].dispositivoSolto, mesmaFrase(grupos[j].inicio, grupos[i].inicio) {
                grupos[j].diploma = grupos[i].diploma
                grupos[j].anaforico = grupos[i].anaforico
                if distribuicao == .ambos { break }
                j -= 1
            }
        }
    }

    /// "na alínea a do inciso I e no inciso II do caput do art. 195 da
    /// Constituição": os dispositivos soltos são do artigo citado logo depois.
    private mutating func compartilharArtigoEliptico() {
        for i in grupos.indices.reversed() where grupos[i].dispositivoSolto && !grupos[i].folhas.isEmpty && i + 1 < grupos.count {
            let seguinte = grupos[i + 1]
            guard let artigo = seguinte.artigoExplicito, !seguinte.folhas.isEmpty,
                  seguinte.folhas.allSatisfy({ $0.caminho != nil }), soConectivos(entre: grupos[i].fim, e: seguinte.inicio) else { continue }
            for f in grupos[i].folhas.indices { grupos[i].folhas[f].artigo = artigo }
            grupos[i].diploma = seguinte.diploma
            grupos[i].anaforico = seguinte.anaforico
            grupos[i].mesmoArtigo = seguinte.mesmoArtigo
            grupos[i].artigoExplicito = artigo
            grupos[i].dispositivoSolto = false
        }
    }

    private func soConectivos(entre inicio: Int, e fim: Int) -> Bool {
        let vao = NSRange(location: inicio, length: max(0, fim - inicio))
        return Padroes.soConectivos.firstMatch(in: s, options: [.anchored, .withoutAnchoringBounds], range: vao)
            .map { $0.range.length == vao.length } == true
    }

    /// "o art. 70 e o § 5º do art. 73 da CLT", "nos arts. 148 e 149, no § 3º do
    /// art. 158 e no art. 159 do Código Penal": citações emendadas só por "e",
    /// vírgula e artigo/preposição dividem a lei dita no fim.
    private mutating func estenderQualificadoresElipticos() {
        for i in grupos.indices.reversed() where grupos[i].diploma != .implicito && grupos[i].artigoExplicito != nil {
            var j = i - 1
            while j >= 0, grupos[j].diploma == .implicito, grupos[j].artigoExplicito != nil, !grupos[j].dispositivoSolto,
                  soConectivos(entre: grupos[j].fim, e: grupos[j + 1].inicio) {
                grupos[j].diploma = grupos[i].diploma
                grupos[j].anaforico = grupos[i].anaforico
                j -= 1
            }
        }
    }

    /// "do mesmo Código" é a lei citada antes no texto; "do mesmo artigo", o
    /// artigo citado antes. Sem citação anterior, não há destino.
    private mutating func resolverAnaforas() {
        var ultimaNorma: DiplomaCitado?
        var ultimoArtigo: (artigo: ArtigoCitado, diploma: DiplomaCitado)?
        for i in grupos.indices {
            if grupos[i].anaforico {
                grupos[i].diploma = ultimaNorma ?? .desconhecido
            }
            if grupos[i].mesmoArtigo {
                if let ultimoArtigo {
                    for f in grupos[i].folhas.indices { grupos[i].folhas[f].artigo = ultimoArtigo.artigo }
                    grupos[i].diploma = ultimoArtigo.diploma
                } else {
                    grupos[i].folhas = []
                }
            }
            if case .norma = grupos[i].diploma { ultimaNorma = grupos[i].diploma }
            if let artigo = grupos[i].artigoExplicito, case .numero = artigo {
                ultimoArtigo = (artigo, grupos[i].diploma)
            }
        }
    }

    /// "Aplica-se o art. 121 aos casos do § 1º": depois de citar outro artigo
    /// na mesma frase, um dispositivo solto pode ser de qualquer um dos dois.
    private mutating func descartarDispositivosAmbiguos() {
        for i in grupos.indices where grupos[i].dispositivoSolto {
            let ambiguo = grupos[..<i].contains { anterior in
                anterior.artigoExplicito != nil && mesmaFrase(anterior.inicio, grupos[i].inicio)
            }
            if ambiguo { grupos[i].folhas = [] }
        }
    }

    private func montarReferencias() -> [ReferenciaDetectada] {
        let citacoes = trechosDeCitacao()
        var referencias: [ReferenciaDetectada] = []
        for grupo in grupos {
            for (indice, folha) in grupo.folhas.enumerated() {
                // A última folha vai até o fim do grupo, com a lei: "48 do Código Penal".
                let fimDaFolha = indice == grupo.folhas.count - 1 ? grupo.fim : folha.fim
                guard fimDaFolha > folha.inicio else { continue }
                let faixa = NSRange(location: folha.inicio, length: fimDaFolha - folha.inicio)
                referencias.append(ReferenciaDetectada(
                    faixa: faixa, artigo: folha.artigo, dispositivo: folha.caminho, diploma: grupo.diploma,
                    emCitacao: citacoes.contains { NSLocationInRange(folha.inicio, $0) }
                ))
            }
        }
        return referencias
    }

    /// Trechos de outra lei reproduzidos entre aspas (“Art. 14. …”), até a aspa
    /// que fecha ou o fim do texto.
    private func trechosDeCitacao() -> [NSRange] {
        var trechos: [NSRange] = []
        for m in Padroes.inicioDeCitacao.matches(in: s, range: NSRange(location: 0, length: tamanho)) {
            let inicio = m.range.location
            let aspa = ns.character(at: inicio)
            let fechamento: unichar = aspa == 0x201C ? 0x201D : 0x22
            let resto = NSRange(location: inicio + 1, length: tamanho - inicio - 1)
            let fecha = ns.range(of: String(utf16CodeUnits: [fechamento], count: 1), options: [], range: resto)
            let fim = fecha.location == NSNotFound ? tamanho : NSMaxRange(fecha)
            trechos.append(NSRange(location: inicio, length: fim - inicio))
        }
        return trechos
    }

    // MARK: Pequenas leituras

    private func ehPlural(_ m: NSTextCheckingResult) -> Bool {
        temGrupo(m, 2) || temGrupo(m, 4)
    }

    private func direcao(_ palavra: String?) -> Direcao {
        let p = Self.normalizarNome(palavra ?? "")
        return ["seguinte", "subsequente"].contains(p) ? .seguinte : .anterior
    }

    private func tipo(_ palavra: String?) -> TipoDeDispositivo {
        switch Self.normalizarNome(palavra ?? "") {
        case "inciso": .inciso
        case "alinea": .alinea
        case "item": .item
        default: .paragrafo
        }
    }

    private func precedidoDePossessivo(_ pos: Int) -> Bool {
        let inicio = max(0, pos - 14)
        let antes = ns.substring(with: NSRange(location: inicio, length: pos - inicio)).lowercased()
        let palavras = antes.split(whereSeparator: { $0 == " " || $0 == "\u{00A0}" })
        guard let ultima = palavras.last else { return false }
        return ["seu", "sua", "seus", "suas", "respectivo", "respectiva", "respectivos", "respectivas"].contains(String(ultima))
    }
}
