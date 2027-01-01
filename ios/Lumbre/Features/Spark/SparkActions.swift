import LumbreCore
import LumbreDesign
import SwiftUI

/// Acciones de una chispa, en el orden de SparkCard: guardar, planificar, no me sirve; y abajo compartir y el menú ⋯.
/// Las usan Hoy y el detalle. Después de cada cambio llama `onChange` con la chispa actualizada.
struct SparkActions: View {
    let spark: Spark
    /// Agrega "Exportar a Markdown" al menú (en el detalle).
    var showsExport = false
    var onChange: (Spark) -> Void = { _ in }
    /// Si está, "Planificar" llama a esto en vez de empujar la pantalla (por ejemplo, desde el modal del reveal,
    /// que no tiene navegación propia).
    var onPlan: (() -> Void)? = nil
    /// Un pedido de afuera (el swipe del reveal): abre la misma hoja, el mismo diálogo o el mismo guardado que los botones.
    var request: SparkActionRequest? = nil
    /// Cuando termina el `request`: `true` si guardó o mandó el motivo; `false` si se canceló o falló.
    var onRequestFinished: (Bool) -> Void = { _ in }
    /// Sin los botones: solo las hojas, los diálogos y los avisos, manejados por `request` (el reveal pone los suyos).
    var showsButtons = true

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isChoosingProject = false
    @State private var isAskingFeedback = false
    @State private var isAskingReport = false
    @State private var isSharing = false
    @State private var isSaving = false
    @State private var notice: Notice?
    @State private var activeRequest: SparkActionRequest.Action?
    /// Eligió un circuito o un motivo en lo que abrió el `request` (la hoja y el diálogo se cierran igual al cancelar).
    @State private var requestChoseOption = false

    private enum Notice: Equatable {
        case saved, savedInProject, feedback, reported, failed(String)
    }

    var body: some View {
        VStack(spacing: Space.s2) {
            if showsButtons {
                // Paso 95l: las acciones son botones de la marca (se entienden mejor que el titular editorial del 95k),
                // con la misma estética que el resto de la app.
                buttons
            }
            if let notice {
                noticeView(notice)
            }
        }
        .animation(reduceMotion ? nil : .snappy, value: notice)
        .animation(reduceMotion ? nil : .snappy, value: spark.status)
        .modifier(FeedbackPrompt(isPresented: $isAskingFeedback) { reason in
            requestChoseOption = true
            sendFeedback(reason)
        })
        // Auditoría E8: la misma hoja chica de la marca que "¿Por qué no te sirve?", no el diálogo del sistema.
        .sheet(isPresented: $isAskingReport) {
            ReportSheet(title: "Reportar este gancho") { reason in
                isAskingReport = false
                report(reason)
            } onCancel: {
                isAskingReport = false
            }
        }
        .onChange(of: request) { _, request in
            if let request { perform(request.action) }
        }
        .onChange(of: isAskingFeedback) { _, isAsking in
            guard !isAsking, activeRequest == .dismiss else { return }
            // El botón del motivo corre después de que se cierra el diálogo: si no eligió ninguno, canceló.
            DispatchQueue.main.async {
                if !requestChoseOption { finishRequest(false) }
            }
        }
        .sheet(isPresented: $isChoosingProject, onDismiss: {
            if activeRequest == .save { finishRequest(requestChoseOption) }
        }) {
            SaveSparkSheet(spark: spark) { projectID, projectName in
                requestChoseOption = true
                var updated = spark
                updated.status = .saved
                updated.projectID = projectID
                updated.projectName = projectName
                confirm(projectID == nil ? .saved : .savedInProject, closingSheet: true)
                onChange(updated)
            }
        }
        // Compartir no cierra nada: al volver de la hoja, la tarjeta sigue ahí.
        .sheet(isPresented: $isSharing, onDismiss: {
            if activeRequest == .share { finishRequest(false) }
        }) {
            ShareCardSheet(spark: spark)
        }
    }

