import SwiftUI

/// Uno de los dos conceptos que chocan en una chispa.
public struct SparkSide: Sendable {
    public let category: String
    public let categorySymbol: String
    public let title: String

    public init(category: String, categorySymbol: String, title: String) {
        self.category = category
        self.categorySymbol = categorySymbol
        self.title = title
    }
}

/// La chispa del día, sin tarjeta: los nombres de los dos hallazgos arriba, la horquilla, y la idea con sus acciones.
public struct SparkCard<Actions: View>: View {
    let a: SparkSide
    let b: SparkSide
    let title: String
    let explanation: String
    let actions: Actions

    public init(a: SparkSide, b: SparkSide, title: String, explanation: String, @ViewBuilder actions: () -> Actions) {
        self.a = a
        self.b = b
        self.title = title
        self.explanation = explanation
        self.actions = actions()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            SparkPairHeader(a: a, b: b)
            Synapse(.lit)
                .frame(maxWidth: 320)
                .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(title)
                    .lumbreDisplay(.sparkHero)
                    .foregroundStyle(Palette.ink)
                    // Sin esto, un título largo (en inglés, sobre todo) se corta con "…" en vez de pasar a dos líneas.
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(explanation)
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            actions
        }
        .padding(.vertical, Space.s2)
    }
}

/// Los nombres de las dos neuronas de una chispa, a los costados: dominio arriba, título abajo.
public struct SparkPairHeader: View {
    let a: SparkSide
    let b: SparkSide
    let enter: Double
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// `enter` es la entrada del reveal (0 → 1): cada nombre llega desde su costado, ∓16 pt, con su neurona.
    public init(a: SparkSide, b: SparkSide, enter: Double = 1) {
        self.a = a
        self.b = b
        self.enter = enter
    }

    public var body: some View {
        // Con tamaños de accesibilidad, una debajo de la otra: en dos columnas los títulos se cortan por sílabas.
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.s3) {
                label(a, alignment: .leading, from: -1)
                label(b, alignment: .leading, from: 1)
            }
            .accessibilityElement(children: .combine)
        } else {
            HStack(alignment: .top, spacing: Space.s4) {
                label(a, alignment: .leading, from: -1)
                label(b, alignment: .trailing, from: 1)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func label(_ side: SparkSide, alignment: HorizontalAlignment, from direction: CGFloat) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Label(side.category, systemImage: side.categorySymbol)
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .labelStyle(.titleOnly)
            Text(side.title)
                .font(.headline)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
        .offset(x: direction * 16 * (1 - enter))
        .opacity(enter)
    }
}
