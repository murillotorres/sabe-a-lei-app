import Foundation
import Testing
@testable import CodigoBrasil

private typealias Contexto = ResolvedorDeReferencias.Contexto

private let codigoPenal = "codigo-penal-1940"
private let constituicao = "constituicao-federal-1988"

private func contexto(
    lei: String = codigoPenal, parte: String = "permanente", artigo: String = "25",
    chave: String = Ancoragem.chaveDoCaput, ano: Int = 2019, dispositivos: [ArtigoDispositivo] = []
) -> Contexto {
    Contexto(leiSlug: lei, parte: parte, artigoNumero: artigo, chaveDoTexto: chave, anoDoTexto: ano, dispositivos: dispositivos)
}

private func resolver(_ texto: String, _ contexto: Contexto) -> [ResolvedorDeReferencias.Resultado] {
    ResolvedorDeReferencias.resolver(DetectorDeReferencias.detectar(em: texto), contexto: contexto, catalogo: .acervo)
}

/// Só os destinos resolvidos.
private func alvos(_ texto: String, _ contexto: Contexto) -> [AlvoDaReferencia] {
    resolver(texto, contexto).compactMap { resultado in
        if case .resolvida(let referencia) = resultado { return referencia.alvo }
        return nil
    }
}

private func dispositivo(
    _ id: Int, _ tipo: String, _ rotulo: String, pai: Int? = nil, ordem: Int
) -> ArtigoDispositivo {
    ArtigoDispositivo(id: id, parentId: pai, tipo: tipo, rotulo: rotulo, texto: "texto de \(rotulo)", nivel: pai == nil ? 1 : 2, revogado: false, ordem: ordem)
}

/// Um artigo com incisos no caput, parágrafos e alíneas, como vêm da API.
private let dispositivosDeExemplo: [ArtigoDispositivo] = [
    dispositivo(1, "inciso", "I", ordem: 1),
    dispositivo(2, "inciso", "II", ordem: 2),
    dispositivo(3, "inciso", "III", ordem: 3),
    dispositivo(4, "alinea", "a)", pai: 3, ordem: 4),
    dispositivo(5, "alinea", "b)", pai: 3, ordem: 5),
    dispositivo(6, "inciso", "IV", ordem: 6),
    dispositivo(7, "paragrafo", "§ 1º", ordem: 7),
    dispositivo(8, "paragrafo", "§ 1º-A", ordem: 8),
    dispositivo(9, "paragrafo", "§ 2º", ordem: 9),
    dispositivo(10, "paragrafo", "§ 10º", ordem: 10),
]

@Suite("Resolução de referências")
struct ResolvedorDeReferenciasTests {
    // MARK: Mesmo diploma

    @Test("Artigo do livro aberto", arguments: ["art. 23", "Art. 23", "artigo 23", "art. 23 deste Código"])
    func artigoDoLivroAberto(_ texto: String) {
        #expect(alvos(texto, contexto()) == [AlvoDaReferencia(leiSlug: codigoPenal, parte: "permanente", artigo: .numero("23"), dispositivo: nil)])
    }

    @Test func cadaArtigoDeUmaLista() {
        #expect(alvos("arts. 23 e 24", contexto()).map(\.artigo) == [.numero("23"), .numero("24")])
        #expect(alvos("arts. 121, 122 e 123", contexto()).map(\.artigo) == [.numero("121"), .numero("122"), .numero("123")])
    }

    @Test func intervalo() {
        #expect(alvos("arts. 23 a 25", contexto(artigo: "30")).map(\.artigo) == [.intervalo(de: "23", ate: "25")])
    }

    @Test func dispositivoDeOutroArtigo() {
        let resolvidos = alvos("§ 1º do art. 23", contexto())
        #expect(resolvidos.map(\.artigo) == [.numero("23")])
        #expect(resolvidos.map(\.dispositivo?.passos) == [[.paragrafo("1")]])
        #expect(alvos("parágrafo único do art. 10", contexto()).map(\.dispositivo?.passos) == [[.paragrafoUnico]])
        #expect(alvos("alínea a do inciso III do art. 5º", contexto()).map(\.dispositivo?.passos) == [[.inciso("III"), .alinea("a")]])
    }

    @Test func artigoVizinho() {
        #expect(alvos("na forma do artigo anterior", contexto()).map(\.artigo) == [.vizinho(.anterior)])
        #expect(alvos("no artigo seguinte", contexto()).map(\.artigo) == [.vizinho(.seguinte)])
    }

