import SwiftUI
import WidgetKit

@main
struct CodigoBrasilWidgetBundle: WidgetBundle {
    var body: some Widget {
        ArtigoAleatorioWidget()
    }
}

/// A lei seca na tela de início: um artigo sorteado por hora; tocar abre o
/// artigo no app (`LinkDoArtigo`).
struct ArtigoAleatorioWidget: Widget {
    static let kind = "ArtigoAleatorio"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: ConfigurarArtigoIntent.self, provider: ProvedorDeArtigos()) { entrada in
            ArtigoWidgetView(entrada: entrada)
                .widgetURL(entrada.artigo?.link.url)
        }
        .configurationDisplayName("Artigo aleatório")
        .description("Um artigo de lei por hora. Toque para abrir no app.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}
