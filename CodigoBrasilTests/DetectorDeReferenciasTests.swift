import Foundation
import Testing
@testable import CodigoBrasil

/// As referências de um texto, com o trecho exato de cada uma.
private func detectar(_ texto: String) -> [(trecho: String, referencia: ReferenciaDetectada)] {
    DetectorDeReferencias.detectar(em: texto).map { ((texto as NSString).substring(with: $0.faixa), $0) }
}

private func norma(_ referencia: ReferenciaDetectada) -> NormaCitada? {
    if case .norma(let norma) = referencia.diploma { return norma }
    return nil
}

@Suite("Detecção de referências")
struct DetectorDeReferenciasTests {
    // MARK: Casos obrigatórios

    @Test("Artigo do mesmo diploma", arguments: ["art. 23", "Art. 23", "artigo 23"])
    func artigoSimples(_ texto: String) throws {
        let referencias = detectar(texto)
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == texto)
        #expect(referencias[0].referencia.artigo == .numero("23"))
        #expect(referencias[0].referencia.dispositivo == nil)
        #expect(referencias[0].referencia.diploma == .implicito)
    }

    @Test func desteCodigo() throws {
        let referencias = detectar("Nos casos previstos no art. 23 deste Código, o juiz")
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == "art. 23 deste Código")
        #expect(referencias[0].referencia.artigo == .numero("23"))
        #expect(referencias[0].referencia.diploma == .proprio(.mesma))
    }

    @Test func listaDeArtigos() {
        let referencias = detectar("arts. 23 e 24")
        #expect(referencias.map(\.trecho) == ["arts. 23", "24"])
        #expect(referencias.map(\.referencia.artigo) == [.numero("23"), .numero("24")])
    }

    @Test func intervaloDeArtigos() throws {
        let referencias = detectar("arts. 23 a 25")
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == "arts. 23 a 25")
        #expect(referencias[0].referencia.artigo == .intervalo(de: "23", ate: "25"))
    }

    @Test func paragrafoDoArtigo() throws {
        let referencias = detectar("§ 1º do art. 23")
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == "§ 1º do art. 23")
        #expect(referencias[0].referencia.artigo == .numero("23"))
        #expect(referencias[0].referencia.dispositivo?.passos == [.paragrafo("1")])
    }

    @Test func incisoDaConstituicao() throws {
        let referencias = detectar("art. 5º, XXXIX, da Constituição Federal")
        try #require(referencias.count == 1)
        let referencia = referencias[0].referencia
        #expect(referencias[0].trecho == "art. 5º, XXXIX, da Constituição Federal")
        #expect(referencia.artigo == .numero("5"))
        #expect(referencia.dispositivo?.passos == [.inciso("XXXIX")])
        #expect(norma(referencia)?.tipo == .constituicao)
        #expect(norma(referencia)?.nome == "constituicao")
    }

    @Test func codigoPorExtenso() throws {
        let referencias = detectar("art. 121 do Código Penal")
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == "art. 121 do Código Penal")
        #expect(referencias[0].referencia.artigo == .numero("121"))
        #expect(norma(referencias[0].referencia)?.nome == "codigo penal")
    }

    @Test func sigla() throws {
        let referencias = detectar("art. 312 do CPP")
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == "art. 312 do CPP")
        #expect(referencias[0].referencia.artigo == .numero("312"))
        #expect(norma(referencias[0].referencia)?.sigla == "CPP")
    }

    @Test("Lei pelo número", arguments: ["Lei nº 13.709/2018", "Lei 13.709/18"])
    func leiPeloNumero(_ texto: String) throws {
        let referencias = detectar(texto)
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == texto)
        #expect(referencias[0].referencia.artigo == nil)
        let citada = try #require(norma(referencias[0].referencia))
        #expect(citada.tipo == .lei)
        #expect(citada.numero == "13709")
        #expect(citada.ano == 2018)
    }

    @Test func paragrafoUnico() throws {
        let referencias = detectar("parágrafo único do art. 10")
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == "parágrafo único do art. 10")
        #expect(referencias[0].referencia.artigo == .numero("10"))
        #expect(referencias[0].referencia.dispositivo?.passos == [.paragrafoUnico])
    }

    @Test func incisoDoArtigo() throws {
        let referencias = detectar("inciso IV do art. 5º")
        try #require(referencias.count == 1)
        #expect(referencias[0].referencia.artigo == .numero("5"))
        #expect(referencias[0].referencia.dispositivo?.passos == [.inciso("IV")])
    }

    @Test("Alínea do inciso", arguments: ["alínea a do inciso III do art. 5º", "alínea \"a\" do inciso III do art. 5º"])
    func alineaDoInciso(_ texto: String) throws {
        let referencias = detectar(texto)
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == texto)
        #expect(referencias[0].referencia.artigo == .numero("5"))
        #expect(referencias[0].referencia.dispositivo?.passos == [.inciso("III"), .alinea("a")])
    }

    @Test("Números que não são referência", arguments: [
        "30 dias", "2 anos", "R$ 5.000", "ano de 1988", "5 pessoas",
        "pena de 2 a 4 anos", "no prazo de 30 (trinta) dias, contado da citação", "letra de câmbio",
    ])
    func naoEReferencia(_ texto: String) {
        #expect(DetectorDeReferencias.detectar(em: texto).isEmpty)
    }

    // MARK: Forma do trecho

    @Test func trechoEhOTextoOriginal() throws {
        let texto = "conforme art. 5º, XXXIX, da CF, e o art. 121, § 2º, inciso I, do Código Penal."
        let referencias = detectar(texto)
        #expect(referencias.map(\.trecho) == ["art. 5º, XXXIX, da CF", "art. 121, § 2º, inciso I, do Código Penal"])
        #expect(referencias[1].referencia.dispositivo?.passos == [.paragrafo("2"), .inciso("I")])
    }

    @Test func cadaArtigoDeUmaListaTemSeuTrecho() {
        let referencias = detectar("arts. 121, 122 e 123")
        #expect(referencias.map(\.trecho) == ["arts. 121", "122", "123"])
    }

    @Test func dispositivoDoProprioArtigo() throws {
        let referencias = detectar("o disposto no § 2º deste artigo")
        try #require(referencias.count == 1)
        #expect(referencias[0].trecho == "§ 2º deste artigo")
        #expect(referencias[0].referencia.artigo == .atual)
        #expect(referencias[0].referencia.dispositivo?.passos == [.paragrafo("2")])
    }

    // MARK: Casos do texto real das leis

    @Test func leiDitaDepoisDoArtigo() {
        let referencias = detectar(
            "nos termos do art. 48 da Lei nº 9.099, de 26 de setembro de 1995, e do art. 82 da Lei nº 8.078, de 11 de setembro de 1990"
        )
        #expect(referencias.map(\.referencia.artigo) == [.numero("48"), .numero("82")])
        #expect(referencias.compactMap { norma($0.referencia)?.numero } == ["9099", "8078"])
        #expect(referencias.compactMap { norma($0.referencia)?.ano } == [1995, 1990])
    }

    @Test func listaComParagrafos() {
        let referencias = detectar("arts. 100, § 15, 166, §§ 9º, 12 e 17, e 198, § 2º")
        #expect(referencias.map(\.referencia.artigo) == [.numero("100"), .numero("166"), .numero("166"), .numero("166"), .numero("198")])
        #expect(referencias.map { $0.referencia.dispositivo?.passos ?? [] } == [
            [.paragrafo("15")], [.paragrafo("9")], [.paragrafo("12")], [.paragrafo("17")], [.paragrafo("2")],
        ])
    }

    @Test func incisoEAlineaSemAPalavra() {
        let referencias = detectar("art. 195, I, \"b\", e IV, da Constituição")
        #expect(referencias.map(\.trecho) == ["art. 195, I, \"b\"", "IV, da Constituição"])
        #expect(referencias.map { $0.referencia.dispositivo?.passos ?? [] } == [[.inciso("I"), .alinea("b")], [.inciso("IV")]])
    }

    @Test func ambosDaConstituicao() {
        let referencias = detectar("o art. 6º e à seguridade social, nos termos do art. 194, ambos da Constituição Federal")
        #expect(referencias.count == 2)
        #expect(referencias.allSatisfy { norma($0.referencia)?.tipo == .constituicao })
    }

    @Test func leiDitaNoFimValeParaACitacaoInteira() {
        let referencias = detectar("nos arts. 148 e 149, no § 3º do art. 158 e no art. 159 do Código Penal")
        #expect(referencias.map(\.referencia.artigo) == [.numero("148"), .numero("149"), .numero("158"), .numero("159")])
        #expect(referencias.allSatisfy { norma($0.referencia)?.nome == "codigo penal" })
    }

    @Test func conjuncaoNaoEAlinea() {
        let referencias = detectar("as indicações do art. 997, e, se for o caso, a firma social")
        #expect(referencias.count == 1)
        #expect(referencias.first?.referencia.dispositivo == nil)
    }

    @Test func textoDeOutraLeiEntreAspas() {
        let referencias = detectar("passa a vigorar com a seguinte redação: “Art. 14. O disposto no art. 11 deste Código.” (NR)")
        #expect(!referencias.isEmpty)
        #expect(referencias.allSatisfy { $0.referencia.emCitacao })
    }

    @Test func artigoRelativo() throws {
        let referencias = detectar("nos casos do inciso I do artigo antecedente")
        try #require(referencias.count == 1)
        #expect(referencias[0].referencia.artigo == .relativo(.anterior))
        #expect(referencias[0].referencia.dispositivo?.passos == [.inciso("I")])
    }

    @Test func dispositivoRelativo() throws {
        let referencias = detectar("observado o disposto no parágrafo anterior")
        try #require(referencias.count == 1)
        #expect(referencias[0].referencia.artigo == .atual)
        #expect(referencias[0].referencia.dispositivo?.passos == [.relativo(.paragrafo, .anterior)])
    }

    /// Depois de citar outro artigo na mesma frase, "§ 1º" pode ser de qualquer um dos dois.
    @Test func dispositivoSoltoDepoisDeOutroArtigoNaoViraReferencia() {
        let referencias = detectar("aplica-se o art. 121 aos casos do § 1º")
        #expect(referencias.map(\.trecho) == ["art. 121"])
    }

    @Test func leiAntesDoArtigoNaNotaDoPlanalto() throws {
        let referencias = detectar("(Vide Del 5.452, art. 59 § 1º)")
        try #require(referencias.count == 1)
        #expect(referencias[0].referencia.artigo == .numero("59"))
        #expect(referencias[0].referencia.dispositivo?.passos == [.paragrafo("1")])
        #expect(norma(referencias[0].referencia)?.tipo == .decretoLei)
        #expect(norma(referencias[0].referencia)?.numero == "5452")
    }

    @Test func doisCodigosSeguidos() {
        let referencias = detectar("na forma do Código Penal e do Código de Processo Penal")
        #expect(referencias.compactMap { norma($0.referencia)?.nome } == ["codigo penal", "codigo de processo penal"])
    }

    @Test func anoDaRedacao() {
        #expect(DetectorDeReferencias.anoDaRedacao("Texto. (Redação dada pela Lei nº 13.467, de 2017)") == 2017)
        #expect(DetectorDeReferencias.anoDaRedacao("Texto. (Incluído pela Emenda Constitucional nº 42, de 19.12.2003)") == 2003)
        #expect(DetectorDeReferencias.anoDaRedacao("Texto original, sem nota.") == nil)
    }
}
