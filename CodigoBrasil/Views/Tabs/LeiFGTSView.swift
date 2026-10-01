import SwiftUI

/// Tela de navegação da Lei do FGTS — mesma experiência dos códigos (lista agrupada,
/// busca, favoritar), sem o seletor Texto Permanente/ADCT, que não existe nessa lei.
struct LeiFGTSView: View {
    /// Identifica o livro (também usado pela Biblioteca para saber se está baixado).
    static let slug = "lei-fgts-1990"
    /// Título do livro (também usado pela busca da Biblioteca).
    static let titulo = "Lei do FGTS"

    var body: some View {
        LeiArtigosView(leiSlug: Self.slug, titulo: Self.titulo)
    }
}

#Preview {
    NavigationStack {
        LeiFGTSView()
    }
    .environment(AuthStore())
    .environment(FavoritosStore())
    .environment(ArmazenamentoOffline())
}
