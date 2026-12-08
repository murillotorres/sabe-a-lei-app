import Observation
import SwiftUI

/// Links de fora do app (por ora, o widget): guarda o artigo pedido até a
/// `MainTabView` empilhá-lo — inclusive se as boas-vindas ainda estiverem na tela.
@MainActor
@Observable
final class RoteadorDeLinks {
    var artigo: LinkDoArtigo?

    func abrir(_ url: URL) {
        guard let link = LinkDoArtigo(url: url) else { return }
        artigo = link
    }
}
