import LumbreCore
import LumbreDesign
import SwiftUI

/// Fila de una chispa en las listas (Hoy, proyectos).
struct SparkRow: View {
    let spark: Spark
    /// Dentro de un proyecto no repite dónde está guardada: muestra la fecha.
    var showsProject = true

    /// Un nodo de la rama: el gancho por hacer es la cabeza del cuervo, sin el rosa; los hechos, plumas (grises si no sirvieron).
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(spark.isPending ? String(localized: "Gancho por hacer") : spark.title)
                .font(.headline)
                .foregroundStyle(spark.status == .discarded ? Palette.inkMuted : Palette.ink)
                .multilineTextAlignment(.leading)
            subtitle
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
        }
        .padding(.vertical, Space.s2)
        .axonRow(spacing: 0) {
            if spark.isPending {
                // La cabeza despierta, con el ojo calado: el rosa de Hoy es el del cuervo grande (auditoría E15).
                CrowCounter(isAwake: true, eyeLit: false)
            } else {
                // Paso 95i: cada gancho de la lista es una pluma; la que no sirvió queda gris.
                Feather(color: spark.status == .discarded ? Palette.borderStrong : Palette.ink)
                    .frame(width: 30)
                    .rotationEffect(.degrees(-62))
                    .background(Circle().fill(Palette.bg).frame(width: 14, height: 14))
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var subtitle: some View {
        Group {
            if showsProject || spark.status != .saved {
                spark.statusLine
            } else {
                Text(spark.scheduledFor ?? spark.createdAt, format: .relative(presentation: .named))
            }
        }
    }
}
