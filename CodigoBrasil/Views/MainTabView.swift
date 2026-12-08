import SwiftUI

struct MainTabView: View {
    @Environment(AuthStore.self) private var authStore
    @Environment(FavoritosStore.self) private var favoritosStore
    @Environment(EstudosStore.self) private var estudos
    @Environment(RoteadorDeLinks.self) private var roteador
    @State private var aba = Aba.principal

    enum Aba: Hashable {
        case principal, biblioteca, buscar, perfil
    }

    var body: some View {
        @Bindable var roteador = roteador
        TabView(selection: $aba) {
            PrincipalView()
                .tabItem {
                    Label("Principal", systemImage: "house.fill")
                }
                .tag(Aba.principal)

            // BibliotecaView não tem NavigationStack próprio (também é empilhada
            // a partir do card na Principal), então precisa de um aqui como raiz da aba.
            // Também é onde abre o artigo vindo do widget (`RoteadorDeLinks`).
            NavigationStack {
                BibliotecaView()
                    .navigationDestination(item: $roteador.artigo) { link in
                        ArtigoDetailView(artigoId: link.artigoId, livro: Livro.porSlug(link.leiSlug))
                    }
            }
            .tabItem {
                Label("Biblioteca", systemImage: "books.vertical.fill")
            }
            .tag(Aba.biblioteca)

            BuscarView()
                .tabItem {
                    Label("Buscar", systemImage: "magnifyingglass")
                }
                .tag(Aba.buscar)

            PerfilView()
                .tabItem {
                    Label("Perfil", systemImage: "person.crop.circle.fill")
                }
                .tag(Aba.perfil)
        }
        .onChange(of: roteador.artigo, initial: true) { _, link in
            if link != nil { aba = .biblioteca }
        }
        .task(id: authStore.currentUser?.id) {
            if let token = authStore.token, let usuarioId = authStore.currentUser?.id {
                estudos.entrar(usuarioId: usuarioId, token: token)
                await favoritosStore.carregar(token: token)
            } else {
                favoritosStore.limpar()
                estudos.sair()
            }
        }
    }
}

#Preview {
    MainTabView()
        .environment(AuthStore())
        .environment(FavoritosStore())
        .environment(ArmazenamentoOffline())
        .environment(EstudosStore())
        .environment(RoteadorDeLinks())
}
