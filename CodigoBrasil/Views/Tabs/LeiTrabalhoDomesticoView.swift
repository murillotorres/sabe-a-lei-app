import SwiftUI

/// Tela de navegação da Lei do Trabalho Doméstico — mesma experiência dos códigos (lista agrupada,
/// busca, favoritar), sem o seletor Texto Permanente/ADCT, que não existe nessa lei.
struct LeiTrabalhoDomesticoView: View {
    /// Identifica o livro (também usado pela Biblioteca para saber se está baixado).
    static let slug = "lei-trabalho-domestico-2015"
    /// Título do livro (também usado pela busca da Biblioteca).
    static let titulo = "Lei do Trabalho Doméstico"

    var body: some View {
        LeiArtigosView(leiSlug: Self.slug, titulo: Self.titulo)
    }
}

#Preview {
    NavigationStack {
        LeiTrabalhoDomesticoView()
    }
    .environment(AuthStore())
    .environment(FavoritosStore())
    .environment(ArmazenamentoOffline())
}
