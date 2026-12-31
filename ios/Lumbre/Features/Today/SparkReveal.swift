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
    @Environment(\.neuralIdentity) private var neuralIdentity
    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.todayVisits) private var todayVisits
    private var forkArrival: Bool { crowWorld && FeatureFlag.quietScreens.isEnabled && FeatureFlag.forkArrival.isEnabled }
    @AppStorage("hasSeenSpark") private var hasSeenSpark = false
    @State private var phase: Phase
    @State private var collisions = 0
    /// Identidad neuronal: el reveal pasa en un modal sobre el fondo desenfocado.
    @State private var isShowingReveal = false
    /// El toque en "Hacé gancho" con el flag `reveal_synapse`: el reloj de la coreografía del modal.
    @State private var revealStart: Date?

    enum Phase: Int, Comparable {
        case idle, approaching, collided, revealed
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
                Group {
                    if neuralIdentity { neuralStage } else { stage }
                }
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
                }) { dismissRevealWithoutSliding() }
                    .presentationBackground(.clear)
            } else {
                SparkRevealModal(spark: spark, phase: phase, onChange: onChange, onPlan: {
                    isShowingReveal = false
                    // Deja que se cierre el modal antes de empujar el planificador.
                    Task {
                        try? await Task.sleep(for: .milliseconds(350))
                        onPlan(spark.id)
                    }
                }) { isShowingReveal = false }
                    .presentationBackground(.ultraThinMaterial)
            }
        }
    }

    // MARK: Estado previo y choque

    /// Identidad neuronal: sin tarjeta. Las dos neuronas con sus nombres, la sinapsis que se conecta al encender
    /// y el botón negro con el punto rosa (el rosa siempre sobre negro).
    private var neuralStage: some View {
        VStack(spacing: Space.s4) {
            // Sin adelantar el par (paso 95n): qué dos hallazgos se unen se ve recién en el reveal.
            if !(crowWorld && FeatureFlag.hiddenPair.isEnabled) {
                SparkPairHeader(a: SparkSide(spark.conceptA), b: SparkSide(spark.conceptB))
            }
            if forkArrival {
                // El cuervo llega a la horquilla cada vez que se entra a Hoy y queda con el pico en el nudo (paso 95o).
                CrowArrivesAtFork()
                    .frame(maxWidth: 360)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Space.s6)
                    .id(todayVisits)
            } else {
                // Mientras espera, los conos de crecimiento se tantean de lejos.
                Synapse(phase >= .collided ? .lit : phase >= .approaching ? .reaching : .apart, full: true, live: phase == .idle)
                    .frame(maxWidth: 320)
                    .frame(maxWidth: .infinity)
                    .scaleEffect(phase >= .collided ? 1.08 : 1)
                    .padding(.vertical, Space.s2)
            }
            VStack(spacing: Space.s1) {
                if FeatureFlag.projectAim.isEnabled, spark.mode == .daily, let aimed = spark.aimedProject {
                    AimLine(project: aimed, onChanged: onAimChanged)
                        .padding(.bottom, Space.s1)
                }
                Text(forkArrival ? (spark.mode == .daily ? "Tenés un gancho disponible" : "Tenés un gancho extra disponible")
                     : spark.mode == .daily ? "Tu gancho de hoy está listo" : "Tu gancho extra está listo")
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
                // Pantallas más simples (paso 95h): el par de hallazgos ya lo dice.
                if !(crowWorld && FeatureFlag.quietScreens.isEnabled) {
                    Text("Dos hallazgos tuyos de mundos distintos están por conectarse.")
                        .font(.callout)
                        .foregroundStyle(Palette.inkMuted)
                        .multilineTextAlignment(.center)
                }
            }
            .opacity(phase >= .collided ? 0 : 1)
            Button(action: ignite) {
                Label {
                    Text("Hacé gancho")
                } icon: {
                    // Con el cuervo, el ganchito del color del texto: el rosa de Hoy es el ojo del contador.
                    if crowWorld {
                        HookGlyph().frame(width: 34).rotationEffect(.degrees(-30))
                    } else {
                        Circle().fill(Palette.spark).frame(width: 10, height: 10)
                    }
                }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            .disabled(phase > .idle)
            .opacity(phase > .idle ? 0 : 1)
            .accessibilityHint("Revela el gancho")
            // Con el cuervo en la horquilla, el botón respira un poco más debajo del texto (paso 95o).
            .padding(.top, forkArrival ? Space.s4 : 0)
        }
        .padding(.vertical, Space.s2)
    }

    private var stage: some View {
        VStack(spacing: Space.s6) {
            VStack(spacing: Space.s1) {
                Text(spark.mode == .daily ? "Tu gancho de hoy está listo" : "Tu gancho extra está listo")
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
                Text("Dos hallazgos tuyos de mundos distintos están por conectarse.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
                    .multilineTextAlignment(.center)
            }
            .opacity(phase >= .collided ? 0 : 1)

            collision

            Button(action: ignite) {
                Label {
                    Text("Hacé gancho")
                } icon: {
                    SparkStar().frame(width: 16, height: 16)
                }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            .lumbreShadow(.glowSpark)
            .disabled(phase > .idle)
            .opacity(phase > .idle ? 0 : 1)
            .accessibilityHint("Revela el gancho")
        }
        .padding(Space.s5)
        .frame(maxWidth: .infinity)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
    }

    /// Las dos tarjetas separadas; al encender se acercan, chocan y aparece la estrella.
    private var collision: some View {
        let gap: CGFloat = 36
        let travel = gap / 2 + 6
        return ZStack {
            HStack(spacing: gap) {
                tile(spark.conceptA)
                    .rotationEffect(.degrees(phase >= .approaching ? 3 : -2))
                    .offset(x: phase >= .approaching ? travel : 0)
                tile(spark.conceptB)
                    .rotationEffect(.degrees(phase >= .approaching ? -3 : 2))
                    .offset(x: phase >= .approaching ? -travel : 0)
            }
            .scaleEffect(phase >= .collided ? 0.9 : 1)
            .opacity(phase >= .collided ? 0 : 1)

            Text("×")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Palette.inkMuted)
                .opacity(phase >= .approaching ? 0 : 1)
                .accessibilityHidden(true)

            SparkStar()
                .fill(Palette.spark)
                .frame(width: 56, height: 56)
                .lumbreShadow(.glowSpark)
                .scaleEffect(phase >= .collided ? 1 : 0.1)
                .opacity(phase >= .collided ? 1 : 0)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private func tile(_ concept: Concept) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Label(concept.categoryName, systemImage: concept.categorySymbol)
                .font(.footnote.weight(.medium))
                .foregroundStyle(Palette.inkMuted)
            Text(concept.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
        .padding(Space.s3)
        .background(Palette.surfaceAlt, in: RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.sm, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
    }

    // MARK: Coreografía

    /// ~900 ms: acercamiento (340), choque con estrella y háptico (220), despliegue (340).
    /// Con Reducir movimiento: un fundido de 200 ms, sin escala ni rebote.
    private func ignite() {
        guard phase == .idle else { return }
        if neuralIdentity && FeatureFlag.revealSynapse.isEnabled {
            igniteSynapse()
            return
        }
        let motionReduced = reduceMotion
        let inModal = neuralIdentity
        if inModal {
            // Sin el deslizamiento de la hoja: el fondo se desenfoca y el panel aparece en el lugar.
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { isShowingReveal = true }
        }
        Task { @MainActor in
            if inModal {
                try? await Task.sleep(for: .milliseconds(motionReduced ? 50 : 300))
            }
            if motionReduced {
                collisions += 1
                withAnimation(.easeInOut(duration: 0.2)) { phase = .revealed }
                try? await Task.sleep(for: .milliseconds(200))
            } else {
                withAnimation(.easeIn(duration: 0.34)) { phase = .approaching }
                try? await Task.sleep(for: .milliseconds(340))
                collisions += 1
                withAnimation(.spring(duration: 0.3, bounce: 0.4)) { phase = .collided }
                try? await Task.sleep(for: .milliseconds(220))
                withAnimation(.easeOut(duration: 0.34)) { phase = .revealed }
                try? await Task.sleep(for: .milliseconds(340))
            }
            AccessibilityNotification.Announcement(spark.accessibilitySummary).post()
            await finishReveal(motionReduced: motionReduced)
        }
    }

    /// La coreografía de design/reveal (900 ms desde el toque). El modal aparece en el mismo toque, sin espera,
    /// y anima solo con `SynapseRevealTimeline`; acá queda lo que no es animación: el háptico a los 650
    /// y, a los 900, el cierre habilitado, el anuncio, `spark_revealed` y `revealSpark`.
    /// Con Reducir movimiento: fundido de 200 ms y todo eso al final del fundido.
    private func igniteSynapse() {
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
        try? await api.revealSpark(id: spark.id)
    }

    /// El modal ya hizo su fundido de cierre: se va sin la animación de la hoja.
    private func dismissRevealWithoutSliding() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { isShowingReveal = false }
    }
}

#Preview("Por revelar") {
    ScrollView {
        SparkHero(spark: MockData.todaySpark)
            .padding()
    }
    .background(Palette.bg)
    .environment(AppModel())
    .preferredColorScheme(.light)
}

/// El reveal como lo único visible: un panel centrado sobre el fondo desenfocado. Las dos neuronas se conectan,
/// salta la chispa y aparecen la idea y sus acciones. Se cierra con la cruz o tocando afuera, ya revelada.
private struct SparkRevealModal: View {
    let spark: Spark
    let phase: SparkHero.Phase
    var onChange: (Spark) -> Void
    var onPlan: () -> Void
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                panel
                    .frame(maxWidth: 440)
                    .padding(.horizontal, Space.s4)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background {
            // Tocar afuera cierra, pero solo cuando la chispa ya está a la vista.
            Palette.neuron.opacity(0.22)
                .ignoresSafeArea()
                .onTapGesture { if phase == .revealed { onClose() } }
                .accessibilityHidden(true)
        }
        .opacity(isVisible ? 1 : 0)
        .onAppear {
            withAnimation(.easeOut(duration: reduceMotion ? 0.2 : 0.25)) { isVisible = true }
        }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            HStack(alignment: .top) {
                Text(spark.revealTitle)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.inkMuted)
                Spacer()
                Button(action: onClose) {
                    BrandIcon(.cross, system: "xmark", scale: 0.7)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 32, height: 32)
                        .background(Palette.surfaceAlt, in: Circle())
                }
                .accessibilityLabel(Text("Cerrar"))
                .opacity(phase == .revealed ? 1 : 0)
                .disabled(phase != .revealed)
            }
            SparkPairHeader(a: SparkSide(spark.conceptA), b: SparkSide(spark.conceptB))
            Synapse(phase >= .collided ? .lit : phase >= .approaching ? .reaching : .apart, full: true)
                .frame(maxWidth: 320)
                .frame(maxWidth: .infinity)
                .scaleEffect(phase == .collided ? 1.1 : 1)
                .padding(.vertical, Space.s2)
            if phase == .revealed {
                VStack(alignment: .leading, spacing: Space.s3) {
                    Text(spark.title)
                        .lumbreDisplay(.sparkHero)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(spark.body)
                        .font(.body)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
                SparkActions(spark: spark, onChange: onChange, onPlan: onPlan)
                    .transition(.opacity)
            }
        }
        .padding(Space.s5)
        .background {
            RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                .fill(Palette.surface)
                .lumbreShadow(.glowSpark)
        }
        .overlay(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}

