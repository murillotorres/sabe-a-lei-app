import SwiftUI

/// Seções da Biblioteca, na ordem em que aparecem.
enum CategoriaDaBiblioteca: CaseIterable {
    case constituicao, codigosPrincipais, justicaMilitar, direitoDoTrabalho

    var titulo: String {
        switch self {
        case .constituicao: "Constituição"
        case .codigosPrincipais: "Códigos principais"
        case .justicaMilitar: "Justiça Militar"
        case .direitoDoTrabalho: "Direito do Trabalho"
        }
    }
}

/// Livros da Biblioteca, na ordem em que aparecem. É o que a busca por título
/// percorre — aqui e na aba Legislação da busca principal (`BuscarView`).
enum Livro: CaseIterable, Identifiable {
    case constituicao, codigoCivil, codigoPenal, codigoProcessoCivil, codigoProcessoPenal, codigoTributarioNacional, codigoEleitoral
    case codigoDefesaConsumidor, codigoTransitoBrasileiro, codigoPenalMilitar, codigoProcessoPenalMilitar
    case clt, leiFGTS, leiTrabalhoTemporario, leiEstagio, leiGreve, leiTrabalhoDomestico

    var id: Self { self }

    /// Seções em que o livro aparece na Biblioteca — os códigos militares estão
    /// nos principais e de novo em "Justiça Militar".
    var categorias: [CategoriaDaBiblioteca] {
        switch self {
        case .constituicao: [.constituicao]
        case .codigoPenalMilitar, .codigoProcessoPenalMilitar: [.codigosPrincipais, .justicaMilitar]
        case .clt, .leiFGTS, .leiTrabalhoTemporario, .leiEstagio, .leiGreve, .leiTrabalhoDomestico: [.direitoDoTrabalho]
        default: [.codigosPrincipais]
        }
    }

    /// Seção principal — a que aparece como subtítulo nos resultados de busca.
    var categoria: CategoriaDaBiblioteca { categorias[0] }

    var slug: String {
        switch self {
        case .constituicao: ConstituicaoView.slug
        case .codigoCivil: CodigoCivilView.slug
        case .codigoPenal: CodigoPenalView.slug
        case .codigoProcessoCivil: CodigoProcessoCivilView.slug
        case .codigoProcessoPenal: CodigoProcessoPenalView.slug
        case .codigoTributarioNacional: CodigoTributarioNacionalView.slug
        case .codigoEleitoral: CodigoEleitoralView.slug
        case .codigoDefesaConsumidor: CodigoDefesaConsumidorView.slug
        case .codigoTransitoBrasileiro: CodigoTransitoBrasileiroView.slug
        case .codigoPenalMilitar: CodigoPenalMilitarView.slug
        case .codigoProcessoPenalMilitar: CodigoProcessoPenalMilitarView.slug
        case .clt: ConsolidacaoLeisTrabalhoView.slug
        case .leiFGTS: LeiFGTSView.slug
        case .leiTrabalhoTemporario: LeiTrabalhoTemporarioView.slug
        case .leiEstagio: LeiEstagioView.slug
        case .leiGreve: LeiGreveView.slug
        case .leiTrabalhoDomestico: LeiTrabalhoDomesticoView.slug
        }
    }

    /// Título do livro, o mesmo da tela dele — é nele que a busca procura.
    var titulo: String {
        switch self {
        case .constituicao: ConstituicaoView.titulo
        case .codigoCivil: CodigoCivilView.titulo
        case .codigoPenal: CodigoPenalView.titulo
        case .codigoProcessoCivil: CodigoProcessoCivilView.titulo
        case .codigoProcessoPenal: CodigoProcessoPenalView.titulo
        case .codigoTributarioNacional: CodigoTributarioNacionalView.titulo
        case .codigoEleitoral: CodigoEleitoralView.titulo
        case .codigoDefesaConsumidor: CodigoDefesaConsumidorView.titulo
        case .codigoTransitoBrasileiro: CodigoTransitoBrasileiroView.titulo
        case .codigoPenalMilitar: CodigoPenalMilitarView.titulo
        case .codigoProcessoPenalMilitar: CodigoProcessoPenalMilitarView.titulo
        case .clt: ConsolidacaoLeisTrabalhoView.titulo
        case .leiFGTS: LeiFGTSView.titulo
        case .leiTrabalhoTemporario: LeiTrabalhoTemporarioView.titulo
        case .leiEstagio: LeiEstagioView.titulo
        case .leiGreve: LeiGreveView.titulo
        case .leiTrabalhoDomestico: LeiTrabalhoDomesticoView.titulo
        }
    }

