import SwiftUI

/// Tela de navegação da Lei de Greve — mesma experiência dos códigos (lista agrupada,
/// busca, favoritar), sem o seletor Texto Permanente/ADCT, que não existe nessa lei.
struct LeiGreveView: View {
    /// Identifica o livro (também usado pela Biblioteca para saber se está baixado).
    static let slug = "lei-greve-1989"
    /// Título do livro (também usado pela busca da Biblioteca).
    static let titulo = "Lei de Greve"

    var body: some View {
        LeiArtigosView(leiSlug: Self.slug, titulo: Self.titulo)
    }
}

#Preview {
    NavigationStack {
        LeiGreveView()
    }
    .environment(AuthStore())
    .environment(FavoritosStore())
    .environment(ArmazenamentoOffline())
}
