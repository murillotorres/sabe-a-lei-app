import SwiftUI

/// Tela de navegação da Consolidação das Leis do Trabalho — mesma experiência dos códigos (lista agrupada,
/// busca, favoritar), sem o seletor Texto Permanente/ADCT, que não existe nessa lei.
struct ConsolidacaoLeisTrabalhoView: View {
    /// Identifica o livro (também usado pela Biblioteca para saber se está baixado).
    static let slug = "consolidacao-leis-trabalho-1943"
    /// Título do livro (também usado pela busca da Biblioteca).
    static let titulo = "Consolidação das Leis do Trabalho"

    var body: some View {
        LeiArtigosView(leiSlug: Self.slug, titulo: Self.titulo)
    }
}

#Preview {
    NavigationStack {
        ConsolidacaoLeisTrabalhoView()
    }
    .environment(AuthStore())
    .environment(FavoritosStore())
    .environment(ArmazenamentoOffline())
}
