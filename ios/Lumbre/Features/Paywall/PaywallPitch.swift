import LumbreCore
import SwiftUI

/// Qué dice el paywall según desde dónde se abrió (auditoría G10 y G11, flag `paywall_by_trigger`). Un solo paywall
/// para todos los triggers, pero el titular y el primer beneficio son los de lo que la persona quiso hacer, y Pro se
/// cuenta como "trabajar la idea": primero el planificador y los proyectos, al final el volumen de ganchos. El plan
/// gratis no se recorta: se dice qué sigue igual.
struct PaywallPitch {
    enum Benefit: CaseIterable {
        case planner, projects, distill, pick, imports, volume

        var text: LocalizedStringKey {
            switch self {
            case .planner: "El planificador para bajar cada gancho a pasos, con seguimiento de lo que hiciste"
            case .projects: "Proyectos ilimitados, con “Estoy trabado” cuando uno no avanza"
            case .distill: "Conceptualización automática de links, fotos y PDFs"
            case .pick: "Elegís qué hallazgos se cruzan"
            case .imports: "Importás todas tus notas, sin el tope de 50"
            case .volume: "Hasta 10 ganchos por día"
            }
        }
    }

    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let benefits: [Benefit]

    /// Orden por resultado: trabajar la idea primero, el volumen al final. Importar solo aparece si se vino de ahí.
    private static let order: [Benefit] = [.planner, .projects, .distill, .pick, .volume]

    init(trigger: String) {
        let lead: Benefit
        switch trigger {
        case "planner_trial_end":
            title = "Llevá este gancho a un plan"
            subtitle = "Seguí con el planificador hasta tener los próximos pasos."
            lead = .planner
        case "planner", "planner_trial":
            title = "Bajá tus ganchos a tierra"
            subtitle = "El planificador convierte cada gancho en pasos concretos."
            lead = .planner
        case "projects":
            title = "Todo lo que tenés entre manos"
            subtitle = "Un proyecto para cada cosa, y ganchos que trabajan para el que tenés en la mira."
            lead = .projects
        case "stuck":
            title = "Destrabá tu proyecto"
            subtitle = "“Estoy trabado” te da ganchos pensados para lo que no avanza."
            lead = .projects
        case "distill":
            title = "Guardá un link y listo"
            subtitle = "Pro lee links, fotos y PDFs y los conceptualiza por vos."
            lead = .distill
        case "extra_sparks":
            title = "Otro gancho cuando tengas ganas"
            subtitle = "Para los días en que querés seguir cruzando ideas."
            lead = .volume
        case "combine_with":
            title = "Elegí qué se cruza"
            subtitle = "Combiná un hallazgo con el que quieras y mirá qué gancho sale."
            lead = .pick
        case "import_notes":
            title = "Traé todas tus notas"
            subtitle = "En gratis importás hasta 50. Con Pro, todas."
            lead = .imports
        default:
            title = "Trabajá cada idea"
            subtitle = "Lumbre gratis te da un gancho por día. Pro te ayuda a llevarlo a algo."
            lead = .planner
        }
        benefits = [lead] + Self.order.filter { $0 != lead }
    }
}