    /// Nome por extenso — subtítulo da tela do artigo.
    var nomeCompleto: String {
        self == .constituicao ? "Constituição Federal" : titulo
    }

    /// Botão que leva ao livro inteiro: "Constituição Completa", "Código Civil
    /// Completo", "Lei de Greve Completa" — concorda com o gênero do nome.
    var tituloDoLivroCompleto: String {
        let feminino = ["Constituição", "Consolidação", "Lei"].contains { titulo.hasPrefix($0) }
        return feminino ? "\(titulo) Completa" : "\(titulo) Completo"
    }

    /// Texto do card, que pode ser mais curto que o título pra caber na grade.
    var rotulo: String {
        switch self {
        case .codigoProcessoCivil: "Processo Civil"
        case .codigoProcessoPenal: "Processo Penal"
        case .codigoTributarioNacional: "Tributário"
        case .codigoDefesaConsumidor: "Consumidor"
        case .codigoTransitoBrasileiro: "Trânsito"
        case .codigoPenalMilitar: "Penal Militar"
        case .codigoProcessoPenalMilitar: "Proc. Militar"
        case .clt: "CLT"
        case .leiTrabalhoTemporario: "Temporário"
        case .leiTrabalhoDomestico: "Doméstico"
        default: titulo
        }
    }

    /// Siglas e apelidos pelos quais o livro também é procurado. Só casam com a
    /// palavra inteira — "cp" acha o Código Penal, não o CPC nem o CPP.
    var siglas: [String] {
        switch self {
        case .constituicao: ["cf", "cf88", "crfb", "federal", "carta", "magna"]
        case .codigoCivil: ["cc", "cc02"]
        case .codigoPenal: ["cp"]
        case .codigoProcessoCivil: ["cpc", "ncpc"]
        case .codigoProcessoPenal: ["cpp"]
        case .codigoTributarioNacional: ["ctn"]
        case .codigoEleitoral: ["ce"]
        case .codigoDefesaConsumidor: ["cdc"]
        case .codigoTransitoBrasileiro: ["ctb"]
        case .codigoPenalMilitar: ["cpm"]
        case .codigoProcessoPenalMilitar: ["cppm"]
        case .clt: ["clt"]
        case .leiFGTS: ["fgts"]
        case .leiTrabalhoTemporario: []
        case .leiEstagio: []
        case .leiGreve: []
        case .leiTrabalhoDomestico: ["lc150"]
        }
    }

    /// Classificação usada pelos filtros da busca (`FiltrosDaBusca`).
    var tipo: TipoDeNorma {
        switch self {
        case .constituicao: .constituicao
        case .leiFGTS, .leiTrabalhoTemporario, .leiEstagio, .leiGreve, .leiTrabalhoDomestico: .lei
        default: .codigo  // a CLT entra como código
        }
    }

    var area: AreaDoDireito {
        switch self {
        case .constituicao: .constitucional
        case .codigoCivil, .codigoProcessoCivil: .civil
        case .codigoPenal, .codigoProcessoPenal: .penal
        case .codigoTributarioNacional: .tributario
        case .codigoEleitoral: .eleitoral
        case .codigoDefesaConsumidor: .consumidor
        case .codigoTransitoBrasileiro: .transito
        case .codigoPenalMilitar, .codigoProcessoPenalMilitar: .militar
        case .clt, .leiFGTS, .leiTrabalhoTemporario, .leiEstagio, .leiGreve, .leiTrabalhoDomestico: .trabalho
        }
    }