    // MARK: Outros diplomas

    @Test func constituicaoFederal() {
        let resolvidos = alvos("art. 5º, XXXIX, da Constituição Federal", contexto())
        #expect(resolvidos == [AlvoDaReferencia(
            leiSlug: constituicao, parte: "permanente", artigo: .numero("5"),
            dispositivo: CaminhoDoDispositivo(passos: [.inciso("XXXIX")], ate: nil)
        )])
    }

    @Test("Abreviações", arguments: [
        ("conforme art. 5º, XXXIX, da CF", constituicao), ("art. 312 do CPP", "codigo-processo-penal-1941"),
        ("art. 121 do CP", codigoPenal), ("art. 186 do CC", "codigo-civil-2002"), ("art. 300 do CPC", "codigo-processo-civil-2015"),
        ("art. 3º do CTN", "codigo-tributario-nacional-1966"), ("art. 6º do CDC", "codigo-defesa-consumidor-1990"),
        ("art. 477 da CLT", "consolidacao-leis-trabalho-1943"),
    ])
    func abreviacoes(_ texto: String, _ slug: String) {
        #expect(alvos(texto, contexto(lei: "lei-greve-1989", artigo: "1")).map(\.leiSlug) == [slug])
    }

    @Test func codigoPenalCitadoNoProcessoPenal() {
        let resolvidos = alvos("art. 121 do Código Penal", contexto(lei: "codigo-processo-penal-1941", ano: 1941))
        #expect(resolvidos.map(\.leiSlug) == [codigoPenal])
        #expect(resolvidos.map(\.artigo) == [.numero("121")])
    }

    @Test func leiPeloNumero() {
        let resolvidos = alvos("art. 82 da Lei nº 8.078, de 11 de setembro de 1990", contexto())
        #expect(resolvidos == [AlvoDaReferencia(leiSlug: "codigo-defesa-consumidor-1990", parte: "permanente", artigo: .numero("82"), dispositivo: nil)])
    }

    @Test("Lei fora do acervo", arguments: ["Lei nº 13.709/2018", "Lei 13.709/18", "art. 48 da Lei nº 9.099, de 26 de setembro de 1995"])
    func leiForaDoAcervo(_ texto: String) {
        let resultados = resolver(texto, contexto())
        #expect(resultados.count == 1)
        guard case .naoResolvida(_, .normaForaDoAcervo) = resultados.first else {
            Issue.record("Esperava lei fora do acervo: \(resultados)")
            return
        }
    }

    @Test func leiInteira() {
        #expect(alvos("aplica-se o Código Civil", contexto(lei: "codigo-processo-civil-2015", ano: 2015))
            == [AlvoDaReferencia(leiSlug: "codigo-civil-2002", parte: "permanente", artigo: nil, dispositivo: nil)])
        // Citar a própria lei aberta não leva a lugar nenhum.
        #expect(alvos("nos termos do Código Penal", contexto()).isEmpty)
    }

    /// Pelo nome, vale a lei que já existia quando o texto foi escrito: o
    /// "Código de Processo Civil" da CLT de 1943 não é o de 2015.
    @Test func nomeCitadoAntesDaLeiAtual() {
        let texto = "observada a ordem do art. 655 do Código de Processo Civil"
        #expect(alvos(texto, contexto(lei: "consolidacao-leis-trabalho-1943", artigo: "882", ano: 1943)).isEmpty)
        #expect(alvos(texto, contexto(lei: "consolidacao-leis-trabalho-1943", artigo: "882", ano: 2017)).map(\.leiSlug) == ["codigo-processo-civil-2015"])
        #expect(alvos("art. 141, § 13, da Constituição Federal", contexto(lei: "codigo-eleitoral-1965", artigo: "96", ano: 1965)).isEmpty)
        #expect(alvos("art. 123, § 2º, da Constituição de 1967", contexto(lei: constituicao, parte: "adct", artigo: "28", ano: 1988)).isEmpty)
    }

    @Test func textoDeOutraLeiEntreAspas() {
        let texto = "passa a vigorar com a seguinte redação: “Art. 14. O disposto no art. 11 deste Código.” (NR)"
        #expect(alvos(texto, contexto(lei: "codigo-processo-civil-2015", artigo: "1060")).isEmpty)
    }

    // MARK: ADCT

    @Test func adct() {
        let doADCT = contexto(lei: constituicao, parte: "adct", artigo: "75", ano: 1988)
        // "art. 74" pode ser do ADCT ou do texto permanente: sem link.
        #expect(alvos("na forma do art. 74", doADCT).isEmpty)
        // Acima do último artigo do ADCT, só pode ser do texto permanente.
        #expect(alvos("o disposto no art. 165, § 7º", doADCT)
            == [AlvoDaReferencia(leiSlug: constituicao, parte: "permanente", artigo: .numero("165"), dispositivo: CaminhoDoDispositivo(passos: [.paragrafo("7")], ate: nil))])
        #expect(alvos("art. 74 deste Ato das Disposições Constitucionais Transitórias", doADCT).map(\.parte) == ["adct"])
        #expect(alvos("art. 34 do ADCT", contexto(lei: constituicao, artigo: "5", ano: 1988)).map(\.parte) == ["adct"])
        #expect(alvos("art. 37 desta Constituição", doADCT).map(\.parte) == ["permanente"])
    }

    // MARK: Dentro do artigo aberto

    @Test func dispositivoDoArtigoAberto() {
        let doCaput = contexto(dispositivos: dispositivosDeExemplo)
        #expect(alvos("o disposto no § 1º", doCaput) == [AlvoDaReferencia(
            leiSlug: codigoPenal, parte: "permanente", artigo: .aberto, dispositivo: CaminhoDoDispositivo(passos: [.paragrafo("1")], ate: nil)
        )])
        #expect(alvos("§ 1º-A deste artigo", doCaput).map(\.dispositivo?.passos) == [[.paragrafo("1-A")]])
        #expect(alvos("no § 10", doCaput).map(\.dispositivo?.passos) == [[.paragrafo("10")]])
        #expect(alvos("alínea b do inciso III", doCaput).map(\.dispositivo?.passos) == [[.inciso("III"), .alinea("b")]])
        // O próprio número do artigo aberto também só rola até o dispositivo.
        #expect(alvos("§ 2º do art. 25", doCaput).map(\.artigo) == [.aberto])
        // Dispositivo que não existe no artigo: sem link.
        #expect(alvos("o § 9º", doCaput).isEmpty)
    }

    @Test func oProprioTextoNaoViraLink() {
        let doParagrafo = contexto(chave: "§ 2º", dispositivos: dispositivosDeExemplo)
        #expect(alvos("o disposto neste § 2º deste artigo", doParagrafo).isEmpty)
        #expect(alvos("nos termos deste artigo", doParagrafo).isEmpty)
    }

    @Test func dispositivosRelativos() {
        #expect(alvos("na hipótese do inciso anterior", contexto(chave: "IV", dispositivos: dispositivosDeExemplo)).map(\.dispositivo?.passos)
            == [[.inciso("III")]])
        #expect(alvos("o disposto na alínea anterior", contexto(chave: "III>b)", dispositivos: dispositivosDeExemplo)).map(\.dispositivo?.passos)
            == [[.inciso("III"), .alinea("a")]])
        #expect(alvos("no parágrafo anterior", contexto(chave: "§ 2º", dispositivos: dispositivosDeExemplo)).map(\.dispositivo?.passos)
            == [[.paragrafo("1-A")]])
        // No caput não existe "inciso anterior".
        #expect(alvos("no inciso anterior", contexto(dispositivos: dispositivosDeExemplo)).isEmpty)
    }

    @Test func intervaloDeDispositivos() {
        let localizador = LocalizadorDeDispositivo(dispositivos: dispositivosDeExemplo)
        let chaves = localizador.chaves(CaminhoDoDispositivo(passos: [.inciso("I")], ate: .inciso("III")))
        #expect(chaves == ["I", "II", "III"])
    }

    // MARK: Catálogo

    @Test func catalogoSemAmbiguidade() {
        let normas = CatalogoDeNormas.acervo.normas
        #expect(normas.count == Livro.allCases.count)
        let atos = normas.compactMap { norma in norma.numero.map { "\(norma.tipo)-\($0)" } }
        #expect(Set(atos).count == atos.count)
        let siglas = normas.flatMap(\.siglas)
        #expect(Set(siglas).count == siglas.count)
        let nomes = normas.flatMap(\.nomes)
        #expect(Set(nomes).count == nomes.count)
    }
}