// MARK: Coreografía de la sinapsis (flag `reveal_synapse`)

/// La línea de tiempo del reveal (design/reveal/README.md, §2 y §3), en segundos desde el toque.
/// Todo sale de un solo reloj, con las curvas exactas de la especificación.
enum SynapseRevealTimeline {
    /// El cuervo talla el gancho (paso 95i, flag `crow_craft`): lo que tarda de más antes de prender el nudo.
    static var lead: Double {
        FeatureFlag.crowWorld.isEnabled && FeatureFlag.crowCraft.isEnabled ? CrowCarving.ignition - baseIgnition : 0
    }
    static let baseIgnition = 0.65
    /// Fin de la coreografía: cruz, toque afuera, escape, anuncio y `spark_revealed`.
    static var duration: Double { 0.9 + lead }
    /// La estrella, el `glow-spark`, el háptico y el título.
    static var ignition: Double { baseIgnition + lead }
    /// Con Reducir movimiento: el fundido del modal entero.
    static let reducedDuration = 0.2
    /// Después de esto la estrella ya quedó quieta y el reloj se puede parar.
    static var settled: Double { lead > 0 ? CrowCarving.settled : 1.0 }

    enum Curve {
        case fade, enter, reach, impulse, calm

        var unit: UnitCurve {
            switch self {
            case .fade: .bezier(startControlPoint: UnitPoint(x: 0, y: 0), endControlPoint: UnitPoint(x: 0.2, y: 1))
            case .enter: .bezier(startControlPoint: UnitPoint(x: 0.2, y: 0.8), endControlPoint: UnitPoint(x: 0.2, y: 1))
            case .reach: .bezier(startControlPoint: UnitPoint(x: 0.3, y: 0.7), endControlPoint: UnitPoint(x: 0.2, y: 1))
            case .impulse: .bezier(startControlPoint: UnitPoint(x: 0.4, y: 0), endControlPoint: UnitPoint(x: 1, y: 1))
            case .calm: .bezier(startControlPoint: UnitPoint(x: 0.4, y: 0), endControlPoint: UnitPoint(x: 0.2, y: 1))
            }
        }
    }

