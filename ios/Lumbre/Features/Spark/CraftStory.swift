import LumbreCore
import LumbreDesign
import SwiftUI

/// "Cómo se talló" (flag `craft_story`): el oficio detrás del gancho, como las marcas que muestran el taller. Las dos
/// ramitas (una es la vara, la otra el gancho; Hunt y Gray 2004, Klump et al. 2015), lo que tomó de cada hallazgo, qué
/// tan lejos estaban y una línea del cuervo: la idea sale de lo que guardó la persona. Sin rosa: el rosa de la
/// pantalla es el nudo del gancho de arriba.
struct CraftStorySection: View {
    let spark: Spark

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Cómo se talló")
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            // Sin otro dibujo del gancho: ya está arriba, en la tarjeta. Acá van las dos ramitas de las que salió.
            VStack(spacing: 0) {
                SparkConceptRow(concept: spark.conceptA, principleLabel: "Lo que tomó")
                SparkConceptRow(concept: spark.conceptB, principleLabel: "Lo que tomó")
            }
            if let distance = SparkCraft.distance(percentile: spark.distancePercentile) {
                CraftDistance(distance: distance, percentile: spark.distancePercentile ?? 0)
                    .padding(.top, Space.s2)
            }
            if FeatureFlag.timeIngredient.isEnabled, let waited = Maturation.waited(spark) {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("El tiempo")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.inkMuted)
                    CraftWaited(concept: waited.concept, age: waited.age)
                }
                .padding(.top, Space.s2)
            }
            CraftCrowLine()
                .padding(.top, Space.s2)
        }
        .onAppear { Analytics.track(.craftOpened(context: "detail")) }
    }
}

/// En el reveal, sin ensuciarlo: un pliegue callado debajo del cuerpo. Cerrado, es una línea; abierto, lo que tomó de
/// cada hallazgo, la distancia y la línea del cuervo, en texto (el cuervo ya está arriba, tallando).
struct CraftStoryFold: View {
    let spark: Spark

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOpen = false

    private var waited: (concept: Concept, age: Maturation.Age)? {
        FeatureFlag.timeIngredient.isEnabled ? Maturation.waited(spark) : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Button {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { isOpen.toggle() }
                if isOpen { Analytics.track(.craftOpened(context: "reveal")) }
            } label: {
                HStack(spacing: Space.s1) {
                    Text("Cómo se talló")
                        .font(.footnote.weight(.semibold))
                    BrandIcon(.down, scale: 0.7)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(Palette.inkMuted)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? Text("Abierto") : Text("Cerrado"))
            .accessibilityHint(Text("Muestra de dónde salió el gancho"))

            if isOpen {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ForEach([spark.conceptA, spark.conceptB]) { concept in
                        HStack(alignment: .top, spacing: Space.s2) {
                            Twig()
                                .frame(width: 18)
                                .padding(.top, 1)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(concept.title)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Palette.ink)
                                if let principle = SparkCraft.principle(of: concept) {
                                    Text(principle)
                                        .font(.footnote)
                                        .foregroundStyle(Palette.inkMuted)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                // El tiempo como ingrediente: en la ramita que esperó, sin repetir su nombre.
                                if let waited, waited.concept.id == concept.id {
                                    MaturationText.waited(waited.age)
                                        .font(.footnote)
                                        .foregroundStyle(Palette.ink)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if let distance = SparkCraft.distance(percentile: spark.distancePercentile) {
                        CraftDistance.sentence(distance)
                            .font(.footnote)
                            .foregroundStyle(Palette.inkMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(CraftCrowLine.line)
                        .font(.footnote)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity)
            }
        }
    }
}

/// Qué tan lejos estaban: dos ramitas sobre el suelo, separadas según el percentil del par, y la frase.
struct CraftDistance: View {
    let distance: SparkCraft.Distance
    let percentile: Int

    static func sentence(_ distance: SparkCraft.Distance) -> Text {
        switch distance {
        case .closest: Text("De los pares más cercanos de tu colección.")
        case .farthest: Text("De los pares más lejanos de tu colección.")
        case .tenths(let n): Text("Más lejos que \(n) de cada 10 pares de tu colección.")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Qué tan lejos estaban")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.inkMuted)
            GeometryReader { proxy in
                let twig: CGFloat = 40
                let room = max(proxy.size.width - twig, 0)
                // Nunca pegadas: aun los más cercanos son dos ramitas.
                let offset = max(CGFloat(percentile) / 100, 0.08) * room
                ZStack(alignment: .bottomLeading) {
                    Capsule()
                        .fill(Palette.border)
                        .frame(height: 2)
                    // Acostadas en el suelo (la ramita de la marca va a 38° en su dibujo), apenas giradas.
                    Twig()
                        .frame(width: twig)
                        .rotationEffect(.degrees(22))
                        .offset(y: twig * 0.3)
                    Twig()
                        .frame(width: twig)
                        .rotationEffect(.degrees(58))
                        .offset(x: offset, y: twig * 0.3)
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottomLeading)
            }
            .frame(height: 34)
            HStack {
                Text("Cerca")
                Spacer()
                Text("Lejos")
            }
            .font(.caption2.weight(.medium))
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(Palette.inkMuted)
            Self.sentence(distance)
                .font(.footnote)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Qué tan lejos estaban"))
        .accessibilityValue(Self.sentence(distance))
    }
}

/// El tiempo como ingrediente (flag `time_ingredient`): el gancho cruzó un hallazgo viejo con uno reciente. Lo dice el
/// cuervo, que guarda herramientas y vuelve a ellas: la ramita esperó y ahora sirvió.
struct CraftWaited: View {
    let concept: Concept
    let age: Maturation.Age

    var body: some View {
        HStack(alignment: .top, spacing: Space.s2) {
            Twig()
                .frame(width: 18)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(concept.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                MaturationText.waited(age)
                    .font(.footnote)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// La línea del cuervo, en primera persona y corta: él junta y talla; la idea es de lo que guardaste.
struct CraftCrowLine: View {
    static let line: LocalizedStringKey = "Yo solo junté las ramitas y tallé el nudo. La idea sale de lo que guardaste vos."

    var body: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            // El ojo en tinta: el rosa de la pantalla es el nudo del gancho.
            CrowPose(eyeLit: false)
                .frame(width: 44)
                .accessibilityHidden(true)
            Text(Self.line)
                .font(.footnote)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Cómo se talló") {
    ScrollView {
        CraftStorySection(spark: MockData.todaySpark)
            .padding()
    }
    .background(Palette.bg)
    .environment(AppModel())
}
#endif
