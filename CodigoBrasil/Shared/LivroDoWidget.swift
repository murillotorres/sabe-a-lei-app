import SwiftUI

/// O que o widget precisa saber de cada livro — o `enum Livro` do app depende
/// das Views (`destino`) e não entra na extensão. Mesma ordem e mesmos slugs,
/// ícones e cores de `Livro` (um teste confere).
struct LivroDoWidget: Identifiable, Hashable, Sendable {
    let slug: String
    /// Nome por extenso, como no subtítulo da tela do artigo.
    let nome: String
    /// Forma curta para o cabeçalho do widget ("Art. 121 · CP").
    let sigla: String
    let icone: String
    let cor: Color

    var id: String { slug }

    static func porSlug(_ slug: String?) -> LivroDoWidget? {
        todos.first { $0.slug == slug }
    }

    static let todos: [LivroDoWidget] = [
        .init(slug: "constituicao-federal-1988", nome: "Constituição Federal", sigla: "CF", icone: "building.columns.fill", cor: .blue),
        .init(slug: "codigo-civil-2002", nome: "Código Civil", sigla: "CC", icone: "building.2.fill", cor: .indigo),
        .init(slug: "codigo-penal-1940", nome: "Código Penal", sigla: "CP", icone: "exclamationmark.shield.fill", cor: .red),
        .init(slug: "codigo-processo-civil-2015", nome: "Código de Processo Civil", sigla: "CPC", icone: "list.bullet.clipboard.fill", cor: .green),
        .init(slug: "codigo-processo-penal-1941", nome: "Código de Processo Penal", sigla: "CPP", icone: "scalemass.fill", cor: .orange),
        .init(slug: "codigo-tributario-nacional-1966", nome: "Código Tributário Nacional", sigla: "CTN", icone: "banknote.fill", cor: .teal),
        .init(slug: "codigo-eleitoral-1965", nome: "Código Eleitoral", sigla: "CE", icone: "checkmark.seal.fill", cor: .purple),
        .init(slug: "codigo-defesa-consumidor-1990", nome: "Código de Defesa do Consumidor", sigla: "CDC", icone: "cart.fill", cor: .pink),
        .init(slug: "codigo-transito-brasileiro-1997", nome: "Código de Trânsito Brasileiro", sigla: "CTB", icone: "car.fill", cor: .cyan),
        .init(slug: "codigo-penal-militar-1969", nome: "Código Penal Militar", sigla: "CPM", icone: "shield.lefthalf.filled", cor: .brown),
        .init(slug: "codigo-processo-penal-militar-1969", nome: "Código de Processo Penal Militar", sigla: "CPPM", icone: "star.circle.fill", cor: .gray),
        .init(slug: "consolidacao-leis-trabalho-1943", nome: "Consolidação das Leis do Trabalho", sigla: "CLT", icone: "briefcase.fill", cor: .blue),
        .init(slug: "lei-fgts-1990", nome: "Lei do FGTS", sigla: "FGTS", icone: "dollarsign.circle.fill", cor: .green),
        .init(slug: "lei-trabalho-temporario-1974", nome: "Lei do Trabalho Temporário", sigla: "Temporário", icone: "clock.fill", cor: .orange),
        .init(slug: "lei-estagio-2008", nome: "Lei do Estágio", sigla: "Estágio", icone: "graduationcap.fill", cor: .purple),
        .init(slug: "lei-greve-1989", nome: "Lei de Greve", sigla: "Greve", icone: "megaphone.fill", cor: .red),
        .init(slug: "lei-trabalho-domestico-2015", nome: "Lei do Trabalho Doméstico", sigla: "LC 150", icone: "house.fill", cor: .teal),
    ]
}
