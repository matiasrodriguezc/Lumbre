import LumbreCore
import LumbreDesign
import SwiftUI

// Prueba del planificador en free (paso 103, flag `free_planner_trial`): un hilo de unos 10 mensajes, una sola vez.
// El relato sale del cuervo de Nueva Caledonia, que prueba una ramita antes de quedarse con ella como herramienta.

/// El cuervo de la marca, curioso: ladea la cabeza una vez al aparecer, como cuando algo le llama la atención.
/// Con "Reducir movimiento" queda quieto.
struct CuriousCrow: View {
    var size: CGFloat = 44
    var showsEye = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tilted = false

    var body: some View {
        LumbreMark(showsEye: showsEye)
            .frame(width: size)
            .rotationEffect(.degrees(tilted ? -9 : 0), anchor: .bottom)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.35).delay(0.25)) { tilted = true }
                withAnimation(.easeInOut(duration: 0.45).delay(0.9)) { tilted = false }
            }
    }
}

/// Aviso antes de usar la prueba: qué es, cuánto dura y que queda atada a esta chispa.
struct PlannerTrialNotice: View {
    let total: Int

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            CuriousCrow(size: 40)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Una prueba, una chispa")
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
                Text("El cuervo de Nueva Caledonia prueba una ramita antes de hacerla herramienta. Acá tenés \(total) mensajes para llevar esta chispa a un plan, una sola vez.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Text("La prueba queda con la primera chispa que planifiques.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(Palette.border))
        .accessibilityElement(children: .combine)
        .onAppear { Analytics.track(.plannerTrialNoticeShown) }
    }
}

/// Cierre de la prueba: reemplaza al composer cuando no quedan mensajes.
struct PlannerTrialEnd: View {
    let onPro: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .center, spacing: Space.s3) {
                CuriousCrow(size: 32)
                Text("Hasta acá llegó la prueba")
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
            }
            Text("La herramienta ya tiene forma. Con Lumbre Pro seguís con esta chispa y con todas las que vengan.")
                .font(.callout)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            Button("Ver Lumbre Pro", action: onPro)
                .buttonStyle(.lumbre(.pro, fullWidth: true))
        }
        .padding(Space.s4)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(Palette.border))
    }
}

/// La prueba ya se usó con otra chispa: el segundo hilo es el momento de ofrecer Pro.
struct PlannerTrialUsedState: View {
    let trial: PlannerTrial
    let onPro: () -> Void

    var body: some View {
        ContentUnavailableView {
            VStack(spacing: Space.s3) {
                CuriousCrow(size: 56)
                Text("Ya usaste tu prueba")
            }
        } description: {
            if let title = trial.sparkTitle {
                Text("La usaste con «\(title)». Para planificar esta chispa y las que vengan, pasate a Lumbre Pro.")
            } else {
                Text("Para planificar esta chispa y las que vengan, pasate a Lumbre Pro.")
            }
        } actions: {
            Button("Ver Lumbre Pro", action: onPro)
                .buttonStyle(.lumbre(.pro))
            if let sparkID = trial.sparkID, let title = trial.sparkTitle {
                NavigationLink(value: SparkRoute.planner(sparkID, entry: "planner_trial")) {
                    Text("Volver a «\(title)»")
                }
                .buttonStyle(.lumbre(.secondary))
            }
        }
    }
}
