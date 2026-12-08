import Foundation
import Testing
@testable import CodigoBrasil

@Suite("Link do artigo (widget → app)")
struct LinkDoArtigoTests {
    @Test("Ida e volta")
    func idaEVolta() throws {
        let link = LinkDoArtigo(artigoId: 1234, leiSlug: "codigo-penal-1940")
        #expect(link.url.absoluteString == "codigobrasil://artigo/1234?lei=codigo-penal-1940")
        #expect(LinkDoArtigo(url: link.url) == link)
    }

    @Test("Sem lei")
    func semLei() throws {
        let link = try #require(LinkDoArtigo(url: URL(string: "codigobrasil://artigo/7")!))
        #expect(link.artigoId == 7)
        #expect(link.leiSlug == nil)
    }

    @Test("Links que não são de artigo", arguments: [
        "https://artigo/7", "codigobrasil://lei/7", "codigobrasil://artigo/", "codigobrasil://artigo/abc",
        "codigobrasil://artigo/0",
    ])
    func invalidos(_ texto: String) {
        #expect(LinkDoArtigo(url: URL(string: texto)!) == nil)
    }
}

@Suite("Lote do widget")
struct LoteDoWidgetTests {
    private let agora = Date(timeIntervalSince1970: 1_800_000_000)

    private func lote(_ quantidade: Int) -> LoteDoWidget {
        let artigos = (1...quantidade).map {
            ArtigoDoWidget(id: $0, leiSlug: "codigo-penal-1940", leiTitulo: "Código Penal", numero: "\($0)",
                           rubrica: nil, contexto: nil, caput: "Texto \($0)", dispositivos: [])
        }
        return LoteDoWidget(artigos: artigos, agora: agora)
    }

    private func horas(_ n: Double) -> Date { agora.addingTimeInterval(n * 3600) }

    @Test("Avança um artigo por hora")
    func porHora() {
        let lote = lote(3)
        #expect(lote.indiceAtual(agora: agora) == 0)
        #expect(lote.indiceAtual(agora: horas(0.99)) == 0)
        #expect(lote.indiceAtual(agora: horas(1)) == 1)
        #expect(lote.restantes(agora: horas(2.5)).map(\.id) == [3])
        #expect(!lote.precisaRenovar(agora: horas(2.5)))
        #expect(lote.precisaRenovar(agora: horas(3)))
    }

    @Test("Próximo adianta um e recomeça a hora")
    func proximo() {
        var lote = lote(5)
        lote.revelados = [1]
        lote.avancar(agora: horas(1.5))  // estava no 2º
        #expect(lote.indiceAtual(agora: horas(1.5)) == 2)
        #expect(lote.indiceAtual(agora: horas(2.4)) == 2)
        #expect(lote.indiceAtual(agora: horas(2.5)) == 3)
        #expect(lote.revelados.isEmpty)
    }

    @Test("Lote velho é renovado mesmo com artigos sobrando")
    func validade() {
        var lote = lote(30)
        lote.avancar(agora: horas(23))
        #expect(!lote.precisaRenovar(agora: horas(23.5)))
        #expect(lote.precisaRenovar(agora: horas(24.1)))
    }

    @Test("Sem rede, recomeça o lote")
    func reiniciar() {
        var lote = lote(2)
        #expect(lote.restantes(agora: horas(5)).isEmpty)
        lote.reiniciar(agora: horas(5))
        #expect(lote.restantes(agora: horas(5)).map(\.id) == [1, 2])
    }

    @Test("Chave não depende da ordem das leis")
    func chave() {
        #expect(LoteDoWidget.chave(leis: []) == "todas")
        #expect(LoteDoWidget.chave(leis: ["b", "a"]) == LoteDoWidget.chave(leis: ["a", "b", "a"]))
    }
}

@Suite("Catálogo de livros do widget")
struct LivroDoWidgetTests {
    @Test("Bate com a Biblioteca")
    func bateComLivro() {
        #expect(LivroDoWidget.todos.count == Livro.allCases.count)
        for (widget, livro) in zip(LivroDoWidget.todos, Livro.allCases) {
            #expect(widget.slug == livro.slug)
            #expect(widget.nome == livro.nomeCompleto)
            #expect(widget.icone == livro.icone)
            #expect(widget.cor == livro.cor)
        }
    }
}

@Suite("Resposta de artigos aleatórios")
struct RespostaDeArtigosAleatoriosTests {
    @Test("Converte e tira dispositivos revogados")
    func converte() throws {
        let json = """
        {"artigos":[{"artigo":{"id":10,"parte":"permanente","numero":"121","tituloEstrutural":"Título I",
          "capituloEstrutural":"Capítulo I","secaoEstrutural":null,"subsecaoEstrutural":null,
          "descricaoEstrutural":"Dos Crimes contra a Vida","rubrica":"Homicídio simples","caput":"Matar alguém:",
          "revogado":false,"ordem":1,"leiSlug":"codigo-penal-1940","leiTitulo":"Código Penal"},
         "dispositivos":[
          {"id":1,"parentId":null,"tipo":"paragrafo","rotulo":"Parágrafo 1º","texto":"A","nivel":1,"revogado":false,"ordem":1},
          {"id":2,"parentId":null,"tipo":"paragrafo","rotulo":"Parágrafo 2º","texto":"B","nivel":1,"revogado":true,"ordem":2}]}]}
        """
        let resposta = try JSONDecoder().decode(RespostaDeArtigosAleatorios.self, from: Data(json.utf8))
        let artigo = try #require(resposta.artigosDoWidget.first)
        #expect(artigo.titulo == "Art. 121")
        #expect(artigo.contexto == "Dos Crimes contra a Vida")
        #expect(artigo.dispositivos.map(\.texto) == ["A"])
        #expect(artigo.link == LinkDoArtigo(artigoId: 10, leiSlug: "codigo-penal-1940"))
    }
}