    /// El resorte de la estrella: llega a 1 a los ~210 ms, pasa un 7 % y vuelve.
    static let ignite = Spring(duration: 0.3, bounce: 0.35)

    /// Progreso de una pista que arranca en `start` y dura `length`, con su curva.
    static func track(_ t: Double, from start: Double, length: Double, _ curve: Curve) -> Double {
        curve.unit.value(at: linear(t, from: start, length: length))
    }

    static func linear(_ t: Double, from start: Double, length: Double) -> Double {
        min(max((t - start) / length, 0), 1)
    }

    static func synapse(at t: Double) -> SynapseProgress {
        guard t < settled else { return .end }
        let impulse = linear(t, from: 0.45, length: 0.2)
        // Aparece en los primeros 40 ms y se apaga en los últimos 40.
        let impulseOpacity = t <= 0.45 || t >= 0.65 ? 0 : min(impulse / 0.2, (1 - impulse) / 0.2, 1)
        let sinceIgnition = max(t - baseIgnition, 0)
        return SynapseProgress(
            enter: track(t, from: 0, length: 0.25, .enter),
            // Con los conos de crecimiento, `reach` es el avance: se tocan justo antes de la estrella.
            reach: track(t, from: 0.15, length: 0.45, .reach),
            impulse: track(t, from: 0.45, length: 0.2, .impulse),
            impulseOpacity: impulseOpacity,
            star: 0.1 + ignite.value(target: 0.9, time: sinceIgnition),
            starOpacity: linear(t, from: baseIgnition, length: 0.07),
            grip: track(t, from: baseIgnition - 0.05, length: 0.3, .calm)
        )
    }
}

/// El reveal con la coreografía de design/reveal: el modal (material, velo y panel) se funde mientras entran
/// las neuronas, se estiran las terminales, cruza un impulso y salta la chispa; después suben el título, el cuerpo
/// y las acciones. El panel nace con su tamaño final. Se cierra con un fundido, recién con la chispa a la vista.
private struct SynapseRevealModal: View {
    let spark: Spark
    let start: Date
    /// A los 900 ms (200 con Reducir movimiento): cruz, toque afuera, escape y VoiceOver.
    let isRevealed: Bool
    var onChange: (Spark) -> Void
    var onPlan: () -> Void
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isSettled = false
    @State private var isClosing = false
    @AccessibilityFocusState private var isTitleFocused: Bool

