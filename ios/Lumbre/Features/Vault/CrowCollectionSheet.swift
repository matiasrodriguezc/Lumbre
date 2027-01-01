import LumbreCore
import LumbreDesign
import SwiftUI

/// Lo que juntó el cuervo (flag `crow_collection`): seis hallazgos curados por mes, de arte, ciencia y cultura. Cada
/// colección es un drop: durante su mes, cada uno se guarda en la Colección por el mismo camino que la biblioteca de
/// ejemplos (el servidor lo guarda como está en la base); después queda en el archivo, para leer.
struct CrowCollectionSheet: View {
    /// La del mes primero, si hay; después las pasadas. La hoja las vuelve a pedir para tener el archivo completo.
    let collections: [CrowCollection]
    /// `today` o `vault`: de dónde se abrió.
    let entry: String

    @Environment(\.api) private var api
    @Environment(\.dismiss) private var dismiss
    @State private var loaded: [CrowCollection]?

    private var all: [CrowCollection] { loaded ?? collections }

    var body: some View {
        NavigationStack {
            Group {
                if let first = all.first {
                    CrowCollectionPage(collection: first, archive: Array(all.dropFirst()))
                } else {
                    CrowLoader(width: 56)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityLabel(Text("Cargando"))
                }
            }
            .background(Palette.surface)
            .navigationDestination(for: CrowCollection.self) { collection in
                CrowCollectionPage(collection: collection, archive: [])
                    .background(Palette.surface)
                    .brandBackButton()
            }
            .toolbar {
                SheetCloseToolbarItem { dismiss() }
            }
            .task {
                if let fresh = try? await api.crowCollections(), !fresh.isEmpty { loaded = fresh }
            }
            .onAppear {
                Analytics.screen("crow_collection")
                Analytics.track(.crowCollectionOpened(entry: entry))
            }
        }
        .presentationDetents([.large])
    }

    /// "Enero", "January": el mes de la colección, en el idioma de la app.
    static func monthName(_ collection: CrowCollection) -> String? {
        guard let name = monthInSentence(collection) else { return nil }
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    /// "enero", "January": para el medio de una frase.
    static func monthInSentence(_ collection: CrowCollection) -> String? {
        collection.date?.formatted(.dateTime.month(.wide))
    }
}

/// Una colección: la del mes, con Guardar; una pasada, para leer.
struct CrowCollectionPage: View {
    let collection: CrowCollection
    /// Las de meses anteriores, al pie de la del mes.
    let archive: [CrowCollection]

    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    /// Los que ya están en la Colección (por título) o se guardaron ahora.
    @State private var saved: Set<CrowFind.ID> = []
    @State private var saving: CrowFind.ID?
    @State private var saveError: String?
    /// El servidor dijo que cerró (se abrió a fin de mes y pasó la medianoche): queda para leer.
    @State private var closedNow = false

