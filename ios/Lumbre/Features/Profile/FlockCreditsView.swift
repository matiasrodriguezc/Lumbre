import LumbreCore
import LumbreDesign
import SwiftUI

/// Créditos (flag `first_flock`): la Primera bandada, quienes se anotaron antes del lanzamiento y quisieron su nombre
/// acá. Solo nombres, en orden de llegada (vista `founding_credits`); nunca emails. Se abre desde Perfil.
struct FlockCreditsView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @State private var credits: [FoundingCredit]?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                VStack(alignment: .leading, spacing: Space.s3) {
                    Text("Primera bandada")
                        .lumbreSectionTitle()
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    names
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s8)
        }
        .neuralBackground()
        .navigationTitle("Créditos")
        .navigationBarTitleDisplayMode(.large)
        .task { await load() }
        .onAppear {
            Analytics.screen("first_flock_credits")
            Analytics.track(.firstFlockCreditsOpened)
        }
    }

    /// Tres cuervos posados: la bandada. El único rosa de la pantalla es el ojo del del medio, sobre negro.
    private var header: some View {
        HStack(alignment: .top, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Antes de que Lumbre saliera a volar, estas personas ya estaban en la rama.")
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(appModel.isFoundingMember
                     ? "Vos sos una de ellas. Gracias por llegar temprano."
                     : "Se anotaron en la fila antes del lanzamiento y quisieron su nombre acá.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: -6) {
                CrowPose(headAngle: -8, eyeLit: false).frame(width: 30)
                CrowPose(eyeLit: true).frame(width: 44)
                CrowPose(headAngle: 6, eyeLit: false).frame(width: 34)
            }
            .accessibilityHidden(true)
        }
        .padding(.top, Space.s2)
    }

    @ViewBuilder
    private var names: some View {
        if let credits {
            if credits.isEmpty {
                Text("Los nombres llegan con la bandada: aparecen acá cuando entra a la app.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                          alignment: .leading, spacing: Space.s2) {
                    ForEach(credits) { credit in
                        Text(verbatim: credit.name)
                            .font(.callout)
                            .foregroundStyle(Palette.ink)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(credits.map(\.name).formatted(.list(type: .and))))
            }
        } else {
            CrowLoader(width: 44)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(Text("Cargando"))
        }
    }

    private func load() async {
        // Si falla (sin red, base sin migrar), queda el estado tranquilo: nunca un error por esto.
        credits = (try? await api.foundingCredits()) ?? []
    }
}
