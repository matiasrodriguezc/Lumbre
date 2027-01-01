import LumbreCore
import LumbreDesign
import SwiftUI

/// Pro cierra el ciclo (flag `pro_close_loop`): la tarjeta de la primera semana de Pro. Vuelve sobre lo que la persona
/// quiso hacer cuando compró, con la voz del cuervo y sin vender nada: una pregunta, una línea y, si hay adónde ir, un
/// botón. El cuervo con el ojo en tinta: el rosa de Hoy es el del gancho (el logo Pro lleva el ojo rosa, por eso no va).
struct ProWeekCard: View {
    let card: ProFirstWeek.Card
    /// nil cuando no hay adónde ir (los ganchos extra se piden ahí mismo, en Hoy).
    let onOpen: (() -> Void)?
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            CrowPose(eyeLit: false)
                .frame(width: 56)
                .padding(.top, Space.s1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(copy.title)
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                Text(copy.body)
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                if let onOpen, let action = copy.action {
                    HStack(spacing: Space.s3) {
                        Button("Ahora no", action: onClose)
                            .buttonStyle(.lumbre(.ghost, fullWidth: true))
                        Button(action, action: onOpen)
                            .buttonStyle(.lumbre(.secondary, fullWidth: true))
                    }
                } else {
                    Button("Entendido", action: onClose)
                        .buttonStyle(.lumbre(.secondary))
                }
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private var copy: (title: LocalizedStringKey, body: LocalizedStringKey, action: LocalizedStringKey?) {
        Self.copy(card)
    }

    /// Qué dice cada tarjeta. `action` es el botón, si lleva a algún lado.
    static func copy(_ card: ProFirstWeek.Card) -> (title: LocalizedStringKey, body: LocalizedStringKey, action: LocalizedStringKey?) {
        switch (card.stage, card.use) {
        // Días 2-3: el motivo.
        case (.reason, .planner):
            ("¿Cómo te fue con el plan?", "Quedó donde lo dejaste. Si un paso se trabó, lo miramos de nuevo.", "Volver al plan")
        case (.reason, .projects):
            ("¿Cómo viene lo que tenés entre manos?", "Poné un proyecto en la mira y tallo los ganchos de cada mañana a su medida.", "Ver proyectos")
        case (.reason, .stuck):
            ("¿Se destrabó?", "Si sigue duro, tocá “Estoy trabado” adentro del proyecto. Voy a buscar la ramita más lejana.", "Ver proyectos")
        case (.reason, .pick):
            ("¿Probaste elegir qué se cruza?", "Abrí un hallazgo y tocá “Combinar con…”. Vos elegís la otra ramita; yo tallo el gancho.", "Ir a la Colección")
        case (.reason, .extra):
            ("Otro gancho, cuando quieras", "Si te quedaste con ganas, pedí otro acá mismo, en Hoy. Sin apuro.", nil)
        case (.reason, .distill):
            ("¿Me pasaste un link?", "Mandame un link, una foto o un PDF: lo leo y lo dejo como hallazgo.", "Capturar")
        case (.reason, .imports):
            ("¿Trajiste tus notas?", "Cada nota que importes puede ser una ramita para mañana.", "Importar notas")
        // Días 6-7: el motivo, de otra forma.
        case (.reasonAgain, .planner):
            ("Una prueba chica", "¿Cuál es la prueba más chica que podrías hacer con tu idea? El plan sigue ahí.", "Volver al plan")
        case (.reasonAgain, .projects):
            ("Una semana con tus proyectos", "¿Algún gancho le sirvió a tu proyecto? Guardalo ahí y no se pierde.", "Ver proyectos")
        case (.reasonAgain, .stuck):
            ("Cuando algo se frena", "Lo trabado a veces se destraba con algo lejano. “Estoy trabado” está en cada proyecto, cuando lo necesites.", "Ver proyectos")
        case (.reasonAgain, .pick):
            ("Dos que nunca se cruzaron", "Elegí dos hallazgos de mundos bien distintos y mirá qué sale.", "Ir a la Colección")
        case (.reasonAgain, .extra):
            ("¿Cuál te quedó dando vueltas?", "De los ganchos de esta semana, guardá el que no se te va de la cabeza.", nil)
        case (.reasonAgain, .distill):
            ("Lo que leíste esta semana", "Si algo te quedó de una nota o de un libro, pasámelo. Lo convierto en ramita.", "Capturar")
        case (.reasonAgain, .imports):
            ("Notas viejas, ganchos nuevos", "Lo que anotaste hace años también se cruza con lo de hoy.", "Importar notas")
        // Días 4-5: otro uso que todavía no probó.
        case (.other, .planner):
            ("Un gancho, en pasos", "Abrí un gancho guardado y tocá Planificar. Yo pregunto; el insight lo ponés vos.", "Planificar un gancho")
        case (.other, .pick):
            ("Elegí vos qué se cruza", "Desde un hallazgo, “Combinar con…” junta la ramita que quieras.", "Ir a la Colección")
        case (.other, .projects), (.other, .stuck):
            ("Un proyecto en la mira", "Con un proyecto en la mira, el gancho de cada mañana va para él.", "Ver proyectos")
        case (.other, .distill):
            ("Links, fotos y PDFs", "Pasame uno y lo leo por vos.", "Capturar")
        case (.other, .extra):
            ("Más de un gancho", "Cuando quieras otro, pedilo en Hoy: hasta 10 por día.", nil)
        case (.other, .imports):
            ("Tus notas, como ramitas", "Importá las notas que tengas en otra app y se suman a tu colección.", "Importar notas")
        }
    }
}

#if DEBUG
#Preview("Pro: la primera semana") {
    ScrollView {
        VStack(spacing: Space.s4) {
            ProWeekCard(card: .init(stage: .reason, use: .planner, reason: .planner), onOpen: {}, onClose: {})
            ProWeekCard(card: .init(stage: .other, use: .pick, reason: .planner), onOpen: {}, onClose: {})
            ProWeekCard(card: .init(stage: .reasonAgain, use: .extra, reason: .extra), onOpen: nil, onClose: {})
        }
        .padding()
    }
    .background(Palette.bg)
}
#endif
