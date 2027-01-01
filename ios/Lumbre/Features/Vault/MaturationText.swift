import LumbreCore
import LumbreDesign
import SwiftUI

/// El tiempo como ingrediente (flag `time_ingredient`): cuánto maduró un hallazgo, dicho tal cual.
enum MaturationText {
    /// "Guardado hace 14 meses": en la fila de la Colección.
    static func row(_ age: Maturation.Age) -> Text {
        switch age {
        case .months(let n): Text("Guardado hace \(n) meses")
        case .years(let n): Text("Guardado hace \(n) años")
        }
    }

    /// "Hace 14 meses que madura en tu colección.": en el detalle del hallazgo.
    static func detail(_ age: Maturation.Age) -> Text {
        switch age {
        case .months(let n): Text("Hace \(n) meses que madura en tu colección.")
        case .years(let n): Text("Hace \(n) años que madura en tu colección.")
        }
    }

    /// "Esta ramita esperó 14 meses en tu colección.": en "Cómo se talló", cuando el gancho cruzó una vieja con una nueva.
    static func waited(_ age: Maturation.Age) -> Text {
        switch age {
        case .months(let n): Text("Esta ramita esperó \(n) meses en tu colección.")
        case .years(let n): Text("Esta ramita esperó \(n) años en tu colección.")
        }
    }
}

/// Debajo de la idea, en la fila de la Colección: solo si el hallazgo tiene más de unos tres meses.
struct MaturationLine: View {
    let createdAt: Date

    var body: some View {
        if FeatureFlag.timeIngredient.isEnabled, let age = Maturation.rowAge(of: createdAt) {
            MaturationText.row(age)
                .font(.caption2)
                .foregroundStyle(Palette.inkMuted)
                .padding(.top, 2)
        }
    }
}

extension DiscoveryRow where Accessory == MaturationLine {
    /// La fila de la Colección, con cuánto lleva madurando si ya pasó un rato (flag `time_ingredient`).
    init(maturing concept: Concept, thesisLineLimit: Int? = 2) {
        self.init(title: concept.title, thesis: concept.thesis, category: concept.category?.name,
                  thesisLineLimit: thesisLineLimit) { MaturationLine(createdAt: concept.createdAt) }
    }
}