    /// Una sola acción principal según el estado, y lo demás abajo:
    /// - sin guardar: Guardar gancho; abajo Planificar, Compartir y el menú;
    /// - guardada: la línea "Guardado en … · Cambiar" y Planificar (el paso siguiente); abajo Compartir y el menú;
    /// - descartada: Guardar gancho igual; abajo Compartir y el menú.
    /// "No me sirve", Reportar y Exportar van en el menú: son acciones de una vez, no del día a día.
    @ViewBuilder
    private var buttons: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if spark.status == .saved { savedLine }
            if spark.status == .saved {
                planButton(.primary)
                    .labelStyle(ActionLabelStyle())
            } else if spark.status != .saved {
                saveButton
            }
            pairLayout(spacing: Space.s2) {
                if spark.status != .saved {
                    planButton(.secondary)
                        .labelStyle(ActionLabelStyle())
                }
                Button {
                    isSharing = true
                } label: {
                    Label { Text("Compartir") } icon: { BrandIcon(.pass) }
                }
                .buttonStyle(.lumbre(.secondary, fullWidth: true))
                .labelStyle(ActionLabelStyle())
                moreMenu
            }
        }
    }

    /// Dos acciones lado a lado; con tamaños de accesibilidad, una abajo de la otra: al lado, "Planificar",
    /// "Mover" y "Compartir" se cortan por sílabas (como `SparkPairHeader`).
    private func pairLayout(spacing: CGFloat, @ViewBuilder content: () -> some View) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(spacing: spacing))
        return layout { content() }
    }

    /// Dónde quedó guardada y, al lado, el link para cambiar de circuito.
    private var savedLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            Label {
                spark.statusLine
            } icon: {
                BrandIcon(.hook)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.ink)
            Text("·").foregroundStyle(Palette.inkMuted).accessibilityHidden(true)
            Button("Cambiar") { isChoosingProject = true }
                .font(.caption.weight(.semibold))
                // En versalitas como los pies editoriales, sin el subrayado del sistema.
                .textCase(.uppercase)
                .tracking(1.1)
                .foregroundStyle(Palette.ink)
                .underline(false)
                .accessibilityLabel("Mover a otro proyecto")
            Spacer(minLength: 0)
        }
    }

    private var saveButton: some View {
        Button(action: startSaving) {
            Label { Text("Guardar gancho") } icon: { BrandIcon(.hook) }
        }
        .buttonStyle(.lumbre(.primary, fullWidth: true))
        .labelStyle(ActionLabelStyle())
        .disabled(isSaving)
    }

    private func planButton(_ role: LumbreButtonStyle.Variant) -> some View {
        planControl {
            Label { Text("Planificar") } icon: { BrandIcon(.feather) }
        }
        .buttonStyle(.lumbre(role, fullWidth: true))
    }

    /// Abrir el planificador, con la etiqueta que lleve cada estilo de botón.
    @ViewBuilder
    private func planControl(@ViewBuilder label: () -> some View) -> some View {
        // Pro, o free con la prueba del planificador (paso 103): el planificador decide si la prueba alcanza esta chispa.
        let canOpen = appModel.isPro || (!appModel.isGuest && FeatureFlag.freePlannerTrial.isEnabled)
        if canOpen, let onPlan {
            Button(action: onPlan, label: label)
        } else if canOpen {
            NavigationLink(value: SparkRoute.planner(spark.id, entry: "spark_detail"), label: label)
        } else {
            Button(action: {
                Analytics.track(.plannerOpened(entry: "spark_detail"))
                appModel.presentPaywall(trigger: "planner")
            }, label: label)
        }
    }

    private var moreMenu: some View {
        Menu {
            moreItems
        } label: {
            // La ramita con brotes en un botón cuadrado, sin borde, del mismo alto que los otros.
            BrandIcon(.sprig)
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .frame(width: 48, height: 48)
                .background {
                    RoundedRectangle(cornerRadius: LumbreButtonStyle.brandRadius, style: .continuous)
                        .fill(Palette.surfaceAlt)
                }
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Más acciones")
    }

    @ViewBuilder
    private var moreItems: some View {
            if showsExport {
                ShareLink(item: MarkdownDocument.spark(spark), preview: SharePreview(spark.title)) {
                    Label("Exportar a Markdown", systemImage: "doc.text")
                }
            }
            if spark.status != .saved && spark.status != .discarded {
                Button {
                    isAskingFeedback = true
                } label: {
                    Label("No me sirve", systemImage: "hand.thumbsdown")
                }
            }
            Button {
                isAskingReport = true
            } label: {
                Label("Reportar", systemImage: "flag")
            }
    }

    /// Lo que salió bien va en el aviso de la app (`confirm`); debajo de los botones queda solo el error.
    @ViewBuilder
    private func noticeView(_ notice: Notice) -> some View {
        if case .failed(let message) = notice {
            ActionNotice(text: "\(message)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
        }
    }

    private func perform(_ action: SparkActionRequest.Action) {
        activeRequest = action
        requestChoseOption = false
        switch action {
        case .save:
            startSaving()
        case .dismiss:
            isAskingFeedback = true
        case .share:
            isSharing = true
        case .report:
            // Reportar no mueve la tarjeta: se libera enseguida y el diálogo sigue solo.
            activeRequest = nil
            onRequestFinished(false)
            isAskingReport = true
        }
    }

    private func finishRequest(_ succeeded: Bool) {
        guard activeRequest != nil else { return }
        activeRequest = nil
        onRequestFinished(succeeded)
    }

    /// La confirmación de lo que se hizo (paso 95j): sale abajo, en el aviso de la app, recién cuando se cerró lo que
    /// estaba abierto: la hoja o el diálogo y, si vino del reveal, el reveal (que se cierra en 0,2 s). Los errores
    /// quedan debajo de los botones.
    private func confirm(_ notice: Notice, closingSheet: Bool) {
        let message: String, art: AppToast.Art
        switch notice {
        case .saved: (message, art) = (String(localized: "Gancho guardado"), .hookKept)
        case .savedInProject: (message, art) = (String(localized: "Gancho guardado"), .hookStashed)
        case .feedback: (message, art) = (String(localized: "Anotado"), .twigDrop)
        case .reported: (message, art) = (String(localized: "Reporte enviado"), .twig)
        case .failed: self.notice = notice; return
        }
        let wait = (closingSheet ? 450 : 150) + (activeRequest != nil ? 250 : 0)
        // Un poco más largo que el de Capturar: el cuervo baja, se posa y se queda a la vista.
        appModel.showToast(message, art: art, after: .milliseconds(wait), for: .milliseconds(2400))
    }

    /// Guardar: con un proyecto en la mira (paso 99), el gancho va directo a ese proyecto, sin elegir.
    private func startSaving() {
        if FeatureFlag.projectAim.isEnabled, let aimed = spark.aimedProject {
            save(into: aimed)
        } else {
            isChoosingProject = true
        }
    }

    private func save(into project: ProjectRef) {
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await api.saveSpark(id: spark.id, projectID: project.id)
                ReviewPrompt.sparkSaved()
                var updated = spark
                updated.status = .saved
                updated.projectID = project.id
                updated.projectName = project.name
                confirm(.savedInProject, closingSheet: false)
                onChange(updated)
                appModel.dataChanged()
                finishRequest(true)
            } catch LumbreAPIError.tooManyProjects {
                isChoosingProject = true
            } catch {
                notice = .failed(error.localizedDescription)
                finishRequest(false)
            }
        }
    }

    private func sendFeedback(_ feedback: SparkFeedback) {
        Task {
            do {
                try await api.sendFeedback(sparkID: spark.id, feedback: feedback)
                var updated = spark
                updated.status = .discarded
                updated.feedback = feedback
                confirm(.feedback, closingSheet: true)
                onChange(updated)
                appModel.dataChanged()
                finishRequest(true)
            } catch {
                notice = .failed(error.localizedDescription)
                finishRequest(false)
            }
        }
    }

    private func report(_ reason: ReportReason) {
        Task {
            do {
                try await api.reportSpark(id: spark.id, reason: reason, note: nil)
                Analytics.track(.aiContentReported(object: "spark", reason: reason))
                confirm(.reported, closingSheet: true)
            } catch {
                notice = .failed(error.localizedDescription)
            }
        }
    }
}

