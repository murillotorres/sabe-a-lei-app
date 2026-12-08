import AppIntents
import SwiftUI
import WidgetKit

struct ArtigoWidgetView: View {
    let entrada: EntradaDoArtigo
    @Environment(\.widgetFamily) private var familia

    var body: some View {
        Group {
            if let artigo = entrada.artigo {
                switch familia {
                case .accessoryInline: inline(artigo)
                case .accessoryRectangular: retangular(artigo)
                default: SistemaView(entrada: entrada, artigo: artigo, familia: familia)
                }
            } else {
                vazio
            }
        }
        .containerBackground(.background, for: .widget)
    }

    // MARK: - Tela de bloqueio

    private func inline(_ artigo: ArtigoDoWidget) -> some View {
        let sigla = LivroDoWidget.porSlug(artigo.leiSlug)?.sigla ?? ""
        let resto = entrada.escondeTexto ? (artigo.rubrica ?? artigo.contexto ?? "") : (artigo.rubrica ?? artigo.caput)
        return Text("\(artigo.titulo) \(sigla)\(resto.isEmpty ? "" : " — \(resto)")")
    }

    private func retangular(_ artigo: ArtigoDoWidget) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("\(artigo.titulo) · \(LivroDoWidget.porSlug(artigo.leiSlug)?.sigla ?? artigo.leiTitulo)")
                .font(.headline)
                .widgetAccentable()
            Text(entrada.escondeTexto ? (artigo.rubrica ?? artigo.contexto ?? artigo.leiTitulo) : artigo.caput)
                .font(.caption)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Sem dados

    @ViewBuilder
    private var vazio: some View {
        switch familia {
        case .accessoryInline:
            Text("Abra o Código Brasil")
        case .accessoryRectangular:
            Text("Abra o Código Brasil com internet para carregar os artigos.")
                .font(.caption)
        default:
            VStack(spacing: 6) {
                Image(systemName: "wifi.slash")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                Text("Abra o Código Brasil com internet para carregar os artigos.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Pequeno, médio e grande (o pequeno também aparece no StandBy).
private struct SistemaView: View {
    let entrada: EntradaDoArtigo
    let artigo: ArtigoDoWidget
    let familia: WidgetFamily

    private var livro: LivroDoWidget? { LivroDoWidget.porSlug(artigo.leiSlug) }

    var body: some View {
        VStack(alignment: .leading, spacing: familia == .systemSmall ? 4 : 6) {
            cabecalho
            if entrada.escondeTexto {
                flashcard
            } else {
                texto
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var cabecalho: some View {
        HStack(spacing: 6) {
            Image(systemName: livro?.icone ?? "book.closed.fill")
                .foregroundStyle(livro?.cor ?? .accentColor)
            Text("\(artigo.titulo) · \(livro?.sigla ?? artigo.leiTitulo)")
                .lineLimit(1)
            Spacer(minLength: 4)
            Button(intent: ProximoArtigoIntent(chave: entrada.chave)) {
                Image(systemName: "arrow.forward.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Próximo artigo")
        }
        .font(.caption.weight(.semibold))
        .widgetAccentable()
    }

    @ViewBuilder
    private var texto: some View {
        if let rubrica = artigo.rubrica, familia != .systemSmall {
            Text(rubrica)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        Text(artigo.caput)
            .font(familia == .systemSmall ? .footnote : .subheadline)
            .minimumScaleFactor(0.85)
            .lineLimit(linhasDoCaput)
        if familia == .systemLarge {
            ForEach(Array(artigo.dispositivos.enumerated()), id: \.offset) { _, dispositivo in
                Text("\(Text(dispositivo.rotuloCurto).fontWeight(.semibold)) \(dispositivo.texto)")
                    .font(.footnote)
                    .lineLimit(3)
                    .padding(.leading, CGFloat(max(0, dispositivo.nivel - 1)) * 10)
            }
            Spacer(minLength: 0)
            Text(artigo.leiTitulo)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var linhasDoCaput: Int {
        switch familia {
        case .systemSmall: 6
        case .systemMedium: 4
        default: 8
        }
    }

    /// Mostra só a pista; "Revelar" troca pelo texto.
    @ViewBuilder
    private var flashcard: some View {
        Spacer(minLength: 0)
        Text(livro?.nome ?? artigo.leiTitulo)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        if let pista = artigo.rubrica ?? artigo.contexto {
            Text(pista)
                .font(familia == .systemSmall ? .subheadline.weight(.semibold) : .headline)
                .lineLimit(familia == .systemSmall ? 3 : 2)
        } else {
            Text("O que diz o \(artigo.titulo)?")
                .font(familia == .systemSmall ? .subheadline.weight(.semibold) : .headline)
        }
        Spacer(minLength: 0)
        Button(intent: RevelarArtigoIntent(chave: entrada.chave, artigoId: artigo.id)) {
            Label("Revelar", systemImage: "eye")
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: familia == .systemSmall ? .infinity : nil)
        }
        .tint(livro?.cor ?? .accentColor)
    }
}

private extension ArtigoDoWidget.Dispositivo {
    /// "Parágrafo 1º" vira "§ 1º"; o resto ("I", "a)", "Parágrafo único.") fica.
    var rotuloCurto: String {
        guard rotulo.lowercased().hasPrefix("parágrafo "),
              rotulo.range(of: "único", options: [.caseInsensitive, .diacriticInsensitive]) == nil
        else { return rotulo }
        return "§ " + rotulo.dropFirst("parágrafo ".count)
    }
}

#Preview("Médio", as: .systemMedium) {
    ArtigoAleatorioWidget()
} timeline: {
    EntradaDoArtigo(date: .now, artigo: .exemplo, chave: "", modo: .leitura, revelado: false)
    EntradaDoArtigo(date: .now, artigo: .exemplo, chave: "", modo: .flashcard, revelado: false)
}

#Preview("Grande", as: .systemLarge) {
    ArtigoAleatorioWidget()
} timeline: {
    EntradaDoArtigo(date: .now, artigo: .exemplo, chave: "", modo: .leitura, revelado: false)
}