    /// Todo o acervo atual é legislação federal.
    var abrangencia: Abrangencia { .nacional }

    static func porSlug(_ slug: String?) -> Livro? {
        allCases.first { $0.slug == slug }
    }

    /// Livros em que cada palavra digitada está no título ou é uma das siglas,
    /// sem distinguir maiúsculas, acentos, hífen nem pontuação. No título vale
    /// "contém" (e não palavra inteira) pra que a lista já reaja enquanto a
    /// palavra ainda está sendo digitada, e erro de digitação é tolerado
    /// ("constituisao", "codgo penal"). Com a busca vazia, todos.
    static func buscar(_ consulta: String) -> [Livro] {
        let palavras = BuscaTexto.tokenizar(consulta)
        guard !palavras.isEmpty else { return allCases }
        return allCases.filter { livro in
            let titulo = BuscaTexto.normalizar(livro.titulo)
            let palavrasDoTitulo = BuscaTexto.tokenizar(livro.titulo)
            return palavras.allSatisfy { palavra in
                titulo.contains(palavra)
                    || livro.siglas.contains(palavra)
                    || palavrasDoTitulo.contains { CorrecaoDeBusca.parecidas(palavra, $0) }
            }
        }
    }

    var icone: String {
        switch self {
        case .constituicao: "building.columns.fill"
        case .codigoCivil: "building.2.fill"
        case .codigoPenal: "exclamationmark.shield.fill"
        case .codigoProcessoCivil: "list.bullet.clipboard.fill"
        case .codigoProcessoPenal: "scalemass.fill"
        case .codigoTributarioNacional: "banknote.fill"
        case .codigoEleitoral: "checkmark.seal.fill"
        case .codigoDefesaConsumidor: "cart.fill"
        case .codigoTransitoBrasileiro: "car.fill"
        case .codigoPenalMilitar: "shield.lefthalf.filled"
        case .codigoProcessoPenalMilitar: "star.circle.fill"
        case .clt: "briefcase.fill"
        case .leiFGTS: "dollarsign.circle.fill"
        case .leiTrabalhoTemporario: "clock.fill"
        case .leiEstagio: "graduationcap.fill"
        case .leiGreve: "megaphone.fill"
        case .leiTrabalhoDomestico: "house.fill"
        }
    }

    var cor: Color {
        switch self {
        case .constituicao: .blue
        case .codigoCivil: .indigo
        case .codigoPenal: .red
        case .codigoProcessoCivil: .green
        case .codigoProcessoPenal: .orange
        case .codigoTributarioNacional: .teal
        case .codigoEleitoral: .purple
        case .codigoDefesaConsumidor: .pink
        case .codigoTransitoBrasileiro: .cyan
        case .codigoPenalMilitar: .brown
        case .codigoProcessoPenalMilitar: .gray
        case .clt: .blue
        case .leiFGTS: .green
        case .leiTrabalhoTemporario: .orange
        case .leiEstagio: .purple
        case .leiGreve: .red
        case .leiTrabalhoDomestico: .teal
        }
    }

    @ViewBuilder
    var destino: some View {
        switch self {
        case .constituicao: ConstituicaoView()
        case .codigoCivil: CodigoCivilView()
        case .codigoPenal: CodigoPenalView()
        case .codigoProcessoCivil: CodigoProcessoCivilView()
        case .codigoProcessoPenal: CodigoProcessoPenalView()
        case .codigoTributarioNacional: CodigoTributarioNacionalView()
        case .codigoEleitoral: CodigoEleitoralView()
        case .codigoDefesaConsumidor: CodigoDefesaConsumidorView()
        case .codigoTransitoBrasileiro: CodigoTransitoBrasileiroView()
        case .codigoPenalMilitar: CodigoPenalMilitarView()
        case .codigoProcessoPenalMilitar: CodigoProcessoPenalMilitarView()
        case .clt: ConsolidacaoLeisTrabalhoView()
        case .leiFGTS: LeiFGTSView()
        case .leiTrabalhoTemporario: LeiTrabalhoTemporarioView()
        case .leiEstagio: LeiEstagioView()
        case .leiGreve: LeiGreveView()
        case .leiTrabalhoDomestico: LeiTrabalhoDomesticoView()
        }
    }
}

