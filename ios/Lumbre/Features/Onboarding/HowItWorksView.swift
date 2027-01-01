import LumbreCore
import LumbreDesign
import SwiftUI

/// "Cómo funciona" (paso 95g): cuatro tarjetas para quien no sabe nada del cuervo de Nueva Caledonia. Lo que se dice
/// del cuervo sale de `design/exploraciones/universo-cuervo/investigacion.md`.
struct HowItWorksCard: Identifiable {
    let id: Int
    let title: LocalizedStringKey
    let text: LocalizedStringKey
    let scene: HowItWorksArt.Scene

    @MainActor static let all: [HowItWorksCard] = [
        HowItWorksCard(
            id: 0,
            title: "Conocé al cuervo",
            text: "En una isla del Pacífico, Nueva Caledonia, vive un cuervo que fabrica sus propias herramientas. Junta ramitas y les talla un gancho para sacar comida de los troncos.",
            scene: .crow
        ),
        HowItWorksCard(
            id: 1,
            title: "Tus hallazgos son ramitas",
            text: "Todo lo que guardás en Lumbre es un hallazgo: una frase, un link, una foto, algo que viste. Cada hallazgo es una ramita, y en tu colección están todas juntas.",
            scene: .twigs
        ),
        HowItWorksCard(
            id: 2,
            title: "Dos ramitas, un gancho",
            text: "El cuervo no talla el gancho de cualquier lado: lo saca del nudo donde se juntan dos ramitas. Lumbre hace lo mismo. Cada mañana junta dos hallazgos de mundos distintos y te muestra la idea que sale del cruce: tu gancho del día.",
            scene: .fork
        ),
        HowItWorksCard(
            id: 3,
            title: "Tu gancho, tu herramienta",
            text: "Si un gancho te sirve, guardalo, como el cuervo que pisa su herramienta para no perderla. Después lo podés llevar a un Proyecto o planificar qué hacer con él.",
            scene: .keep
        ),
    ]

    /// Onboarding corto (auditoría G1, flag `short_onboarding`): todo en una tarjeta, con el cuervo tallando el gancho.
    /// Las cuatro quedan en Perfil.
    @MainActor static let short: [HowItWorksCard] = [
        HowItWorksCard(
            id: 0,
            title: "Dos ramitas, un gancho",
            text: "En Nueva Caledonia vive un cuervo que junta dos ramitas y, del nudo donde se cruzan, talla un gancho. Lumbre hace lo mismo con tus hallazgos: cada mañana junta dos de mundos distintos y te muestra la idea que sale del cruce.",
            scene: .fork
        ),
    ]
}

/// Las tarjetas, una por página, con "Saltear" arriba y "Siguiente" o "Entendido" abajo.
/// `onClose` recibe cuántas tarjetas vio y si la salteó.
struct HowItWorksPager: View {
    var cards = HowItWorksCard.all
    var onClose: (_ cardsSeen: Int, _ skipped: Bool) -> Void
    @State private var page = 0
    @State private var seen = 1
    private var isLast: Bool { page == cards.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Saltear") { onClose(seen, true) }
                    .font(.body)
                    .foregroundStyle(Palette.inkMuted)
                    .opacity(isLast ? 0 : 1)
                    .disabled(isLast)
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)

            TabView(selection: $page) {
                ForEach(cards) { card in
                    cardView(card)
                        .tag(card.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: page) { _, newValue in seen = max(seen, newValue + 1) }

            if cards.count == 1 {
                Text("La historia completa del cuervo queda en Perfil.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s4)
            } else {
            HStack(spacing: Space.s2) {
                ForEach(cards) { card in
                    // Plumas en vez de puntitos, como las listas de Hoy (paso 95l): la de la tarjeta actual, en tinta.
                    Feather(color: card.id == page ? Palette.ink : Palette.borderStrong)
                        .frame(width: card.id == page ? 22 : 14)
                        .rotationEffect(.degrees(-35))
                }
            }
            .frame(height: 22)
            .animation(.easeOut(duration: 0.2), value: page)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Tarjeta \(page + 1) de \(cards.count)"))
            .padding(.bottom, Space.s4)
            }

            Button(isLast ? "Entendido" : "Siguiente") {
                if isLast {
                    onClose(seen, false)
                } else {
                    withAnimation { page += 1 }
                }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .neuralBackground()
    }

    private func cardView(_ card: HowItWorksCard) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                // El dibujo se vuelve a armar cada vez que su tarjeta queda a la vista, así se anima cuando se ve.
                HowItWorksArt(card.scene)
                    .id(page == card.id)
                    .frame(maxWidth: .infinity, minHeight: 220)
                VStack(alignment: .leading, spacing: Space.s3) {
                    Text(card.title)
                        .lumbreDisplay(.title1)
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(card.text)
                        .font(.title3)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
        }
    }
}

/// El paso del onboarding, después de la bienvenida.
struct StoryStepView: View {
    @Environment(OnboardingModel.self) private var model

    var body: some View {
        HowItWorksPager(cards: model.isShort ? HowItWorksCard.short : HowItWorksCard.all) { seen, skipped in
            Analytics.track(.howItWorksClosed(context: "onboarding", cardsSeen: seen, skipped: skipped))
            model.complete(.story)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { Analytics.screen(OnboardingStep.story.screenName) }
    }
}

/// Desde Perfil: las mismas tarjetas en una hoja.
struct HowItWorksSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HowItWorksPager { seen, skipped in
            Analytics.track(.howItWorksClosed(context: "profile", cardsSeen: seen, skipped: skipped))
            dismiss()
        }
        .onAppear { Analytics.screen("how_it_works") }
    }
}

#if DEBUG
#Preview("Cómo funciona") {
    HowItWorksPager { _, _ in }
        .tint(Palette.ink)
}
#endif
