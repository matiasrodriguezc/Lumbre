import LumbreCore
import LumbreDesign
import SwiftUI

// El planificador: el método de los tres cuartos, los principios propios y las lentes.

extension PlannerView {
    // MARK: Método de los tres cuartos

    /// Método v3 (paso 100): núcleo de la idea, versiones opuestas, "Tu opinión" y un Crítico que pregunta.
    private var usesV3: Bool { FeatureFlag.plannerV3.isEnabled }

    var method: PlannerMethod { usesV3 ? .disneyV3 : .disney }

    /// Cuarto de la última respuesta con marca (o de la que está llegando).
    var currentRoom: PlannerRoom? {
        if let pending, let room = PlannerRoom.split(pending.answer).room { return room }
        return messages.last { $0.role == .assistant && $0.room != nil }?.room
    }

    /// Atajos del composer: en los cuartos, los del método; antes de empezar, ninguno (arranca con el botón del Soñador);
    /// con un hilo que no entró al método, la entrada al Soñador y los de siempre; después de la síntesis o sin el método,
    /// los de siempre.
    var quickReplies: [(label: String, prompt: String)] {
        let presets = PlannerPreset.allCases.map { (label: $0.label, prompt: $0.prompt) }
        switch currentRoom {
        case nil:
            // Un hilo que empezó sin el método (o con una lente) puede entrar al Soñador desde acá.
            let start = (label: String(localized: "Entrar al cuarto del Soñador"), prompt: String(localized: "Empecemos por el Soñador."))
            return messages.isEmpty ? [] : [start] + presets
        case .dreamer: return [
            (String(localized: "Más grande todavía"), String(localized: "Llevalo más grande todavía.")),
            (String(localized: "Pasemos al Realista"), String(localized: "Pasemos al siguiente cuarto: el Realista.")),
        ]
        case .realist: return [
            (String(localized: "No sé cuánta plata"), String(localized: "Todavía no sé cuánta plata haría falta.")),
            (String(localized: "Pasemos al Crítico"), String(localized: "Pasemos al siguiente cuarto: el Crítico.")),
        ]
        // "Tu opinión" es una línea propia: sin atajos.
        case .instinct: return []
        case .critic: return [
            (String(localized: "Pasemos a la síntesis"), String(localized: "Pasemos al siguiente cuarto: la síntesis.")),
        ]
        case .plan: return presets
        }
    }

    // MARK: Principios propios

    /// Después de 3 ideas con plan, una sola vez, fuera de los cuartos del método (nunca a mitad de una pregunta).
    var showsPrinciplesPrompt: Bool {
        guard FeatureFlag.ownPrinciples.isEnabled, let profile = appModel.profile,
              profile.principles.isEmpty, !profile.principlesAsked,
              plannedIdeas >= 3, pending == nil, messages.last?.role == .assistant else { return false }
        return currentRoom == nil || currentRoom == .plan
    }

    func refreshPlannedIdeas() async {
        guard FeatureFlag.ownPrinciples.isEnabled, appModel.profile?.principlesAsked == false else { return }
        if let count = try? await api.plannedIdeasCount() { plannedIdeas = count }
    }

    func dismissPrinciplesPrompt() {
        Analytics.track(.principlesDismissed(plannedIdeas: plannedIdeas))
        Task {
            if let profile = try? await api.updateProfile(ProfileUpdate(markPrinciplesAsked: true)) {
                appModel.setProfile(profile)
            }
        }
    }

    // MARK: Lentes

    var usesLenses: Bool { FeatureFlag.plannerLenses.isEnabled }

    /// Las lentes van donde van los atajos de siempre: sin el método, después de la síntesis o si el hilo empezó
    /// sin el método. En los cuartos no aparecen, para no sacar a la persona del método (el servidor igual no lo avanza).
    /// Con el método y el hilo vacío, están en la intro (`lensIntro`).
    var composerLenses: [PlannerLens] {
        guard usesLenses, !quietIntro else { return [] }
        switch currentRoom {
        case nil: return messages.isEmpty ? [] : PlannerLens.offered
        case .plan: return PlannerLens.offered
        case .dreamer, .realist, .instinct, .critic: return []
        }
    }