    // Swipe (flag `reveal_swipe`, design/reveal §12): a la derecha guarda, a la izquierda "No me sirve".
    private let isSwipeOn = FeatureFlag.revealSwipe.isEnabled
    /// Flag `reveal_buttons`: la tarjeta queda limpia y abajo van los botones redondos (descartar, compartir, guardar).
    private let usesButtons = FeatureFlag.revealButtons.isEnabled
    @State private var dragX: CGFloat = 0
    /// Hacia arriba es compartir (solo hacia arriba; hacia abajo se resiste).
    @State private var dragY: CGFloat = 0
    /// Se decide una vez por gesto, a los 10 pt: horizontal es swipe; vertical, scroll.
    @State private var dragAxis: Axis?
    @State private var isArmed = false
    @State private var cardOpacity = 1.0
    @State private var panelWidth: CGFloat = 0
    /// Hasta dónde salió la tarjeta (0 si no se movió: Reducir movimiento o VoiceOver), para volver desde ahí.
    @State private var exitX: CGFloat = 0
    /// Mientras corre lo que abrió el swipe (hoja, diálogo o guardado), no se puede volver a deslizar.
    @State private var isSwipeBusy = false
    @State private var swipeRequest: SparkActionRequest?

    /// Solo Debug: `-revealAt 450` congela el modal en ese instante (ms desde el toque), para revisar cada cuadro.
    private static var frozenAt: Double? {
        #if DEBUG
        UserDefaults.standard.object(forKey: "revealAt").map { _ in UserDefaults.standard.double(forKey: "revealAt") / 1000 }
        #else
        nil
        #endif
    }

    var body: some View {
        TimelineView(.animation(paused: isSettled)) { context in
            let t = isSettled ? SynapseRevealTimeline.settled : context.date.timeIntervalSince(start)
            content(at: Self.frozenAt ?? t)
        }
        .opacity(isClosing ? 0 : 1)
        .task {
            let remaining = SynapseRevealTimeline.settled - Date.now.timeIntervalSince(start)
            if remaining > 0 { try? await Task.sleep(for: .seconds(remaining)) }
            isSettled = true
        }
        .onChange(of: isRevealed) { _, revealed in
            if revealed { isTitleFocused = true }
        }
    }

    private func content(at t: Double) -> some View {
        typealias T = SynapseRevealTimeline
        let motion = !reduceMotion
        let modal = motion ? T.track(t, from: 0, length: 0.2, .fade) : T.track(t, from: 0, length: T.reducedDuration, .calm)
        let actions = motion ? T.track(t, from: 0.75 + T.lead, length: 0.15, .fade) : 1
        return GeometryReader { proxy in
            ScrollView {
                VStack(spacing: Space.s6) {
                    withSwipeGesture(
                        // La tarjeta ocupa casi todo el alto: deja lugar solo para los botones de abajo.
                        panel(at: t, motion: motion, minHeight: usesButtons ? max(proxy.size.height - 250, 0) : 0)
                            .frame(maxWidth: 440)
                            .onGeometryChange(for: CGFloat.self, of: \.size.width) { panelWidth = $0 }
                            .offset(x: dragX, y: dragY)
                            .rotationEffect(.degrees(reduceMotion ? 0 : swipeRotation)),
                        screenSize: proxy.size
                    )
                    .opacity(cardOpacity)
                    if usesButtons {
                        revealButtons(screenWidth: proxy.size.width)
                            .opacity(actions)
                            .allowsHitTesting(actions > 0)
                            .accessibilityHidden(!isRevealed)
                    }
                }
                .padding(.horizontal, Space.s4)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            // Ya decidido como swipe, el panel no scrollea hasta soltar (con texto grande scrollea).
            .scrollDisabled(dragAxis != nil)
        }
        .sensoryFeedback(trigger: isArmed) { _, armed in
            guard dragAxis != nil else { return nil }
            return armed ? .impact(weight: .medium) : .impact(weight: .light)
        }
        .background { swipeHints }
        .background {
            // Tocar afuera cierra, pero solo cuando la chispa ya está a la vista.
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Palette.neuron.opacity(0.22)
            }
            .ignoresSafeArea()
            .onTapGesture { if isRevealed { close(then: onClose) } }
            .accessibilityHidden(true)
        }
        .opacity(modal)
    }

