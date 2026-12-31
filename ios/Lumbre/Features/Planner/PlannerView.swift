import LumbreCore
import LumbreDesign
import SwiftUI

/// Planificador Pro: chat anclado a una chispa. Conoce el perfil, los dos hallazgos y el proyecto.
/// Con el flag `free_planner_trial`, free tiene una prueba de un solo hilo (unos 10 mensajes); el segundo lleva a Pro.
/// Guía con el método de los tres cuartos de Walt Disney: Soñador, Realista, Crítico y síntesis (con `planner_v3`,
/// también "Tu opinión" antes del Crítico).
/// Con el flag `planner_lenses`, suma tres lentes: la chispa como modelo de negocio, trama o post (planner_lens.v1).
struct PlannerView: View {
    let sparkID: Spark.ID
    /// `planner_opened.entry`: `spark_detail` o `project`.
    let entry: String

    @Environment(\.api) var api
    @Environment(AppModel.self) var appModel
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @State var spark: Spark?
    @State var messages: [PlannerMessage] = []
    @State var credits: [Credit] = []
    @State var isLoading = true
    @State var loadError: Error?
    @State var mode: PlannerMode = .quick
    @State var draft = ""
    /// Mensaje del usuario que se está procesando y la respuesta que va llegando.
    @State var pending: (question: String, answer: String)?
    @State var streamTask: Task<Void, Never>?
    @State var inlineError: String?
    @State private var reportingMessage: PlannerMessage?
    @State var didReport = false
    @State private var didTrackOpen = false
    /// Ideas con plan (paso 101): con 3, se piden los principios propios una sola vez.
    @State var plannedIdeas = 0
    @State private var isWritingPrinciples = false
    /// Prueba del planificador en free (paso 103): un hilo, unos 10 mensajes, atado a la primera chispa.
    @State var trial: PlannerTrial?
    @State var trialLoaded = false
    @State var didOfferProForTrial = false
    @FocusState var isComposing: Bool

    static let bottomID = "bottom"

