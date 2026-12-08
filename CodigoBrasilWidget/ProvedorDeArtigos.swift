import Foundation
import WidgetKit

struct EntradaDoArtigo: TimelineEntry {
    let date: Date
    /// `nil` quando ainda não há nada baixado e a rede falhou.
    let artigo: ArtigoDoWidget?
    let chave: String
    let modo: ModoDoWidget
    let revelado: Bool

    /// Mostra o texto ou só a pista (modo flashcard ainda não revelado).
    var escondeTexto: Bool { modo == .flashcard && !revelado }
}

/// Timeline de uma entrada por hora, tirada do lote salvo (`LoteDoWidget`).
/// O lote é renovado na API quando acaba ou envelhece; sem rede, o widget
/// recomeça o lote antigo em vez de ficar vazio.
struct ProvedorDeArtigos: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> EntradaDoArtigo {
        EntradaDoArtigo(date: .now, artigo: .exemplo, chave: "", modo: .leitura, revelado: true)
    }

    func snapshot(for configuracao: ConfigurarArtigoIntent, in context: Context) async -> EntradaDoArtigo {
        let agora = Date.now
        let lote = LoteDoWidget.carregar(chave: configuracao.chave)
        let artigo = lote?.restantes(agora: agora).first ?? .exemplo
        return EntradaDoArtigo(date: agora, artigo: artigo, chave: configuracao.chave, modo: configuracao.modo, revelado: false)
    }

    func timeline(for configuracao: ConfigurarArtigoIntent, in context: Context) async -> Timeline<EntradaDoArtigo> {
        let agora = Date.now
        let chave = configuracao.chave
        var lote = LoteDoWidget.carregar(chave: chave)

        if lote?.precisaRenovar(agora: agora) ?? true {
            if let novos = try? await ServicoDoWidget.sortear(leis: configuracao.slugs), !novos.isEmpty {
                lote = LoteDoWidget(artigos: novos, agora: agora)
            } else if lote?.restantes(agora: agora).isEmpty == true {
                lote?.reiniciar(agora: agora)
            }
            lote?.salvar(chave: chave)
        }

        guard let lote, !lote.restantes(agora: agora).isEmpty else {
            let vazia = EntradaDoArtigo(date: agora, artigo: nil, chave: chave, modo: configuracao.modo, revelado: false)
            return Timeline(entries: [vazia], policy: .after(agora.addingTimeInterval(15 * 60)))
        }

        // O artigo de índice i entra em inicio + (i - cursorBase) horas.
        let primeiro = lote.indiceAtual(agora: agora)
        let entradas = lote.restantes(agora: agora).enumerated().map { deslocamento, artigo in
            let indice = primeiro + deslocamento
            let data = deslocamento == 0 ? agora : inicioDoIndice(indice, lote: lote)
            return EntradaDoArtigo(
                date: data, artigo: artigo, chave: chave, modo: configuracao.modo,
                revelado: deslocamento == 0 && lote.revelados.contains(artigo.id)
            )
        }
        // Recarrega quando o último artigo terminar a sua hora.
        return Timeline(entries: entradas, policy: .after(inicioDoIndice(lote.artigos.count, lote: lote)))
    }

    private func inicioDoIndice(_ indice: Int, lote: LoteDoWidget) -> Date {
        lote.inicio.addingTimeInterval(Double(indice - lote.cursorBase) * LoteDoWidget.intervalo)
    }
}

/// Busca de artigos sorteados. Não usa o `APIClient` do app (sessão de fundo,
/// fila de prioridades), só uma requisição curta.
enum ServicoDoWidget {
    static let quantidade = 12

    static func sortear(leis: [String]) async throws -> [ArtigoDoWidget] {
        var componentes = URLComponents(url: APIConfig.baseURL.appending(path: "artigos/aleatorio"), resolvingAgainstBaseURL: false)!
        var query = [URLQueryItem(name: "quantidade", value: String(quantidade))]
        if !leis.isEmpty {
            query.append(URLQueryItem(name: "leis", value: leis.sorted().joined(separator: ",")))
        }
        componentes.queryItems = query

        var request = URLRequest(url: componentes.url!, timeoutInterval: 10)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (dados, resposta) = try await URLSession.shared.data(for: request)
        guard (resposta as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(RespostaDeArtigosAleatorios.self, from: dados).artigosDoWidget
    }
}

extension ArtigoDoWidget {
    /// Galeria de widgets e placeholder — aparecem antes de qualquer rede.
    static let exemplo = ArtigoDoWidget(
        id: 0,
        leiSlug: "constituicao-federal-1988",
        leiTitulo: "Constituição Federal",
        numero: "5º",
        rubrica: nil,
        contexto: "Dos Direitos e Deveres Individuais e Coletivos",
        caput: "Todos são iguais perante a lei, sem distinção de qualquer natureza, garantindo-se aos brasileiros e aos estrangeiros residentes no País a inviolabilidade do direito à vida, à liberdade, à igualdade, à segurança e à propriedade, nos termos seguintes:",
        dispositivos: [
            .init(rotulo: "I", texto: "homens e mulheres são iguais em direitos e obrigações, nos termos desta Constituição;", nivel: 1),
            .init(rotulo: "II", texto: "ninguém será obrigado a fazer ou deixar de fazer alguma coisa senão em virtude de lei;", nivel: 1),
            .init(rotulo: "III", texto: "ninguém será submetido a tortura nem a tratamento desumano ou degradante;", nivel: 1),
        ]
    )
}
