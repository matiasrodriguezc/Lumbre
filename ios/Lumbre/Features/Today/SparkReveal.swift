import LumbreCore
import LumbreDesign
import SwiftUI

/// La chispa protagonista de Hoy. Si todavía no se vio, muestra el estado previo y hace el reveal:
/// el único momento coreografiado de la app (design/system/README.md, "Movimiento y háptica").
struct SparkHero: View {
    let spark: Spark
    /// `spark_revealed.entry`: `app`, `push` o `widget`.
    var entry = "app"
    var onChange: (Spark) -> Void = { _ in }
    /// Abre el planificador en la navegación de Hoy (el modal del reveal no tiene una propia).
    var onPlan: (Spark.ID) -> Void = { _ in }
    /// Proyectos en la mira (paso 99): cambiar de proyecto o "Libre por hoy" rearma el gancho pendiente.
    var onAimChanged: (TodayState) -> Void = { _ in }

    @Environment(\.api) private var api
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.todayVisits) private var todayVisits
    @AppStorage("hasSeenSpark") private var hasSeenSpark = false
    @State private var phase: Phase
    @State private var collisions = 0
    /// El reveal pasa en un modal sobre el fondo desenfocado.
    @State private var isShowingReveal = false
    /// El toque en "Hacé gancho": el reloj de la coreografía del modal.
    @State private var revealStart: Date?

    enum Phase: Int, Comparable {
        case idle, approaching, revealed
        static func < (lhs: Phase, rhs: Phase) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    init(spark: Spark, entry: String = "app", onPlan: @escaping (Spark.ID) -> Void = { _ in }, onChange: @escaping (Spark) -> Void = { _ in },
         onAimChanged: @escaping (TodayState) -> Void = { _ in }) {
        self.spark = spark
        self.entry = entry
        self.onPlan = onPlan
        self.onChange = onChange
        self.onAimChanged = onAimChanged
        _phase = State(initialValue: spark.isPending ? .idle : .revealed)
    }

    var body: some View {
        ZStack(alignment: .top) {
            if phase < .revealed {
                neuralStage
                    .transition(.opacity)
            } else {
                SparkCard(a: SparkSide(spark.conceptA), b: SparkSide(spark.conceptB), title: spark.title, explanation: spark.body) {
                    SparkActions(spark: spark, onChange: onChange)
                }
                .transition(reduceMotion ? .opacity : .scale(scale: 0.94, anchor: .center).combined(with: .opacity))
            }
        }
        .sensoryFeedback(.success, trigger: collisions)
        .fullScreenCover(isPresented: $isShowingReveal) {
            if let revealStart {
                // El material y el velo van adentro del modal, en el mismo fundido que el panel.
                SynapseRevealModal(spark: spark, start: revealStart, isRevealed: phase == .revealed, onChange: onChange, onPlan: {
                    dismissRevealWithoutSliding()
                    Task {
                        try? await Task.sleep(for: .milliseconds(100))
                        onPlan(spark.id)
                    }
                }) { dismissRevealWithoutSliding(); PushAsk.shared.revealClosed() }
                    .presentationBackground(.clear)
            }
        }
    }

    // MARK: Estado previo

    /// Sin tarjeta: el cuervo que llega a la horquilla, el aviso y el botón negro (el rosa siempre sobre negro).
    private var neuralStage: some View {
        VStack(spacing: Space.s4) {
            // Sin adelantar el par (paso 95n): qué dos hallazgos se unen se ve recién en el reveal.
            // El cuervo llega a la horquilla cada vez que se entra a Hoy y queda con el pico en el nudo (paso 95o).
            CrowArrivesAtFork()
                .frame(maxWidth: 360)
                .frame(maxWidth: .infinity)
                .padding(.top, Space.s6)
                .id(todayVisits)
            VStack(spacing: Space.s1) {
                if FeatureFlag.projectAim.isEnabled, spark.mode == .daily, let aimed = spark.aimedProject {
                    AimLine(project: aimed, onChanged: onAimChanged)
                        .padding(.bottom, Space.s1)
                }
                Text(spark.mode == .daily ? "Tenés un gancho disponible" : "Tenés un gancho extra disponible")
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
            }
            Button(action: ignite) {
                Label {
                    Text("Hacé gancho")
                } icon: {
                    // Con el cuervo, el ganchito del color del texto: el rosa de Hoy es el ojo del contador.
                    HookGlyph().frame(width: 34).rotationEffect(.degrees(-30))
                }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            .disabled(phase > .idle)
            .opacity(phase > .idle ? 0 : 1)
            .accessibilityHint("Revela el gancho")
            // Con el cuervo en la horquilla, el botón respira un poco más debajo del texto (paso 95o).
            .padding(.top, Space.s4)
        }
        .padding(.vertical, Space.s2)
    }

    // MARK: Coreografía

    /// La coreografía de design/reveal (900 ms desde el toque, más lo que tarda el cuervo en tallar). El modal
    /// aparece en el mismo toque, sin espera, y anima solo con `SynapseRevealTimeline`; acá queda lo que no es
    /// animación: el háptico al prender el nudo y, al final, el cierre habilitado, el anuncio, `spark_revealed` y
    /// `revealSpark`. Con Reducir movimiento: fundido de 200 ms y todo eso al final del fundido.
    private func ignite() {
        guard phase == .idle else { return }
        let motionReduced = reduceMotion
        revealStart = .now
        // Sin el deslizamiento de la hoja. Detrás del velo, el botón de Hoy se apaga y no se puede volver a tocar.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            phase = .approaching
            isShowingReveal = true
        }
        Task { @MainActor in
            let clock = ContinuousClock()
            let start = clock.now
            if motionReduced {
                try? await clock.sleep(until: start + .seconds(SynapseRevealTimeline.reducedDuration))
                collisions += 1
            } else {
                try? await clock.sleep(until: start + .seconds(SynapseRevealTimeline.ignition))
                collisions += 1
                try? await clock.sleep(until: start + .seconds(SynapseRevealTimeline.duration))
            }
            withAnimation(.timingCurve(0, 0, 0.2, 1, duration: 0.2)) { phase = .revealed }
            // Prioridad alta: el foco que pasa al título no lo corta.
            var summary = AttributedString(spark.accessibilitySummary)
            summary.accessibilitySpeechAnnouncementPriority = .high
            AccessibilityNotification.Announcement(summary).post()
            await finishReveal(motionReduced: motionReduced)
        }
    }

    private func finishReveal(motionReduced: Bool) async {
        Analytics.track(.sparkRevealed(mode: spark.mode, isFirst: !hasSeenSpark, entry: entry, reduceMotion: motionReduced))
        hasSeenSpark = true
        var revealed = spark
        revealed.status = .revealed
        onChange(revealed)
        // Ya vio el gancho del día: el aviso local de hoy sobra.
        if spark.mode == .daily { SparkReminder.todayOpened() }
        try? await api.revealSpark(id: spark.id)
    }

    /// El modal ya hizo su fundido de cierre: se va sin la animación de la hoja.
    private func dismissRevealWithoutSliding() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { isShowingReveal = false }
    }
}

