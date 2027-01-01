import LumbreCore
import LumbreDesign
import SwiftUI

/// Lo que El oficio recuerda en el dispositivo: las lecciones leídas y las que Hoy ya anunció.
enum CraftStorage {
    static let readKey = "craft.read"
    static let announcedKey = "craft.announced"
}

/// El oficio (flag `craft_levels`): diez lecciones cortas sobre el oficio de las ideas, en tres niveles, como un camino de
/// ramitas que cuelga de la rama. Cada lección se abre haciendo algo, no con el tiempo. Lo dice el cuervo: los cuervos
/// jóvenes pasan su primer año junto a los padres y tardan más de un año en hacer herramientas como un adulto, probando
/// cerca de ellos (Holzhaider, Hunt y Gray 2010). No decimos que los padres enseñan.
struct CraftPathView: View {
    /// Abre una lección (la pantalla que la contiene la apila).
    let onOpen: (CraftLesson) -> Void

    @Environment(\.api) private var api
    @Environment(\.dataVersion) private var dataVersion
    @AppStorage(CraftStorage.readKey) private var readStored = ""
    @State private var progress: CraftProgress?
    @State private var tracked = false

    private var path: CraftPath? {
        progress.map { CraftPath(progress: $0, read: CraftPath.decode(readStored)) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                if let path {
                    ForEach(CraftLevel.allCases, id: \.self) { level in
                        levelSection(level, path: path)
                    }
                } else {
                    CrowLoadingScreen()
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s8)
        }
        .neuralBackground()
        .navigationTitle("El oficio")
        .navigationBarTitleDisplayMode(.large)
        .task(id: dataVersion) { await load() }
        .onAppear { Analytics.screen("craft") }
    }

    /// El único rosa de la pantalla: el ojo del cuervo, sobre negro.
    private var header: some View {
        HStack(alignment: .top, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Yo tardé más de un año en hacer herramientas como un adulto. Aprendí cerca de los míos, probando.")
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Los cuervos jóvenes pasan su primer año junto a sus padres y aprenden a fuerza de intentos (Holzhaider, Hunt y Gray 2010). Acá es igual: cada lección se abre cuando hacés algo.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            CrowPose(eyeLit: true)
                .frame(width: 64)
                .accessibilityHidden(true)
        }
        .padding(.top, Space.s2)
    }

    private func levelSection(_ level: CraftLevel, path: CraftPath) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Nivel \(level.rawValue)")
                .font(.caption.weight(.medium))
                .textCase(.uppercase)
                .tracking(0.8)
                .foregroundStyle(Palette.inkMuted)
            Text(level.name)
                .lumbreSectionTitle()
                .foregroundStyle(path.isStarted(level) ? Palette.ink : Palette.inkMuted)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, Space.s2)
            ForEach(path.lessons(in: level)) { lesson in
                row(lesson, state: path.state(of: lesson), progress: path.progress)
            }
        }
    }

    @ViewBuilder
    private func row(_ lesson: CraftLesson, state: CraftLessonState, progress: CraftProgress) -> some View {
        let copy = lesson.copy
        let content = HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(copy.title)
                    .font(.headline)
                    .foregroundStyle(state == .locked ? Palette.inkMuted : Palette.ink)
                    .multilineTextAlignment(.leading)
                stateLine(lesson, state: state, progress: progress)
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            if state != .locked { QuietChevron() }
        }
        .padding(.vertical, Space.s2)
        .frame(minHeight: 44)
        .axonRow(spacing: 0) {
            Twig(isDim: state == .locked)
                .frame(width: 24)
                .rotationEffect(.degrees(state == .done ? -30 : 0))
                .background(Circle().fill(Palette.bg).frame(width: 14, height: 14))
        }
        .contentShape(Rectangle())

        if state == .locked {
            content
                .accessibilityElement(children: .combine)
        } else {
            Button { onOpen(lesson) } label: { content }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
        }
    }

    private func stateLine(_ lesson: CraftLesson, state: CraftLessonState, progress: CraftProgress) -> Text {
        switch state {
        case .done: return Text("Leída")
        case .open: return Text("Para leer")
        case .locked:
            let missing = lesson.requirement.remaining(in: progress)
            let left = missing == 1 ? Text("Falta 1.") : Text("Faltan \(missing).")
            return Text(lesson.unlockHint) + Text(verbatim: " ") + left
        }
    }

    private func load() async {
        let loaded = (try? await api.craftProgress()) ?? progress ?? .empty
        progress = loaded
        if !tracked {
            tracked = true
            Analytics.track(.craftPathOpened(entry: "profile", unlocked: CraftPath(progress: loaded, read: []).unlocked.count))
        }
    }
}

