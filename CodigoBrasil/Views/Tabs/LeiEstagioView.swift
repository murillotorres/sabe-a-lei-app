import SwiftUI

/// Tela de navegação da Lei do Estágio — mesma experiência dos códigos (lista agrupada,
/// busca, favoritar), sem o seletor Texto Permanente/ADCT, que não existe nessa lei.
struct LeiEstagioView: View {
    /// Identifica o livro (também usado pela Biblioteca para saber se está baixado).
    static let slug = "lei-estagio-2008"
    /// Título do livro (também usado pela busca da Biblioteca).
    static let titulo = "Lei do Estágio"

    var body: some View {
        LeiArtigosView(leiSlug: Self.slug, titulo: Self.titulo)
    }
}

#Preview {
    NavigationStack {
        LeiEstagioView()
    }
    .environment(AuthStore())
    .environment(FavoritosStore())
    .environment(ArmazenamentoOffline())
}
