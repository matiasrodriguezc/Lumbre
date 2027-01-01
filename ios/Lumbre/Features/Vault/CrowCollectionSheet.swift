import LumbreCore
import LumbreDesign
import SwiftUI

/// Lo que juntó el cuervo (flag `crow_collection`): seis hallazgos curados del mes, de arte, ciencia y cultura. Cada uno
/// se guarda en la Colección por el mismo camino que la biblioteca de ejemplos, con su título, su principio y su campo.
struct CrowCollectionSheet: View {
    let collection: CrowCollection
    /// `today` o `vault`: de dónde se abrió.
    let entry: String

    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @Environment(\.dismiss) private var dismiss
    /// Los que ya están en la Colección (por título) o se guardaron ahora.
    @State private var saved: Set<CrowFind.ID> = []
    @State private var saving: CrowFind.ID?
    @State private var saveError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    header
                    VStack(spacing: 0) {
                        ForEach(Array(collection.finds.enumerated()), id: \.element.id) { offset, find in
                            row(find, position: offset + 1)
                        }
                    }
                    if let saveError {
                        ActionNotice(text: "\(saveError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                    }
                    Text("El mes que viene, otras seis.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, Space.s2)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s8)
            }
            .background(Palette.surface)
            .navigationTitle(Text(verbatim: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                SheetCloseToolbarItem { dismiss() }
            }
            .task { await loadSaved() }
            .onAppear {
                Analytics.screen("crow_collection")
                Analytics.track(.crowCollectionOpened(entry: entry))
            }
        }
        .presentationDetents([.large])
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s2) {
                if let month = Self.monthName(collection) {
                    Text(month)
                        .font(.caption.weight(.medium))
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .foregroundStyle(Palette.inkMuted)
                }
                Text("Lo que juntó el cuervo")
                    .lumbreDisplay(.title2)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Seis hallazgos de arte, ciencia y cultura. Guardá los que quieras cruzar con los tuyos.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            TwigPile(count: collection.finds.count)
                .frame(width: 72)
                .accessibilityHidden(true)
        }
        .padding(.top, Space.s2)
    }

    private func row(_ find: CrowFind, position: Int) -> some View {
        let isSaved = saved.contains(find.id)
        return DiscoveryRow(title: find.title, thesis: find.thesis, category: find.field, thesisLineLimit: nil) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Principio: \(find.principle)")
                    .font(.footnote)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s1)
                if let source = find.source, !source.isEmpty {
                    Text(verbatim: source)
                        .font(.caption)
                        .italic()
                        .foregroundStyle(Palette.inkMuted)
                }
                Group {
                    if isSaved {
                        HStack(spacing: Space.s1) {
                            BrandIcon(.twig)
                            Text("En tu Colección")
                        }
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Palette.inkMuted)
                        .frame(minHeight: 44)
                    } else {
                        Button {
                            Task { await save(find, position: position) }
                        } label: {
                            if saving == find.id {
                                CrowLoader(width: 26, ink: Palette.ink)
                                    .accessibilityLabel(Text("Guardando"))
                            } else {
                                Text("Guardar")
                            }
                        }
                        .buttonStyle(.lumbre(.secondary))
                        .lumbreBusy(saving == find.id)
                        .disabled(saving != nil)
                    }
                }
                .padding(.top, Space.s1)
                .accessibilityHidden(true)
            }
        }
        .accessibilityValue(isSaved ? Text("En tu Colección") : Text(verbatim: ""))
        .modifier(SaveActionModifier(enabled: !isSaved && saving == nil) {
            Task { await save(find, position: position) }
        })
    }

    private func loadSaved() async {
        guard let concepts = try? await api.concepts() else { return }
        let titles = Set(concepts.map(\.title))
        saved.formUnion(collection.finds.filter { titles.contains($0.title) }.map(\.id))
    }

    private func save(_ find: CrowFind, position: Int) async {
        guard saving == nil, !saved.contains(find.id) else { return }
        saving = find.id
        saveError = nil
        defer { saving = nil }
        do {
            try await SeedLibrary.saveCurated(title: find.title, thesis: find.thesis, category: find.field,
                                              principle: find.principle, api: api)
            withAnimation { _ = saved.insert(find.id) }
            Analytics.track(.crowFindSaved(position: position))
            appModel.dataChanged()
            appModel.showToast(String(localized: "Hallazgo guardado"), after: .zero)
        } catch {
            saveError = error.localizedDescription
        }
    }

    /// "Enero", "January": el mes de la colección, en el idioma de la app.
    static func monthName(_ collection: CrowCollection) -> String? {
        guard let date = collection.date else { return nil }
        let name = date.formatted(.dateTime.month(.wide))
        return name.prefix(1).uppercased() + name.dropFirst()
    }
}

/// VoiceOver: la fila se lee entera y "Guardar" queda como acción.
private struct SaveActionModifier: ViewModifier {
    let enabled: Bool
    let action: () -> Void

    func body(content: Content) -> some View {
        if enabled {
            content.accessibilityAction(named: Text("Guardar en la Colección"), action)
        } else {
            content
        }
    }
}

/// La tarjeta de Hoy: una vez por mes, debajo del gancho. El cuervo con el ojo en tinta: el rosa es del gancho.
struct CrowCollectionCard: View {
    let collection: CrowCollection
    let onOpen: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            CrowPose(eyeLit: false)
                .frame(width: 52)
                .padding(.top, Space.s1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Lo que juntó el cuervo")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Este mes junté seis ramitas de otros mundos. Por si alguna encaja con las tuyas.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Space.s3) {
                    Button("Ahora no", action: onClose)
                        .buttonStyle(.lumbre(.ghost, fullWidth: true))
                    Button("Ver las seis", action: onOpen)
                        .buttonStyle(.lumbre(.secondary, fullWidth: true))
                }
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
#Preview("Lo que juntó el cuervo") {
    CrowCollectionSheet(collection: MockData.crowCollection, entry: "preview")
        .environment(AppModel())
}
#endif