    /// Auditoría E17 (flag `quiet_planner_intro`): el planificador vacío muestra solo el Soñador y el botón, y las
    /// lentes recién aparecen después de la primera respuesta, juntas en un chip con su menú.
    var quietIntro: Bool { FeatureFlag.quietPlannerIntro.isEnabled }

    /// El chip "Mirala con una lente": después de la primera respuesta y fuera de "Tu opinión", que va sin atajos.
    var showsLensMenu: Bool {
        usesLenses && quietIntro && messages.contains { $0.role == .assistant } && currentRoom != .instinct
    }

    var lensMenu: some View {
        Menu {
            ForEach(PlannerLens.offered, id: \.self) { lens in
                Button(lens.title) { send(lens.prompt, lens: lens) }
            }
        } label: {
            LumbreChip(String(localized: "Mirala con una lente"), variant: .select)
        }
        .disabled(isStreaming || isLoading)
    }

    var lensIntro: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("O mirala con una lente")
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
            Text(usesV3
                 ? "Un modelo de negocio, una trama, un post, tres lugares donde probarla o cómo presentarla, cada uno con su formato."
                 : "Un modelo de negocio, una trama o un post, cada uno con su formato.")
                .font(.callout)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s2) { lensIntroButtons }
                VStack(alignment: .leading, spacing: Space.s2) { lensIntroButtons }
            }
        }
        .padding(.top, Space.s4)
    }

    private var lensIntroButtons: some View {
        ForEach(PlannerLens.offered, id: \.self) { lens in
            Button {
                send(lens.prompt, lens: lens)
            } label: {
                LumbreChip(lens.title, variant: .select)
            }
            .buttonStyle(.plain)
            .disabled(isStreaming || isLoading)
            .accessibilityLabel(Text("Lente: \(lens.title)"))
        }
    }

    var disneyIntro: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            // Auditoría E17: el título decía "Tres cuartos" y listaba cinco.
            Text("Un cuarto por vez")
                .lumbreDisplay(.title2)
                .foregroundStyle(Palette.ink)
            if quietIntro {
                // Solo el primer cuarto: los demás aparecen arriba, en los escalones, cuando llega su turno.
                roomLine("Soñador", usesV3
                         ? "Cómo se ve si funciona por completo. Después, más grande, y dos versiones opuestas."
                         : "Cómo se ve si funciona por completo, sin presupuesto ni reglas. Y después, más grande.")
            } else {
                Text("Vamos a pasar este gancho por el método de Walt Disney. No se entra al cuarto siguiente hasta terminar el actual.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
            }
            if !quietIntro && usesV3 {
                VStack(alignment: .leading, spacing: 0) {
                    roomLine("Soñador", "Cómo se ve si funciona por completo. Después, más grande, y dos versiones opuestas.")
                    roomLine("Realista", "Lo primero que tiene que pasar y lo que podés hacer esta semana.")
                    roomLine("Tu opinión", "En una línea, qué te parece tu idea, antes de cualquier crítica.")
                    roomLine("Crítico", "Tres preguntas, de a una. Pregunta, no dictamina.")
                    roomLine("Síntesis", "El sueño, el plan en cinco pasos, los tres agujeros, tu instinto y el cuarto que salteás.")
                }
            } else if !quietIntro {
                VStack(alignment: .leading, spacing: 0) {
                    roomLine("Soñador", "Cómo se ve si funciona por completo, sin presupuesto ni reglas. Y después, más grande.")
                    roomLine("Realista", "Los pasos, la gente, la plata y lo primero que tiene que pasar.")
                    roomLine("Crítico", "Qué falta, qué puede salir mal y quién lo odiaría.")
                    roomLine("Síntesis", "El sueño en una frase, el plan en cinco pasos, los tres agujeros y el cuarto que salteás.")
                }
            }
            // Sin el punto rosa (auditoría E15): el rosa no va en los botones.
            Button("Entrar al cuarto del Soñador") {
                send(String(localized: "Empecemos por el Soñador."))
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            .disabled(isLoading)
            if !quietIntro {
                Text("Cada respuesta usa una consulta del planificador.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            }
        }
        .padding(.vertical, Space.s2)
    }

    private func roomLine(_ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.headline).foregroundStyle(Palette.ink)
            Text(detail).font(.callout).foregroundStyle(Palette.inkMuted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, Space.s2)
        .axonRow(spacing: 0) {
            Circle().fill(Palette.ink).frame(width: 12, height: 12)
        }
    }
}
