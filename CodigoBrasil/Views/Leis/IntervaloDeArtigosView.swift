import SwiftUI

/// "arts. 121 a 128" tocado num texto: os artigos do intervalo, já confirmados.
struct IntervaloDoLink: Identifiable, Hashable {
    let leiSlug: String
    let parte: String
    let de: Artigo
    let ate: Artigo

    var id: String { "\(leiSlug)-\(parte)-\(de.id)-\(ate.id)" }

    var titulo: String { "Arts. \(de.numero) a \(ate.numero)" }
}

/// A lista dos artigos de um intervalo citado, para escolher qual abrir — em
/// vez de um link por artigo no meio do texto.
struct IntervaloDeArtigosView: View {
    let intervalo: IntervaloDoLink
    let abrir: (Artigo) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var artigos: [Artigo]?
    @State private var falhou = false

    private var livro: Livro? { Livro.porSlug(intervalo.leiSlug) }

    var body: some View {
        NavigationStack {
            conteudo
                .navigationTitle(intervalo.titulo)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if let nome = livro?.nomeCompleto {
                        ToolbarItem(placement: .principal) {
                            VStack(spacing: 1) {
                                Text(intervalo.titulo).font(.headline)
                                Text(nome).font(.footnote).foregroundStyle(.secondary)
                            }
                            .lineLimit(1)
                            .accessibilityElement(children: .combine)
                            .accessibilityAddTraits(.isHeader)
                        }
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Fechar") { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .task { await carregar() }
    }

    @ViewBuilder
    private var conteudo: some View {
        if let artigos {
            List(artigos) { artigo in
                Button {
                    abrir(artigo)
                } label: {
                    LinhaDoIntervalo(artigo: artigo)
                }
            }
            .listStyle(.plain)
        } else if falhou {
            ContentUnavailableView {
                Label("Não foi possível carregar", systemImage: "exclamationmark.triangle")
            } actions: {
                Button("Tentar novamente") {
                    Task { await carregar() }
                }
            }
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func carregar() async {
        falhou = false
        do {
            artigos = try await IndiceDeArtigos.shared.intervalo(
                leiSlug: intervalo.leiSlug, parte: intervalo.parte, de: intervalo.de, ate: intervalo.ate
            )
        } catch {
            falhou = true
        }
    }
}

/// "Art. 121" com a rubrica (ou o começo do caput) embaixo.
private struct LinhaDoIntervalo: View {
    let artigo: Artigo

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(artigo.titulo)
                    .fonteDoLivro(.headline)
                    .foregroundStyle(.tint)
                if artigo.revogado {
                    Text("Revogado")
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.red.opacity(0.15), in: Capsule())
                        .foregroundStyle(.red)
                }
            }
            Text(artigo.rubrica ?? artigo.caput)
                .fonteDoLivro(.subheadline)
                .foregroundStyle(artigo.rubrica == nil ? .secondary : .primary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