/// Hub com todas as leis do app. Ponto único de entrada pro conteúdo, no
/// lugar das abas separadas que existiam antes.
struct BibliotecaView: View {
    @Environment(ArmazenamentoOffline.self) private var armazenamento

    private let colunas = [GridItem(.flexible()), GridItem(.flexible())]

    @State private var searchText = ""
    @State private var isSearchActive = false
    @FocusState private var isSearchFieldFocused: Bool

    /// O livro está salvo no aparelho e disponível offline?
    private func baixado(_ slug: String) -> Bool {
        armazenamento.estado(de: slug).disponivelOffline
    }

    private var livrosExibidos: [Livro] {
        Livro.buscar(searchText)
    }

    /// Os livros exibidos separados por categoria; categoria sem nenhum livro
    /// (na busca) some junto com o subtítulo.
    private var secoes: [(categoria: CategoriaDaBiblioteca, livros: [Livro])] {
        let exibidos = livrosExibidos
        return CategoriaDaBiblioteca.allCases.compactMap { categoria in
            let livros = exibidos.filter { $0.categorias.contains(categoria) }
            return livros.isEmpty ? nil : (categoria, livros)
        }
    }

    /// Botão de busca da navigation bar — sem `.buttonStyle` de propósito: dentro
    /// de um `ToolbarItem` o sistema já desenha o vidro (ver `LeiArtigosView`).
    private var botaoDeBusca: some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) {
                isSearchActive = true
            }
        } label: {
            Image(systemName: "magnifyingglass")
        }
        .accessibilityLabel("Pesquisar")
    }

    private func cancelarBusca() {
        isSearchFieldFocused = false
        searchText = ""
        withAnimation(.snappy(duration: 0.25)) {
            isSearchActive = false
        }
    }

    var body: some View {
        ScrollView {
            if livrosExibidos.isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .padding(.top, 60)
            } else {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(secoes, id: \.categoria) { secao in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(secao.categoria.titulo)
                                .font(.title2.bold())
                                .accessibilityAddTraits(.isHeader)

                            LazyVGrid(columns: colunas, spacing: 12) {
                                ForEach(secao.livros) { livro in
                                    NavigationLink {
                                        livro.destino
                                    } label: {
                                        HomeCardView(titulo: livro.rotulo, icone: livro.icone, cor: livro.cor, baixado: baixado(livro.slug))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .animation(.snappy(duration: 0.25), value: livrosExibidos)
        .background(Color(.systemGroupedBackground))
        // Título grande, alinhado à esquerda e na altura do botão de busca
        // (`inlineLarge`), em vez do título grande abaixo da barra.
        .navigationTitle("Biblioteca Jurídica")
        .toolbarTitleDisplayMode(.inlineLarge)
        // Mesma mecânica da tela de livro (`LeiArtigosView`): com a busca ativa
        // a nav bar some e o campo, fora da toolbar, ocupa o lugar dela — quem
        // pede o foco/teclado é o próprio `BuscaNaBarraView`, num ciclo posterior.
        .toolbar(isSearchActive ? .hidden : .automatic, for: .navigationBar)
        .toolbar {
            if !isSearchActive {
                ToolbarItem(placement: .topBarTrailing) {
                    botaoDeBusca
                }
            }
        }
        .safeAreaInset(edge: .top) {
            if isSearchActive {
                BarraDeBuscaView(
                    searchText: $searchText,
                    isSearchFieldFocused: $isSearchFieldFocused,
                    prompt: "Buscar por título...",
                    fechar: cancelarBusca
                )
                .transition(.opacity)
            }
        }
    }
}

#Preview {
    NavigationStack {
        BibliotecaView()
    }
    .environment(AuthStore())
    .environment(FavoritosStore())
    .environment(ArmazenamentoOffline())
}