/// Lo que el swipe del reveal le pide a `SparkActions`. Cada pedido es nuevo (su `id`), así el mismo lado se puede repetir.
struct SparkActionRequest: Equatable {
    enum Action: String {
        case save, dismiss, share, report
    }

    let action: Action
    let id = UUID()
}

/// Con tamaños de accesibilidad, el ícono va arriba del texto: al lado, "Planificar" y "Compartir" no entran en el
/// panel del reveal y se cortan por sílabas.
private struct ActionLabelStyle: LabelStyle {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: Space.s1) {
                configuration.icon
                configuration.title
            }
            .multilineTextAlignment(.center)
        } else {
            Label(configuration)
        }
    }
}

// MARK: "¿Por qué no te sirve?" (paso 95i)

/// Una hoja propia: el cuervo mira con un ojo la ramita que se cayó y abajo van los motivos, sin íconos del sistema.
/// Cerrar sin elegir es cancelar.
private struct FeedbackPrompt: ViewModifier {
    @Binding var isPresented: Bool
    let onChoose: (SparkFeedback) -> Void

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            FeedbackSheet { reason in
                onChoose(reason)
                isPresented = false
            } onCancel: {
                isPresented = false
            }
        }
    }
}

private struct FeedbackSheet: View {
    let onChoose: (SparkFeedback) -> Void
    let onCancel: () -> Void

