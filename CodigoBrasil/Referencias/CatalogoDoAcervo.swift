import Foundation

extension Livro {
    /// Como este livro aparece citado nos textos das outras leis: o ato
    /// (tipo, número, ano), os nomes por extenso e as siglas.
    var identificacao: IdentificacaoDaNorma {
        switch self {
        case .constituicao:
            norma(.constituicao, nil, 1988, nomes: [
                "constituicao", "constituicao federal", "constituicao da republica",
                "constituicao da republica federativa do brasil",
            ], siglas: ["CF", "CRFB"])
        case .codigoCivil:
            norma(.lei, "10406", 2002, nomes: ["codigo civil", "codigo civil brasileiro"], siglas: ["CC"])
        case .codigoPenal:
            norma(.decretoLei, "2848", 1940, nomes: ["codigo penal", "codigo penal brasileiro"], siglas: ["CP"])
        case .codigoProcessoCivil:
            norma(.lei, "13105", 2015, nomes: ["codigo de processo civil"], siglas: ["CPC"])
        case .codigoProcessoPenal:
            norma(.decretoLei, "3689", 1941, nomes: ["codigo de processo penal"], siglas: ["CPP"])
        case .codigoTributarioNacional:
            norma(.lei, "5172", 1966, nomes: ["codigo tributario nacional"], siglas: ["CTN"])
        case .codigoEleitoral:
            // "CE" também é Constituição Estadual: só pelo nome.
            norma(.lei, "4737", 1965, nomes: ["codigo eleitoral"], siglas: [])
        case .codigoDefesaConsumidor:
            norma(.lei, "8078", 1990, nomes: [
                "codigo de defesa do consumidor", "codigo de protecao e defesa do consumidor",
            ], siglas: ["CDC"])
        case .codigoTransitoBrasileiro:
            norma(.lei, "9503", 1997, nomes: ["codigo de transito brasileiro"], siglas: ["CTB"])
        case .codigoPenalMilitar:
            norma(.decretoLei, "1001", 1969, nomes: ["codigo penal militar"], siglas: ["CPM"])
        case .codigoProcessoPenalMilitar:
            norma(.decretoLei, "1002", 1969, nomes: ["codigo de processo penal militar"], siglas: ["CPPM"])
        case .clt:
            norma(.decretoLei, "5452", 1943, nomes: ["consolidacao das leis do trabalho"], siglas: ["CLT"])
        case .leiFGTS:
            norma(.lei, "8036", 1990, nomes: [], siglas: [])
        case .leiTrabalhoTemporario:
            norma(.lei, "6019", 1974, nomes: [], siglas: [])
        case .leiEstagio:
            norma(.lei, "11788", 2008, nomes: [], siglas: [])
        case .leiGreve:
            norma(.lei, "7783", 1989, nomes: [], siglas: [])
        case .leiTrabalhoDomestico:
            norma(.leiComplementar, "150", 2015, nomes: [], siglas: [])
        }
    }

    private func norma(
        _ tipo: NormaCitada.Tipo, _ numero: String?, _ ano: Int, nomes: [String], siglas: [String]
    ) -> IdentificacaoDaNorma {
        IdentificacaoDaNorma(slug: slug, tipo: tipo, numero: numero, ano: ano, nomes: nomes, siglas: siglas)
    }
}

extension CatalogoDeNormas {
    /// As leis da Biblioteca. Livro novo entra aqui sozinho, pelo `Livro`.
    static let acervo = CatalogoDeNormas(normas: Livro.allCases.map(\.identificacao))
}
