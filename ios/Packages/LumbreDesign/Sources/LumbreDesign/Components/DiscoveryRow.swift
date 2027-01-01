import SwiftUI

/// El átomo: un hallazgo, dibujado de una sola manera en toda la app (auditoría E1). La ramita a la izquierda, el
/// título y la idea en una oración, la categoría en versalitas a la derecha y una línea fina abajo, sin tarjeta.
/// `accessory` suma algo debajo de la idea (el principio, la fuente) sin cambiar la fila. Nunca muestra el texto crudo.
public struct DiscoveryRow<Accessory: View>: View {
    let title: String
    let thesis: String
    let category: String?
    let thesisLineLimit: Int?
    let accessory: Accessory

    /// `thesisLineLimit`: en las listas, 2; donde el hallazgo se lee entero (el detalle del gancho), `nil`.
    public init(title: String, thesis: String, category: String? = nil, thesisLineLimit: Int? = 2,
                @ViewBuilder accessory: () -> Accessory) {
        self.title = title
        self.thesis = thesis
        self.category = category
        self.thesisLineLimit = thesisLineLimit
        self.accessory = accessory()
    }

    public var body: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            Twig()
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                if !thesis.isEmpty {
                    Text(thesis)
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .multilineTextAlignment(.leading)
                        .lineLimit(thesisLineLimit)
                        .fixedSize(horizontal: false, vertical: thesisLineLimit == nil)
                }
                accessory
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let category, !category.isEmpty {
                Text(category)
                    .font(.caption2.weight(.medium))
                    .textCase(.uppercase)
                    .tracking(0.6)
                    .foregroundStyle(Palette.inkMuted)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, Space.s3)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: 1) }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

public extension DiscoveryRow where Accessory == EmptyView {
    init(title: String, thesis: String, category: String? = nil, thesisLineLimit: Int? = 2) {
        self.init(title: title, thesis: thesis, category: category, thesisLineLimit: thesisLineLimit) { EmptyView() }
    }
}

#Preview {
    VStack(spacing: 0) {
        DiscoveryRow(title: "Onda verde", thesis: "Si un semáforo se pone en verde, los siguientes también, a la velocidad justa.", category: "Urbanismo")
        DiscoveryRow(title: "Code review rápido", thesis: "Los PR chicos se aprueban antes y se rompen menos.", category: "Software", thesisLineLimit: nil) {
            Text(verbatim: "Principio: lo chico pasa.").font(.footnote).foregroundStyle(Palette.ink)
        }
    }
    .padding()
    .background(Palette.bg)
}