    var body: some View {
        BrandChoiceSheet(title: "¿Por qué no te sirve?", message: "Con esto elegimos mejor los próximos ganchos.",
                         options: SparkFeedback.offered, label: \.label, onChoose: onChoose, onCancel: onCancel) {
            // El cuervo ladea la cabeza hacia la ramita que se le cayó. Sin rosa: el de la pantalla es el del gancho.
            HStack(alignment: .bottom, spacing: -Space.s1) {
                // La ramita en el suelo, delante del pico.
                Twig(isDim: true)
                    .frame(width: 34)
                    .rotationEffect(.degrees(62))
                    .offset(y: 4)
                SadCrow()
                    .frame(height: 58)
            }
        }
    }
}

/// Reportar un gancho o una respuesta del planificador (auditoría E8): la hoja chica de la marca, con el cuervo
/// atento y la ramita partida. Cerrar sin elegir es cancelar.
struct ReportSheet: View {
    let title: LocalizedStringKey
    let onChoose: (ReportReason) -> Void
    let onCancel: () -> Void

    var body: some View {
        BrandChoiceSheet(title: title, message: "Lo revisamos y ajustamos lo que genera Lumbre.",
                         options: ReportReason.allCases, label: \.label, onChoose: onChoose, onCancel: onCancel) {
            HStack(alignment: .bottom, spacing: Space.s1) {
                // La ramita rota a los pies del cuervo: algo no salió bien.
                BrandIcon(.snapped, scale: 1.6)
                    .foregroundStyle(Palette.inkMuted)
                // Sin rosa: la hoja sale encima del gancho, que ya tiene el suyo.
                CrowPose(headAngle: -11, eyeLit: false)
                    .frame(height: 58)
            }
        }
    }
}

/// Una hoja chica de la marca para elegir una opción (paso 95i, auditoría E8): un dibujo del cuervo, el título en
/// serif, una línea de contexto, las opciones como filas de texto y "Ahora no". Sin íconos del sistema.
struct BrandChoiceSheet<Option: Hashable, Art: View>: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let options: [Option]
    let label: (Option) -> LocalizedStringKey
    let onChoose: (Option) -> Void
    let onCancel: () -> Void
    @ViewBuilder let art: () -> Art
    @State private var height: CGFloat = 420

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            art()
                .padding(.top, Space.s2)
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(title)
                    .lumbreDisplay(.title2)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
            }
            VStack(spacing: 0) {
                ForEach(Array(options.enumerated()), id: \.element) { index, option in
                    if index > 0 { Divider().overlay(Palette.border) }
                    Button { onChoose(option) } label: {
                        Text(label(option))
                            .font(.body)
                            .foregroundStyle(Palette.ink)
                            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            Button("Ahora no", action: onCancel)
                .font(.callout.weight(.medium))
                .foregroundStyle(Palette.inkMuted)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(.horizontal, Space.s6)
        .padding(.top, Space.s4)
        .padding(.bottom, Space.s2)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 + Space.s6 }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.surface)
        .presentationCornerRadius(Radius.lg)
    }
}

/// El cuervo triste de "No me sirve": al aparecer agacha la cabeza hacia la ramita que se le cayó y baja el párpado.
/// Es un gesto nuestro, no una conducta del cuervo real. Sin rosa en el ojo. Con Reducir movimiento, ya agachado.
struct SadCrow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var droop = 0.0

    var body: some View {
        CrowPose(headAngle: -24 * droop, eyeLit: false, eyeOpen: 1 - 0.6 * droop)
            .offset(y: 2 * droop)
            .task {
                if reduceMotion {
                    droop = 1
                } else {
                    try? await Task.sleep(for: .milliseconds(250))
                    withAnimation(.easeInOut(duration: 0.7)) { droop = 1 }
                }
            }
    }
}