/// Una lección: lectura tranquila, con su ejercicio y un botón que lleva al lugar donde se hace.
struct CraftLessonView: View {
    let lesson: CraftLesson
    /// `path` (desde El oficio) o `today` (desde la tarjeta de Hoy).
    let entry: String
    /// Para cerrar la hoja antes de ir a otro lado (desde Hoy).
    var onLeave: (() -> Void)?

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @AppStorage(CraftStorage.readKey) private var readStored = ""
    @State private var isWritingPrinciples = false
    @State private var isOpening = false

    var body: some View {
        let copy = lesson.copy
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("Nivel \(lesson.level.rawValue) · \(lesson.level.name) · Lección \(lesson.number)")
                        .font(.caption.weight(.medium))
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .foregroundStyle(Palette.inkMuted)
                    Text(copy.title)
                        .lumbreDisplay(.title2)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                VStack(alignment: .leading, spacing: Space.s4) {
                    ForEach(copy.paragraphs, id: \.self) { paragraph in
                        Text(paragraph)
                            .font(.body)
                            .foregroundStyle(Palette.ink)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let source = copy.source {
                        Text(source)
                            .font(.footnote)
                            .foregroundStyle(Palette.inkMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                exercise(copy)
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s8)
            .frame(maxWidth: 640, alignment: .leading)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: ""))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            Analytics.screen("craft_lesson")
            Analytics.track(.craftLessonOpened(lesson: lesson.id, entry: entry))
            var read = CraftPath.decode(readStored)
            read.insert(lesson)
            readStored = CraftPath.encode(read)
        }
        .sheet(isPresented: $isWritingPrinciples) {
            NavigationStack {
                PrinciplesEditor(source: "craft", onCancel: { isWritingPrinciples = false })
            }
        }
    }

    private func exercise(_ copy: CraftLessonCopy) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s2) {
                BrandIcon(.feather)
                    .foregroundStyle(Palette.ink)
                Text("Para probar")
                    .font(.caption.weight(.medium))
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .foregroundStyle(Palette.inkMuted)
            }
            Text(copy.exercise)
                .font(.body)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: go) {
                if isOpening {
                    CrowLoader(width: 28)
                } else {
                    Text(copy.action)
                }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            .disabled(isOpening)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    /// Lleva al lugar del ejercicio. Desde Hoy, primero cierra la hoja.
    private func go() {
        Analytics.track(.craftExerciseTapped(lesson: lesson.id, place: lesson.place.rawValue))
        switch lesson.place {
        case .principles:
            isWritingPrinciples = true
        case .capture:
            onLeave?()
            appModel.presentCapture(entry: "craft")
        case .collection:
            onLeave?()
            appModel.selectedTab = .vault
        case .today:
            onLeave?()
            appModel.open(.today)
        case .planner:
            isOpening = true
            Task {
                // El último gancho guardado: ahí están "La prueba más chica" y "Una pregunta difícil".
                let saved = (try? await api.recentSparks())?.first { $0.status == .saved }
                isOpening = false
                onLeave?()
                appModel.open(saved.map { .planner($0.id) } ?? .today)
            }
        }
    }
}

/// Desde la tarjeta de Hoy: la lección en una hoja.
struct CraftLessonSheet: View {
    let lesson: CraftLesson
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CraftLessonView(lesson: lesson, entry: "today", onLeave: { dismiss() })
                .toolbar { SheetCloseToolbarItem { dismiss() } }
        }
        .presentationDetents([.large])
    }
}

/// Hoy: se abrió una lección nueva. Una vez por lección. El cuervo con el ojo en tinta: el rosa de Hoy es el gancho.
struct CraftLessonCard: View {
    let lesson: CraftLesson
    let onOpen: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            CrowPose(eyeLit: false)
                .frame(width: 52)
                .padding(.top, Space.s1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("El oficio")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Por lo que hiciste, se abrió una lección: «\(lesson.copy.title)». Se lee en un minuto.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Space.s3) {
                    Button("Ahora no", action: onClose)
                        .buttonStyle(.lumbre(.ghost, fullWidth: true))
                    Button("Leerla", action: onOpen)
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
#Preview("El oficio") {
    NavigationStack {
        CraftPathView(onOpen: { _ in })
    }
    .environment(AppModel())
}

#Preview("Lección") {
    NavigationStack {
        CraftLessonView(lesson: .distantFields, entry: "preview")
    }
    .environment(AppModel())
}
#endif

#if DEBUG
/// `-open craft`: El oficio en una hoja, para revisarlo sin tocar el simulador.
struct DebugCraftSheet: View {
    @State private var path: [CraftLesson] = []

    var body: some View {
        NavigationStack(path: $path) {
            CraftPathView { path.append($0) }
                .navigationDestination(for: CraftLesson.self) { CraftLessonView(lesson: $0, entry: "path").brandBackButton() }
        }
    }
}
#endif
