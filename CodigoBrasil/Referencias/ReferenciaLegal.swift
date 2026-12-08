import Foundation

// MARK: - O que o texto cita (detecção)
//
// A detecção (`DetectorDeReferencias`) só lê o texto: não sabe quais leis
// existem no app nem qual artigo está aberto. Ela diz *o que* foi citado; quem
// decide *para onde* isso leva é o `ResolvedorDeReferencias`.

/// Tipo de dispositivo de um artigo, como em `ArtigoDispositivo.tipo`.
enum TipoDeDispositivo: String, Codable, Sendable {
    case paragrafo, inciso, alinea, item
}

enum Direcao: String, Codable, Sendable {
    case anterior, seguinte
}

/// Um dispositivo citado dentro de um artigo. Os rótulos ficam normalizados:
/// parágrafo sem "§" e sem ordinal ("2", "1-A"), inciso em romano ("IV",
/// "I-A"), alínea só a letra ("a"), item só o número ("3").
enum DispositivoCitado: Hashable, Codable, Sendable {
    case caput
    case paragrafo(String)
    case paragrafoUnico
    case inciso(String)
    case alinea(String)
    case item(String)
    /// "inciso anterior", "parágrafo seguinte" — relativo ao texto em que aparece.
    case relativo(TipoDeDispositivo, Direcao)

    /// Profundidade na hierarquia do artigo: parágrafo (e caput) > inciso > alínea > item.
    var nivel: Int {
        switch self {
        case .caput, .paragrafo, .paragrafoUnico: 1
        case .inciso: 2
        case .alinea: 3
        case .item: 4
        case .relativo(let tipo, _):
            switch tipo {
            case .paragrafo: 1
            case .inciso: 2
            case .alinea: 3
            case .item: 4
            }
        }
    }
}

/// Um dispositivo (ou um intervalo de dispositivos irmãos) dentro de um artigo.
struct CaminhoDoDispositivo: Hashable, Codable, Sendable {
    /// Do mais geral ao mais específico: `[.paragrafo("2"), .inciso("I")]`. Um
    /// `.caput` no começo diz que o que vem depois é do caput (não de um parágrafo).
    var passos: [DispositivoCitado]
    /// "incisos I a IV": o caminho leva ao I, e o intervalo vai até o IV.
    var ate: DispositivoCitado?
}

/// Qual artigo o texto cita.
enum ArtigoCitado: Hashable, Codable, Sendable {
    /// Número normalizado, sem pontos nem ordinal: "121", "1358-A".
    case numero(String)
    case intervalo(de: String, ate: String)
    /// "artigo anterior", "artigo seguinte".
    case relativo(Direcao)
    /// O próprio artigo do texto: "deste artigo", ou um dispositivo citado sem
    /// dizer de qual artigo ("o disposto no § 2º").
    case atual
}

/// Uma lei citada pelo nome, pelo número ou pela sigla.
struct NormaCitada: Hashable, Codable, Sendable {
    enum Tipo: String, Codable, Sendable {
        case constituicao, codigo, lei, leiComplementar, decretoLei, decreto
        case medidaProvisoria, emendaConstitucional, outro
    }

    var tipo: Tipo
    /// Número do ato, só dígitos ("13709").
    var numero: String?
    /// Ano escrito na citação ("de 1990", "/2018", "Constituição de 1967").
    var ano: Int?
    /// Nome, normalizado ("codigo de processo civil").
    var nome: String?
    var sigla: String?
    /// "Código Civil anterior": não é o atual.
    var anterior = false
    /// "Ato das Disposições Constitucionais Transitórias".
    var adct = false
    /// Como apareceu no texto — só para registro.
    var texto: String
}

/// De que lei é a citação.
enum DiplomaCitado: Hashable, Codable, Sendable {
    /// Nada foi dito: a lei do próprio texto.
    case implicito
    /// "deste Código", "desta Lei", "desta Constituição", "deste Ato das Disposições…".
    case proprio(ParteDoProprio)
    case norma(NormaCitada)
    /// Uma lei que não dá para identificar ("da lei que…", "do Regulamento",
    /// "do mesmo Código" sem lei citada antes). Nunca vira link.
    case desconhecido
}

/// A que parte da lei do próprio texto "deste…/desta…" se refere.
enum ParteDoProprio: String, Codable, Sendable {
    case mesma
    /// "desta Constituição": o texto permanente, mesmo quando citado do ADCT.
    case permanente
    /// "deste Ato das Disposições Constitucionais Transitórias".
    case adct
}

/// Um trecho do texto reconhecido como referência.
struct ReferenciaDetectada: Hashable, Sendable {
    /// Trecho (UTF-16, como em `NSAttributedString`) que vira link.
    let faixa: NSRange
    /// `nil` quando o trecho cita só a lei ("Lei nº 13.709/2018", "Código Civil").
    let artigo: ArtigoCitado?
    let dispositivo: CaminhoDoDispositivo?
    let diploma: DiplomaCitado
    /// Dentro de um texto de outra lei reproduzido entre aspas (a nova redação
    /// que uma lei dá a artigo de outra, “Art. 14. …” (NR)): lá, "art. 5º" ou
    /// "deste Código" são da outra lei, não da que está aberta.
    let emCitacao: Bool
}

// MARK: - Para onde a referência leva (resolução)

/// O artigo de destino, já sem depender do texto exibido.
enum ArtigoDoAlvo: Hashable, Codable, Sendable {
    case numero(String)
    case intervalo(de: String, ate: String)
    /// O artigo antes/depois do aberto, na ordem da lei.
    case vizinho(Direcao)
    /// O próprio artigo aberto: a referência só rola até o dispositivo.
    case aberto
}

/// Destino de uma referência por identificadores — lei (slug), parte, artigo
/// e dispositivo —, nunca por rota ou texto. É o formato que a API pode
/// passar a enviar pronto no futuro, no lugar da detecção feita no aparelho.
struct AlvoDaReferencia: Hashable, Codable, Sendable {
    let leiSlug: String
    /// "permanente" ou "adct" (`ParteConstitucional`).
    let parte: String
    /// `nil` = a lei inteira.
    let artigo: ArtigoDoAlvo?
    /// `nil` = o artigo inteiro.
    let dispositivo: CaminhoDoDispositivo?
}

/// Uma referência com destino conhecido, ainda sem confirmar que o artigo existe.
struct ReferenciaResolvida: Hashable, Codable, Sendable {
    /// Posições em UTF-16 no texto do dispositivo.
    let inicio: Int
    let fim: Int
    let alvo: AlvoDaReferencia

    init(faixa: NSRange, alvo: AlvoDaReferencia) {
        inicio = faixa.location
        fim = NSMaxRange(faixa)
        self.alvo = alvo
    }

    var faixa: NSRange { NSRange(location: inicio, length: fim - inicio) }
}