#if DEBUG
#Preview("Por revelar") {
    ScrollView {
        SparkHero(spark: MockData.todaySpark)
            .padding()
    }
    .background(Palette.bg)
    .environment(AppModel())
    .preferredColorScheme(.light)
}
#endif

/// "Para <proyecto>" sobre el gancho pendiente: tocarlo deja elegir otro proyecto o "Libre por hoy" (paso 99).
private struct AimLine: View {
    let project: ProjectRef
    let onChanged: (TodayState) -> Void

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @State private var others: [Project] = []
    @State private var isWorking = false

    var body: some View {
        Menu {
            ForEach(others) { other in
                Button(other.name) { change(.project(other.id), aimed: true) }
            }
            Button("Libre por hoy") { change(.freeToday, aimed: false) }
        } label: {
            HStack(spacing: Space.s1) {
                Text("Para \(project.name)")
                    .lineLimit(1)
                BrandIcon(.down, scale: 0.7)
                    .accessibilityHidden(true)
            }
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(1.1)
            .foregroundStyle(Palette.inkMuted)
            .opacity(isWorking ? 0.4 : 1)
            // La línea es chica, el blanco no (auditoría E22).
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .disabled(isWorking)
        .accessibilityHint(Text("Cambiar para qué proyecto es el gancho"))
        .task {
            others = ((try? await api.projects()) ?? []).filter { $0.hasProblem && $0.id != project.id }
        }
    }

    private func change(_ change: AimChange, aimed: Bool) {
        isWorking = true
        Task {
            defer { isWorking = false }
            if let state = try? await api.changeAim(change) {
                Analytics.track(.projectAimChanged(aimed: aimed, context: aimed ? "today" : "free_today"))
                appModel.dataChanged()
                onChanged(state)
                // Auditoría L1: con los 3 cambios del día usados, la mira cambia pero el gancho de hoy queda.
                if state.aimLimitReached {
                    appModel.showToast(String(localized: "La mira cambia. El gancho nuevo llega mañana."), art: .projectTool,
                                       after: .milliseconds(150), for: .milliseconds(2600))
                }
            }
        }
    }
}