    private var isOpen: Bool { collection.isOpen() && !closedNow }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                header
                VStack(spacing: 0) {
                    ForEach(Array(collection.finds.enumerated()), id: \.element.id) { offset, find in
                        row(find, index: offset)
                    }
                }
                if let saveError {
                    ActionNotice(text: "\(saveError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                }
                if !archive.isEmpty {
                    archiveList
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s8)
        }
        .navigationTitle(Text(verbatim: ""))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: collection.id) { await loadSaved() }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s2) {
                if let month = CrowCollectionSheet.monthName(collection) {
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
                if let curator = CrowCuratorLine.curator(of: collection) {
                    CrowCuratorLine(curator: curator, font: .subheadline)
                }
                Text(isOpen ? "Seis hallazgos de arte, ciencia y cultura. Guardá los que quieras cruzar con los tuyos."
                            : "Seis hallazgos de arte, ciencia y cultura.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                // Cuánto queda, dicho con calma: sin cuenta regresiva.
                if let month = CrowCollectionSheet.monthInSentence(collection) {
                    Text(isOpen ? "Queda hasta fin de \(month)." : "Esta fue la colección de \(month). Queda para leer.")
                        .font(.footnote)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Space.s1)
                }
            }
            Spacer(minLength: 0)
            TwigPile(count: collection.finds.count)
                .frame(width: 72)
                .accessibilityHidden(true)
        }
        .padding(.top, Space.s2)
    }

    private func row(_ find: CrowFind, index: Int) -> some View {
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
                if isSaved {
                    HStack(spacing: Space.s1) {
                        BrandIcon(.twig)
                        Text("En tu Colección")
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.inkMuted)
                    .frame(minHeight: 44)
                    .padding(.top, Space.s1)
                    .accessibilityHidden(true)
                } else if isOpen {
                    Button {
                        Task { await save(find, index: index) }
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
                    .padding(.top, Space.s1)
                    .accessibilityHidden(true)
                }
            }
        }
        .accessibilityValue(isSaved ? Text("En tu Colección") : Text(verbatim: ""))
        .modifier(SaveActionModifier(enabled: isOpen && !isSaved && saving == nil) {
            Task { await save(find, index: index) }
        })
    }

    /// Los meses anteriores: se leen, no se guardan.
    private var archiveList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Meses anteriores")
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Space.s6)
                .padding(.bottom, Space.s2)
            ForEach(archive) { past in
                NavigationLink(value: past) {
                    QuietLinkLabel(LocalizedStringKey(CrowCollectionSheet.monthName(past) ?? past.id),
                                   value: past.date.map { Text(verbatim: $0.formatted(.dateTime.year())) })
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func loadSaved() async {
        guard let concepts = try? await api.concepts() else { return }
        let titles = Set(concepts.map(\.title))
        saved.formUnion(collection.finds.filter { titles.contains($0.title) }.map(\.id))
    }

    private func save(_ find: CrowFind, index: Int) async {
        guard isOpen, saving == nil, !saved.contains(find.id) else { return }
        saving = find.id
        saveError = nil
        defer { saving = nil }
        do {
            try await SeedLibrary.saveCurated(title: find.title, thesis: find.thesis, category: find.field,
                                              principle: find.principle, crowFind: collection.reference(to: index), api: api)
            withAnimation { _ = saved.insert(find.id) }
            Analytics.track(.crowFindSaved(position: index + 1))
            appModel.dataChanged()
            appModel.showToast(String(localized: "Hallazgo guardado"), after: .zero)
        } catch LumbreAPIError.crowCollectionClosed {
            withAnimation { closedNow = true }
        } catch {
            saveError = error.localizedDescription
        }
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
                if let curator = CrowCuratorLine.curator(of: collection) {
                    // Curadores invitados: este mes las ramitas las eligió alguien de afuera, y se dice.
                    Text("Este mes las ramitas no las elegí yo. Por si alguna encaja con las tuyas.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    CrowCuratorLine(curator: curator, font: .footnote)
                } else {
                    Text("Este mes junté seis ramitas de otros mundos. Por si alguna encaja con las tuyas.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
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

/// Curadores invitados (flag `guest_curators`): "Elegido por …" y la línea de quien eligió, en su voz (entre comillas:
/// no es el cuervo el que habla). Sin curador no se muestra nada.
struct CrowCuratorLine: View {
    let curator: CrowCurator
    let font: Font

    static func curator(of collection: CrowCollection) -> CrowCurator? {
        FeatureFlag.guestCurators.isEnabled ? collection.curator : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Elegido por \(curator.name)")
                .font(font.weight(.semibold))
                .foregroundStyle(Palette.ink)
            Text(verbatim: "“\(curator.note)”")
                .font(font)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Lo que juntó el cuervo") {
    CrowCollectionSheet(collections: MockData.crowCollections, entry: "preview")
        .environment(AppModel())
}
#endif