    private func panel(at t: Double, motion: Bool, minHeight: CGFloat = 0) -> some View {
        typealias T = SynapseRevealTimeline
        let enter = motion ? T.track(t, from: 0, length: 0.25, .enter) : 1
        let glow = motion ? T.track(t, from: T.ignition, length: 0.25, .fade) : 1
        let title = motion ? T.track(t, from: T.ignition, length: 0.25, .enter) : 1
        let bodyText = motion ? T.track(t, from: 0.7 + T.lead, length: 0.2, .enter) : 1
        let actions = motion ? T.track(t, from: 0.75 + T.lead, length: 0.15, .fade) : 1
        let cross = motion ? T.track(t, from: T.duration, length: 0.1, .fade) : 1
        return VStack(alignment: .leading, spacing: Space.s4) {
            HStack(alignment: .top) {
                Text(spark.revealTitle)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.inkMuted)
                Spacer()
                Button { close(then: onClose) } label: {
                    BrandIcon(.cross, system: "xmark", scale: 0.7)
                        .font(.footnote.weight(.bold))
                        // El círculo es fijo: con texto de accesibilidad la cruz no puede crecer más que él.
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(Palette.ink)
                        .frame(width: 32, height: 32)
                        .background(Palette.surfaceAlt, in: Circle())
                        // Área tocable de 44 × 44 pt; el círculo de 32 queda alineado con el borde del panel.
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .padding(.top, -6)
                .padding(.trailing, -6)
                .accessibilityLabel(Text("Cerrar"))
                .opacity(cross)
                .disabled(!isRevealed)
                .accessibilityHidden(!isRevealed)
            }
            .frame(minHeight: 32, alignment: .top)
            SparkPairHeader(a: SparkSide(spark.conceptA), b: SparkSide(spark.conceptB), enter: enter)
                // Pegado al encabezado: los dos hallazgos arriba y el aire queda para el gancho.
                .padding(.top, -Space.s3)
                .accessibilityHidden(!isRevealed)
            // Con la tarjeta más alta, el gancho queda en el medio del aire que sobra.
            Spacer(minLength: 0)
            Group {
                if T.lead > 0 {
                    CrowCarving(t: motion ? t : nil)
                } else {
                    SynapseReveal(motion ? T.synapse(at: t) : .end)
                }
            }
                .frame(maxWidth: 320)
                .frame(maxWidth: .infinity)
                // Con el cuervo, un poco más abajo, hacia el medio de la tarjeta (paso 95q).
                .padding(.top, T.lead > 0 ? Space.s8 : Space.s2)
                .padding(.bottom, T.lead > 0 ? Space.s4 : Space.s2)
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(spark.title)
                    .lumbreDisplay(.sparkHero)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
                    .accessibilityActions { swipeAccessibilityActions }
                    .offset(y: 12 * (1 - title))
                    .opacity(title)
                Text(spark.body)
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityActions { swipeAccessibilityActions }
                    .offset(y: 8 * (1 - bodyText))
                    .opacity(bodyText)
            }
            .accessibilityHidden(!isRevealed)
            if !usesButtons {
                SparkActions(spark: spark, onChange: onChange, onPlan: { close(then: onPlan) }, request: swipeRequest,
                             onRequestFinished: swipeFinished)
                    .opacity(actions)
                    // Se pueden tocar desde que se ven (750 ms); VoiceOver las encuentra a los 900.
                    .allowsHitTesting(actions > 0)
                    .accessibilityHidden(!isRevealed)
            }
        }
        .padding(Space.s5)
        .frame(minHeight: minHeight, alignment: .top)
        // Alto propio (contenido o el mínimo): si no, los espacios de adentro se comen todo el alto de la pantalla.
        .fixedSize(horizontal: false, vertical: true)
        .background {
            ZStack {
                // El `glow-spark` en su propia capa: se enciende con la estrella, de 650 a 900.
                RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                    .fill(Palette.surface)
                    .lumbreShadow(.glowSpark)
                    .opacity(glow)
                RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                    .fill(Palette.surface)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { if isRevealed { close(then: onClose) } }
        // Reportar (lo exige Play para el contenido de IA) sin ensuciar la tarjeta: con un toque largo.
        .contextMenu {
            if usesButtons && isRevealed {
                Button("Reportar", systemImage: "flag") { swipeRequest = SparkActionRequest(action: .report) }
            }
        }
    }

    // MARK: Botones de abajo

    /// Como en las apps de swipe: descartar a la izquierda, compartir en el medio y guardar a la derecha.
    /// Descartar y guardar hacen lo mismo que el gesto (la tarjeta sale por ese lado).
    private func revealButtons(screenWidth: CGFloat) -> some View {
        VStack(spacing: Space.s4) {
            roundButtons(screenWidth: screenWidth)
            // Sin botones propios: las hojas, los diálogos y los avisos (si guardar falla, el aviso sale acá).
            SparkActions(spark: spark, onChange: onChange, request: swipeRequest, onRequestFinished: swipeFinished,
                         showsButtons: false)
                .frame(maxWidth: 440)
        }
    }

    private func roundButtons(screenWidth: CGFloat) -> some View {
        HStack(spacing: Space.s6) {
            RevealRoundButton(symbol: "xmark", brand: .cross, size: 64, isFilled: false) { buttonSwipe(.dismiss, screenWidth: screenWidth) }
                .accessibilityLabel(Text("No me sirve"))
                .disabled(!allows(.dismiss))
            if FeatureFlag.shareCard.isEnabled {
                RevealRoundButton(symbol: "square.and.arrow.up", brand: .pass, size: 52, isFilled: false) { share() }
                    .accessibilityLabel(Text("Compartir"))
            }
            // El tick va en rosa: es el único botón negro, y el rosa siempre va apoyado en negro. Con los botones de la
            // marca (paso 95l) va el gancho en blanco: el rosa de la pantalla queda solo en el nudo del gancho.
            RevealRoundButton(symbol: "checkmark", brand: .hook, size: 64, isFilled: true) {
                buttonSwipe(.save, screenWidth: screenWidth)
            }
            .accessibilityLabel(Text("Guardar idea"))
            .disabled(!allows(.save))
        }
        .disabled(!isRevealed || isClosing || isSwipeBusy)
        .frame(maxWidth: .infinity)
    }

    private func buttonSwipe(_ action: SparkActionRequest.Action, screenWidth: CGFloat) {
        guard isRevealed, !isClosing, !isSwipeBusy, allows(action) else { return }
        commitSwipe(action, screenWidth: screenWidth, input: "button")
    }

    private func share() {
        guard isRevealed, !isClosing, !isSwipeBusy else { return }
        isSwipeBusy = true
        exitX = 0
        swipeRequest = SparkActionRequest(action: .share)
    }

    // MARK: Swipe

    private var canSwipe: Bool { isSwipeOn && isRevealed && !isClosing && !isSwipeBusy }

    private func allows(_ action: SparkActionRequest.Action) -> Bool {
        switch action {
        case .save: spark.status != .saved
        case .dismiss: spark.status != .discarded
        case .share, .report: true
        }
    }

    /// 30 % del ancho del panel, con un mínimo de 96 pt.
    private var swipeThreshold: CGFloat { max(96, panelWidth * 0.3) }

    private var swipeRotation: Double {
        guard panelWidth > 0 else { return 0 }
        return min(max(Double(dragX / panelWidth) * 4, -4), 4)
    }

    /// Un `DragGesture` dentro del `ScrollView` le gana al scroll (iOS 18 o más), aunque sea simultáneo. El swipe es
    /// un pan de UIKit en el propio scroll: solo empieza en horizontal y sobre el panel, y el scroll espera a que falle.
    private func withSwipeGesture(_ content: some View, screenSize: CGSize) -> some View {
        content.background {
            ScrollSwipeRecognizer(
                isEnabled: canSwipe,
                allowsUp: FeatureFlag.shareCard.isEnabled,
                onChanged: swipeChanged,
                onEnded: { swipeEnded(velocity: $0, isCancelled: $1, screenSize: screenSize) }
            )
            .accessibilityHidden(true)
        }
    }

    /// Hacia arriba, el umbral es fijo: la tarjeta es alta y el pulgar recorre menos en vertical.
    private let upThreshold: CGFloat = 110

    private func swipeChanged(_ axis: Axis, _ translation: CGSize) {
        if dragAxis == nil { dragAxis = axis }
        switch dragAxis {
        case .horizontal:
            let dx = translation.width
            let action: SparkActionRequest.Action = dx >= 0 ? .save : .dismiss
            // Hacia un lado que no aplica, se resiste: un cuarto del recorrido, hasta 32 pt.
            dragX = allows(action) ? dx : (dx >= 0 ? 1 : -1) * min(abs(dx) * 0.25, 32)
            isArmed = allows(action) && abs(dragX) >= swipeThreshold
        case .vertical:
            let dy = translation.height
            // Hacia abajo no hay acción: se resiste igual que un costado que no aplica.
            dragY = dy <= 0 ? dy : min(dy * 0.25, 32)
            isArmed = -dragY >= upThreshold
        case nil:
            break
        }
    }

    private func swipeEnded(velocity: CGPoint, isCancelled: Bool, screenSize: CGSize) {
        guard let axis = dragAxis else { return }
        // Sin háptico de "desarmado" al soltar: el disparador lo ignora sin eje.
        dragAxis = nil
        isArmed = false
        let settle: Animation = reduceMotion ? .timingCurve(0.4, 0, 0.2, 1, duration: 0.2) : .spring(duration: 0.3, bounce: 0.2)
        if axis == .vertical {
            let isFling = dragY < -48 && velocity.y < -700
            if !isCancelled && (-dragY >= upThreshold || isFling) {
                commitSwipeUp(screenHeight: screenSize.height)
            } else {
                withAnimation(settle) { dragY = 0 }
            }
            return
        }
        let action: SparkActionRequest.Action = dragX >= 0 ? .save : .dismiss
        let isFling = abs(dragX) > 48 && abs(velocity.x) > 700 && (velocity.x >= 0) == (dragX >= 0)
        if !isCancelled && allows(action) && (abs(dragX) >= swipeThreshold || isFling) {
            commitSwipe(action, screenWidth: screenSize.width)
        } else {
            withAnimation(settle) { dragX = 0 }
        }
    }

    /// Hacia arriba pasado el umbral: la tarjeta sale por arriba, se abre la tarjeta para compartir y, al cerrarla, vuelve.
    private func commitSwipeUp(screenHeight: CGFloat) {
        isSwipeBusy = true
        Analytics.track(.sparkSwiped(mode: spark.mode, direction: SparkActionRequest.Action.share.rawValue, input: "gesture"))
        if reduceMotion {
            exitX = 0
            withAnimation(.timingCurve(0.4, 0, 0.2, 1, duration: 0.2)) {
                cardOpacity = 0
            } completion: {
                dragY = 0
                swipeRequest = SparkActionRequest(action: .share)
            }
        } else {
            // Cualquier valor distinto de 0: la tarjeta se movió y vuelve deslizando.
            exitX = 1
            withAnimation(.timingCurve(0, 0, 0.2, 1, duration: 0.22)) {
                dragY = -screenHeight
                cardOpacity = 0
            } completion: {
                swipeRequest = SparkActionRequest(action: .share)
            }
        }
    }

    /// Pasado el umbral: la tarjeta sale por ese lado (con Reducir movimiento se funde en su lugar) y se abre la acción.
    private func commitSwipe(_ action: SparkActionRequest.Action, screenWidth: CGFloat, input: String = "gesture") {
        isSwipeBusy = true
        Analytics.track(.sparkSwiped(mode: spark.mode, direction: action.rawValue, input: input))
        if reduceMotion {
            exitX = 0
            withAnimation(.timingCurve(0.4, 0, 0.2, 1, duration: 0.2)) {
                cardOpacity = 0
            } completion: {
                dragX = 0
                swipeRequest = SparkActionRequest(action: action)
            }
        } else {
            let edge = (action == .save ? 1 : -1) * (screenWidth / 2 + panelWidth / 2 + 40)
            exitX = edge
            withAnimation(.timingCurve(0, 0, 0.2, 1, duration: 0.22)) {
                dragX = edge
                cardOpacity = 0
            } completion: {
                swipeRequest = SparkActionRequest(action: action)
            }
        }
    }

    /// VoiceOver no usa el gesto: las mismas dos acciones, sin mover la tarjeta.
    @ViewBuilder
    private var swipeAccessibilityActions: some View {
        if isSwipeOn && isRevealed {
            if allows(.save) {
                Button("Guardar idea") { accessibilitySwipe(.save) }
            }
            if allows(.dismiss) {
                Button("No me sirve") { accessibilitySwipe(.dismiss) }
            }
        }
        if usesButtons && isRevealed {
            Button("Compartir") { share() }
            Button("Reportar") { swipeRequest = SparkActionRequest(action: .report) }
        }
    }

    private func accessibilitySwipe(_ action: SparkActionRequest.Action) {
        guard canSwipe else { return }
        isSwipeBusy = true
        exitX = 0
        Analytics.track(.sparkSwiped(mode: spark.mode, direction: action.rawValue, input: "accessibility_action"))
        swipeRequest = SparkActionRequest(action: action)
    }

    /// Terminó bien: el modal se cierra con su fundido. Se canceló o falló: la tarjeta vuelve.
    private func swipeFinished(_ succeeded: Bool) {
        if succeeded {
            close(then: onClose)
            return
        }
        if reduceMotion || exitX == 0 {
            dragX = 0
            dragY = 0
            withAnimation(.timingCurve(0.4, 0, 0.2, 1, duration: 0.2)) {
                cardOpacity = 1
            } completion: {
                isSwipeBusy = false
            }
        } else {
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.3)) {
                dragX = 0
                dragY = 0
                cardOpacity = 1
            } completion: {
                isSwipeBusy = false
            }
        }
    }

    /// Detrás del panel, el lado que la tarjeta deja al descubierto: "Guardar idea" a la izquierda, "No me sirve" a la derecha.
    private var swipeHints: some View {
        HStack {
            if dragX > 0, allows(.save) {
                swipeHint(Label { Text("Guardar idea") } icon: { BrandIcon(.hook, system: "bookmark") })
            }
            Spacer(minLength: 0)
            if dragX < 0, allows(.dismiss) {
                swipeHint(Text("No me sirve"))
            }
        }
        .padding(.horizontal, Space.s4)
        // Hacia arriba, lo que la tarjeta deja al descubierto abajo.
        .overlay(alignment: .bottom) {
            if dragY < 0 {
                swipeHint(Label { Text("Compartir") } icon: { BrandIcon(.pass, system: "square.and.arrow.up") })
                    .padding(.bottom, Space.s8)
            }
        }
        // Al soltar pasado el umbral, el indicador se va con la tarjeta.
        .opacity(isSwipeBusy ? 0 : 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func swipeHint(_ label: some View) -> some View {
        let armed = isArmed && dragAxis != nil
        return label
            .font(.subheadline.weight(.semibold))
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .lineLimit(1)
            .foregroundStyle(armed ? Palette.onAccent : Palette.ink)
            .padding(.horizontal, Space.s4)
            .padding(.vertical, 10)
            .background(armed ? Palette.accent : Palette.surface, in: Capsule())
            .opacity(dragAxis == .vertical || dragY < 0 ? min(-dragY / upThreshold, 1) : min(abs(dragX) / swipeThreshold, 1))
    }

    /// Fundido de 200 ms, sin deslizar; después se va el modal.
    private func close(then action: @escaping () -> Void) {
        guard !isClosing else { return }
        withAnimation(.timingCurve(0, 0, 0.2, 1, duration: 0.2)) { isClosing = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            action()
        }
    }
}

/// El swipe del reveal: un `UIPanGestureRecognizer` que se instala en el `UIScrollView` que contiene al panel.
/// Empieza solo si el toque cae sobre el panel y el movimiento está a menos de 30° de la horizontal; el pan del scroll
/// espera a que falle, así un arrastre vertical scrollea como siempre (con texto grande el panel scrollea).
private struct ScrollSwipeRecognizer: UIViewRepresentable {
    var isEnabled: Bool
    /// También hacia arriba (compartir), pero solo si el scroll no tiene para dónde ir: si no, le ganaría al scroll.
    var allowsUp: Bool
    /// El eje (se decide al empezar) y cuánto se movió.
    var onChanged: (Axis, CGSize) -> Void
    /// Velocidad al soltar y si el sistema lo canceló.
    var onEnded: (CGPoint, Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> AnchorView {
        let view = AnchorView()
        view.isUserInteractionEnabled = false
        view.coordinator = context.coordinator
        context.coordinator.anchor = view
        return view
    }

    func updateUIView(_ view: AnchorView, context: Context) {
        context.coordinator.onChanged = onChanged
        context.coordinator.onEnded = onEnded
        context.coordinator.allowsUp = allowsUp
        context.coordinator.pan.isEnabled = isEnabled
    }

    static func dismantleUIView(_ view: AnchorView, coordinator: Coordinator) {
        coordinator.pan.view?.removeGestureRecognizer(coordinator.pan)
    }

    /// Ocupa el lugar del panel y, al entrar en la ventana, busca el scroll que lo contiene.
    final class AnchorView: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, let coordinator, coordinator.pan.view == nil else { return }
            var ancestor = superview
            while let view = ancestor, !(view is UIScrollView) { ancestor = view.superview }
            guard let scrollView = ancestor as? UIScrollView else { return }
            scrollView.addGestureRecognizer(coordinator.pan)
            scrollView.panGestureRecognizer.require(toFail: coordinator.pan)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let pan = UIPanGestureRecognizer()
        weak var anchor: UIView?
        var allowsUp = false
        var axis: Axis = .horizontal
        var onChanged: (Axis, CGSize) -> Void = { _, _ in }
        var onEnded: (CGPoint, Bool) -> Void = { _, _ in }

        override init() {
            super.init()
            pan.delegate = self
            pan.addTarget(self, action: #selector(handle(_:)))
        }

        @objc private func handle(_ pan: UIPanGestureRecognizer) {
            switch pan.state {
            case .began, .changed:
                let t = pan.translation(in: pan.view)
                onChanged(axis, CGSize(width: t.x, height: t.y))
            case .ended:
                onEnded(pan.velocity(in: pan.view), false)
            case .cancelled, .failed:
                onEnded(.zero, true)
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard recognizer === pan, let anchor else { return true }
            guard anchor.bounds.contains(pan.location(in: anchor)) else { return false }
            let translation = pan.translation(in: pan.view)
            if abs(translation.y) <= 0.58 * abs(translation.x) {
                axis = .horizontal
                return true
            }
            // Hacia arriba, solo si el contenido entra entero: con texto grande el panel scrollea y el gesto es del scroll.
            guard allowsUp, translation.y < 0, abs(translation.x) <= 0.58 * abs(translation.y),
                  let scrollView = pan.view as? UIScrollView else { return false }
            let visible = scrollView.bounds.height - scrollView.adjustedContentInset.top - scrollView.adjustedContentInset.bottom
            guard scrollView.contentSize.height <= visible + 1 else { return false }
            axis = .vertical
            return true
        }
    }
}

/// Botón redondo de abajo del reveal. Guardar va lleno (negro con el tick rosa, como el botón principal con su punto);
/// los otros, de contorno.
private struct RevealRoundButton: View {
    let symbol: String
    /// La pieza del cuervo que reemplaza al símbolo con los botones de la marca.
    let brand: BrandIcon.Kind
    let size: CGFloat
    let isFilled: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.brandButtons) private var brandButtons

    var body: some View {
        Button(action: action) {
            icon
                .frame(width: size, height: size)
                .background {
                    // Sin borde: el botón claro se separa del fondo por la sombra.
                    Circle().fill(isFilled ? Palette.ink : Palette.surface)
                        .shadow(color: Palette.neuron.opacity(0.14), radius: 10, y: 4)
                }
                .opacity(isEnabled ? 1 : 0.4)
                .contentShape(Circle())
        }
        .buttonStyle(RevealRoundButtonStyle())
    }

    @ViewBuilder
    private var icon: some View {
        if brandButtons {
            BrandIcon(brand, system: symbol, scale: size * 0.36 / 18)
                // En el botón negro, el gancho en rosa: el rosa siempre sobre negro.
                .foregroundStyle(isFilled ? Palette.spark : Palette.ink)
        } else {
            Image(systemName: symbol)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(isFilled ? Palette.spark : Palette.ink)
        }
    }
}

private struct RevealRoundButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.92 : 1)
            .animation(reduceMotion ? nil : .spring(duration: 0.2, bounce: 0.4), value: configuration.isPressed)
    }
}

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
                BrandIcon(.down, system: "chevron.down", scale: 0.7)
                    .accessibilityHidden(true)
            }
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(1.1)
            .foregroundStyle(Palette.inkMuted)
            .opacity(isWorking ? 0.4 : 1)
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
            }
        }
    }
}

extension Spark {
    /// Encabezado del reveal: con un proyecto en la mira (paso 99), para quién es el gancho.
    var revealTitle: String {
        if FeatureFlag.projectAim.isEnabled, let aimed = aimedProject {
            return String(localized: "Tu gancho para \(aimed.name)")
        }
        return mode == .daily ? String(localized: "Tu gancho de hoy") : String(localized: "Tu gancho extra")
    }
}