    var body: some View {
        Group {
            if !appModel.isPro && !offersTrial {
                lockedState
            } else if offersTrial && !trialLoaded {
                CrowLoader().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if offersTrial && !inTrial {
                if let trial {
                    ScrollView { PlannerTrialUsedState(trial: trial) { appModel.presentPaywall(trigger: "planner_trial") } }
                } else {
                    lockedState
                }
            } else if let loadError {
                ScrollView { LoadErrorView(error: loadError) { Task { await load() } } }
            } else {
                chat
            }
        }
        .neuralBackground()
        .navigationTitle("Planificar")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .onAppear {
            Analytics.screen("planner")
            if !didTrackOpen {
                didTrackOpen = true
                Analytics.track(.plannerOpened(entry: entry))
            }
        }
        .onDisappear { streamTask?.cancel() }
        .sheet(isPresented: $isWritingPrinciples, onDismiss: {
            isComposing = false
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }) {
            NavigationStack {
                PrinciplesEditor(source: "prompt") { isWritingPrinciples = false }
            }
        }
        .confirmationDialog(
            "Reportar esta respuesta",
            isPresented: Binding(get: { reportingMessage != nil }, set: { if !$0 { reportingMessage = nil } }),
            titleVisibility: .visible,
            presenting: reportingMessage
        ) { message in
            ForEach(ReportReason.allCases, id: \.self) { reason in
                Button(reason.label) { report(message, reason: reason) }
            }
        } message: { _ in
            Text("Lo revisamos y ajustamos lo que genera Lumbre.")
        }
    }

    // MARK: Chat

    var chat: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Space.s3) {
                    editorialHeader
                    if !messages.isEmpty || pending != nil {
                        RoomStepper(current: currentRoom, rooms: PlannerRoom.steps(for: method))
                            .padding(.bottom, Space.s2)
                    }
                    if isLoading {
                        CrowLoader().frame(maxWidth: .infinity).padding(.top, Space.s8)
                    } else if messages.isEmpty && pending == nil {
                        disneyIntro
                        if usesLenses { lensIntro }
                    }
                    ForEach(messages) { message in
                        bubble(for: message)
                    }
                    if let pending {
                        ChatBubble(role: .user, text: pending.question)
                        let visible = PlannerRoom.split(pending.answer).text
                        if visible.isEmpty {
                            // Mientras piensa, el cuervo picotea (paso 95e).
                            CrowLoader(width: 44)
                                .padding(.vertical, Space.s2)
                                .accessibilityLabel(Text("El planificador está escribiendo"))
                        } else {
                            ChatBubble(role: .planner, text: visible.isEmpty ? "…" : visible, isStreaming: true)
                                .accessibilityLabel(visible.isEmpty ? Text("El planificador está escribiendo") : Text(visible))
                        }
                    }
                    if showsPrinciplesPrompt {
                        PrinciplesPromptCard(plannedIdeas: plannedIdeas) {
                            isWritingPrinciples = true
                        } onDismiss: {
                            dismissPrinciplesPrompt()
                        }
                    }
                    if let inlineError {
                        ActionNotice(text: "\(inlineError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                    }
                    if didReport {
                        ActionNotice(text: "Reporte enviado")
                    }
                    if isLargeText {
                        VStack(alignment: .leading, spacing: Space.s2) {
                            quickReplyButtons
                            modePicker
                        }
                        .padding(.top, Space.s2)
                    }
                    Color.clear.frame(height: 1).id(Self.bottomID)
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
            }
            .scrollDismissesKeyboard(.interactively)
            // Sin `defaultScrollAnchor(.bottom)`: con pocos mensajes pegaba el hilo abajo y dejaba un hueco arriba.
            // Arranca arriba y baja al último mensaje solo si el hilo no entra en la pantalla.
            .onAppear { scrollToBottom(proxy, animated: false) }
            .onChange(of: messages.count) { scrollToBottom(proxy) }
            .onChange(of: pending?.answer) { scrollToBottom(proxy, animated: false) }
            // El pedido de principios llega después de cargar el hilo: que se vea.
            .onChange(of: showsPrinciplesPrompt) { _, shows in if shows { scrollToBottom(proxy) } }
            .safeAreaInset(edge: .bottom) {
                if trialEnded {
                    PlannerTrialEnd { appModel.presentPaywall(trigger: "planner_trial_end") }
                        .padding(.horizontal, Space.s4)
                        .padding(.bottom, Space.s2)
                } else {
                    composer
                }
            }
        }
    }

    /// Lo que se planifica: "Planificando" (o el proyecto) en versalitas y el gancho en serif, sobre un filete.
    /// Título de relleno mientras carga la chispa (va tapado con `.redacted`, no se ve).
    private static let placeholderTitle = "Un hallazgo × otro hallazgo"

    private var editorialHeader: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Group {
                if let projectName = spark?.projectName {
                    Text("Para \(projectName)")
                } else {
                    Text("Planificando")
                }
            }
            .font(.caption.weight(.semibold))
            .tracking(0.9)
            .textCase(.uppercase)
            .foregroundStyle(Palette.inkMuted)
            Text(spark?.title ?? Self.placeholderTitle)
                .lumbreSectionTitle()
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, Space.s3)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: 1) }
        .redacted(reason: spark == nil ? .placeholder : [])
        .accessibilityElement(children: .combine)
        .padding(.bottom, Space.s2)
    }

    @ViewBuilder
    private func bubble(for message: PlannerMessage) -> some View {
        switch message.role {
        case .user:
            ChatBubble(role: .user, text: message.displayText)
        case .assistant:
            if let lens = message.lens {
                Text("Lente: \(lens.title)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.inkMuted)
                    .padding(.bottom, -Space.s2)
            }
            ChatBubble(role: .planner, text: message.displayText)
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = message.content
                    } label: {
                        Label("Copiar", systemImage: "doc.on.doc")
                    }
                    Button {
                        reportingMessage = message
                    } label: {
                        Label("Reportar", systemImage: "flag")
                    }
                }
                .accessibilityAction(named: "Reportar") { reportingMessage = message }
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        PlannerView(sparkID: MockData.recentSparks[0].id, entry: "spark_detail")
    }
    .environment(AppModel())
    .preferredColorScheme(.light)
}
#endif
