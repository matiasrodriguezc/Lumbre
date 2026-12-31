import LumbreCore
import LumbreDesign
import SwiftUI

// El planificador: cargar el hilo, mandar mensajes, el stream y los errores.

extension PlannerView {
    // MARK: Lógica

    var lockedState: some View {
        ContentUnavailableView {
            Label { Text("El planificador es parte de Lumbre Pro") } icon: { BrandIcon(.feather) }
        } description: {
            Text(true
                 ? "Bajá cada idea a un plan con el método de los tres cuartos de Walt Disney: soñarla en grande, hacerla real y buscarle los agujeros."
                 : "Bajá cada idea a un plan: un backlog para arrancar, un abogado del diablo y el stack que usarías.")
        } actions: {
            Button("Ver Lumbre Pro") { appModel.presentPaywall(trigger: "planner") }
                .buttonStyle(.lumbre(.pro))
        }
    }

    func load() async {
        do {
            async let spark = api.spark(id: sparkID)
            async let messages = api.plannerMessages(sparkID: sparkID)
            (self.spark, self.messages) = try await (spark, messages)
            loadError = nil
        } catch {
            loadError = error
        }
        isLoading = false
        await loadTrial()
        await loadCredits()
        await refreshPlannedIdeas()
    }

    /// La prueba del planificador se ofrece a free con el flag (no a invitados ni a Pro).
    var offersTrial: Bool {
        !appModel.isPro && !appModel.isGuest && FeatureFlag.freePlannerTrial.isEnabled
    }

    /// Esta chispa está usando (o puede usar) la prueba.
    var inTrial: Bool { offersTrial && (trial?.covers(sparkID) ?? false) }

    /// Se gastaron los mensajes de la prueba con esta chispa: el composer deja lugar al cierre.
    var trialEnded: Bool { inTrial && (trial?.isExhausted ?? false) && !isStreaming }

    private func loadTrial() async {
        guard offersTrial else { return }
        let before = trial
        if let fresh = try? await api.plannerTrial() { trial = fresh }
        trialLoaded = true
        if let trial, before?.isExhausted == false, trial.isExhausted, trial.sparkID == sparkID {
            Analytics.track(.plannerTrialEnded(sparkMessages: trial.total))
        }
        // El segundo hilo es el momento de ofrecer Pro: el paywall se abre una vez, con el estado detrás.
        if let trial, !trial.covers(sparkID), !didOfferProForTrial {
            didOfferProForTrial = true
            appModel.presentPaywall(trigger: "planner_trial")
        }
    }

    private func loadCredits() async {
        if let credits = try? await api.credits() {
            self.credits = credits
        }
    }

    func send(_ text: String, lens: PlannerLens? = nil) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isStreaming else { return }
        // Sin el "Acepto" no sale nada hacia la IA, tampoco una lente (el servidor responde 403 ai_consent_required).
        guard AIConsent.isGranted else {
            appModel.presentAIConsent()
            return
        }
        let method = method
        if let lens {
            Analytics.track(.plannerLensUsed(lens: lens, mode: mode, method: method))
        }
        draft = ""
        inlineError = nil
        didReport = false
        pending = (question, "")
        let mode = inTrial ? PlannerMode.quick : mode
        streamTask = Task {
            do {
                // Lo que llega del stream viene en ráfagas despareja: el pacer lo muestra palabra por palabra,
                // a ritmo parejo, y acelera si se atrasa. Con Reducir movimiento se muestra tal cual llega.
                let buffer = StreamBuffer()
                let stream = api.sendPlannerMessage(sparkID: sparkID, text: question, mode: mode, method: method, lens: lens)
                let reader = Task { @MainActor in
                    defer { buffer.isDone = true }
                    for try await chunk in stream { buffer.text += chunk }
                }
                defer { reader.cancel() }
                var shown = 0
                while true {
                    let target = buffer.text
                    if shown < target.count {
                        shown = reduceMotion ? target.count : StreamBuffer.nextWordEnd(in: target, after: shown)
                        pending?.answer = String(target.prefix(shown))
                        try await Task.sleep(for: .milliseconds(StreamBuffer.pause(backlog: target.count - shown)))
                    } else if buffer.isDone {
                        break
                    } else {
                        try await Task.sleep(for: .milliseconds(16))
                    }
                }
                try await reader.value
                await finish()
            } catch is CancellationError {
                await finish(stopped: true)
            } catch LumbreAPIError.proRequired {
                pending = nil
                draft = question
                if offersTrial {
                    await loadTrial()
                    if inTrial { appModel.presentPaywall(trigger: "planner_trial_end") }
                } else {
                    appModel.presentPaywall(trigger: "planner")
                }
            } catch LumbreAPIError.accountRequired {
                pending = nil
                draft = question
                appModel.presentAccount(trigger: "planner")
            } catch LumbreAPIError.quotaExceeded where inTrial {
                pending = nil
                draft = question
                await loadTrial()
            } catch LumbreAPIError.quotaExceeded {
                pending = nil
                draft = question
                inlineError = mode == .deep
                    ? String(localized: "Llegaste al uso justo de plan profundo de este mes. Podés seguir en modo rápido.")
                    : String(localized: "Llegaste al uso justo del planificador de este mes. Se renueva el mes que viene.")
            } catch {
                if Task.isCancelled {
                    await finish(stopped: true)
                } else {
                    pending = nil
                    draft = question
                    inlineError = error.localizedDescription
                }
            }
            streamTask = nil
        }
    }

    func stop() {
        streamTask?.cancel()
    }

    /// Recarga el hilo del servidor (con los ids para poder reportar). Si se frenó, deja lo que llegó.
    private func finish(stopped: Bool = false) async {
        let partial = pending
        if let fresh = try? await api.plannerMessages(sparkID: sparkID), !fresh.isEmpty, fresh.count > messages.count {
            messages = fresh
        } else if let partial {
            let base = (messages.map(\.id).max() ?? 0)
            messages.append(PlannerMessage(id: base + 1, role: .user, content: partial.question, mode: mode, createdAt: .now))
            if !partial.answer.isEmpty {
                let answer = stopped ? partial.answer + "\n\n" + String(localized: "_(Respuesta detenida)_") : partial.answer
                messages.append(PlannerMessage(id: base + 2, role: .assistant, content: answer, mode: mode, createdAt: .now))
            }
        }
        pending = nil
        await loadTrial()
        await loadCredits()
        await refreshPlannedIdeas()
    }

    func report(_ message: PlannerMessage, reason: ReportReason) {
        Task {
            do {
                // Mientras no haya un endpoint propio, el reporte va con la chispa y el id del mensaje en la nota.
                try await api.reportSpark(id: sparkID, reason: reason, note: "planner_message:\(message.id)")
                Analytics.track(.aiContentReported(object: "planner_message", reason: reason))
                didReport = true
            } catch {
                inlineError = error.localizedDescription
            }
        }
    }

    func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool = true) {
        if animated {
            withAnimation(reduceMotion ? nil : .snappy) { proxy.scrollTo(Self.bottomID, anchor: .bottom) }
        } else {
            proxy.scrollTo(Self.bottomID, anchor: .bottom)
        }
    }
}
