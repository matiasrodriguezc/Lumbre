import LumbreCore
import LumbreDesign
import SwiftUI

/// El reveal con la coreografía de design/reveal: el modal (material, velo y panel) se funde mientras entran
/// las neuronas, se estiran las terminales, cruza un impulso y salta la chispa; después suben el título, el cuerpo
/// y las acciones. El panel nace con su tamaño final. Se cierra con un fundido, recién con la chispa a la vista.
struct SynapseRevealModal: View {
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
                        panel(at: t, motion: motion, minHeight: max(proxy.size.height - 250, 0))
                            .frame(maxWidth: 440)
                            .onGeometryChange(for: CGFloat.self, of: \.size.width) { panelWidth = $0 }
                            .offset(x: dragX, y: dragY)
                            .rotationEffect(.degrees(reduceMotion ? 0 : swipeRotation)),
                        screenSize: proxy.size
                    )
                    .opacity(cardOpacity)
                    revealButtons(screenWidth: proxy.size.width)
                        .opacity(actions)
                        .allowsHitTesting(actions > 0)
                        .accessibilityHidden(!isRevealed)
                }
                .padding(.horizontal, Space.s4)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                // El modal es la tarjeta y sus botones de abajo: con el rasgo solo en la tarjeta, VoiceOver no llegaba a
                // "No me sirve", "Compartir" ni "Guardar gancho" (auditoría E21).
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape) { if isRevealed { close(then: onClose) } }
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
        let cross = motion ? T.track(t, from: T.duration, length: 0.1, .fade) : 1
        return VStack(alignment: .leading, spacing: Space.s4) {
            HStack(alignment: .top) {
                Text(spark.revealTitle)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.inkMuted)
                Spacer()
                Button { close(then: onClose) } label: {
                    BrandIcon(.cross, scale: 0.7)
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
                if FeatureFlag.craftStory.isEnabled {
                    // "Cómo se talló": un pliegue callado debajo del cuerpo, que no compite con el gancho.
                    CraftStoryFold(spark: spark)
                        .padding(.top, -Space.s2)
                        .opacity(bodyText)
                        .allowsHitTesting(isRevealed)
                }
            }
            .accessibilityHidden(!isRevealed)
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
        // Reportar (lo exige Play para el contenido de IA) sin ensuciar la tarjeta: con un toque largo.
        .contextMenu {
            if isRevealed {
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
            RevealRoundButton(brand: .cross, size: 64, isFilled: false) { buttonSwipe(.dismiss, screenWidth: screenWidth) }
                .accessibilityLabel(Text("No me sirve"))
                .disabled(!allows(.dismiss))
            RevealRoundButton(brand: .pass, size: 52, isFilled: false) { share() }
                .accessibilityLabel(Text("Compartir"))
            // El único botón negro lleva el gancho en claro: el rosa de la pantalla queda solo en el nudo del gancho.
            RevealRoundButton(brand: .hook, size: 64, isFilled: true) {
                buttonSwipe(.save, screenWidth: screenWidth)
            }
            .accessibilityLabel(Text("Guardar gancho"))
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
                allowsUp: true,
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
                Button("Guardar gancho") { accessibilitySwipe(.save) }
            }
            if allows(.dismiss) {
                Button("No me sirve") { accessibilitySwipe(.dismiss) }
            }
        }
        if isRevealed {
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

    /// Detrás del panel, el lado que la tarjeta deja al descubierto: "Guardar gancho" a la izquierda, "No me sirve" a la derecha.
    private var swipeHints: some View {
        HStack {
            if dragX > 0, allows(.save) {
                swipeHint(Label { Text("Guardar gancho") } icon: { BrandIcon(.hook) })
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
                swipeHint(Label { Text("Compartir") } icon: { BrandIcon(.pass) })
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

extension Spark {
    /// Encabezado del reveal: con un proyecto en la mira (paso 99), para quién es el gancho.
    var revealTitle: String {
        if FeatureFlag.projectAim.isEnabled, let aimed = aimedProject {
            return String(localized: "Tu gancho para \(aimed.name)")
        }
        return mode == .daily ? String(localized: "Tu gancho de hoy") : String(localized: "Tu gancho extra")
    }
}
