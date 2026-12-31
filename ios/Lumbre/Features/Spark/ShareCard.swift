import LumbreCore
import LumbreDesign
import SwiftUI
import UniformTypeIdentifiers

/// El link de la tienda que va en el texto al compartir (auditoría G7). Una sola constante para toda la app.
enum StoreLinks {
    /// PENDIENTE: el id real de la App Store. El dominio propio todavía no está decidido (auditoría L6), así que va el
    /// link de la tienda con el mismo marcador que `docs/lanzamiento/email-waitlist.md` (`id[ID]`).
    static let appStoreID = "0000000000"

    /// Con `campaign`, el campaign token de App Store Connect (`ct`) para medir descargas por origen.
    static func appStore(campaign: String) -> URL {
        URL(string: "https://apps.apple.com/app/id\(appStoreID)?ct=\(campaign)")!
    }

    /// El texto que acompaña a la imagen: la pregunta y la invitación, con el link.
    static func shareMessage(campaign: String) -> String {
        String(localized: "¿Qué harías vos con esto? Hacé tu gancho en Lumbre: \(appStore(campaign: campaign).absoluteString)")
    }
}

/// Los formatos de la tarjeta (design/compartir). Historias es el de siempre; feed es la segunda opción.
enum ShareCardFormat: String, CaseIterable, Identifiable {
    /// 1080 × 1920, para historias de Instagram, TikTok y WhatsApp.
    case story
    /// 1080 × 1350, para publicaciones: sin interfaz encima, márgenes parejos.
    case feed

    var id: String { rawValue }

    var size: CGSize {
        switch self {
        case .story: CGSize(width: 1080, height: 1920)
        case .feed: CGSize(width: 1080, height: 1350)
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .story: "Para historias"
        case .feed: "Para publicaciones"
        }
    }
}

/// Tarjeta vertical para compartir: la red dormida arriba, las dos neuronas con la sinapsis encendida,
/// la idea y la firma, sobre el gris de marca. Fija en el tema gris, así sale igual con cualquier tema.
struct ShareCardView: View {
    let spark: Spark
    var format: ShareCardFormat = .story
    /// Con el cuervo (flag `share_card_crow`, auditoría G7): el gancho tallado en vez de la sinapsis, la pregunta
    /// "¿Qué harías vos con esto?" y "Hacé tu gancho" en la firma.
    var crow = FeatureFlag.shareCardCrow.isEnabled

    /// Las medidas que cambian entre formatos (px a escala 1, de design/compartir/tarjeta.html).
    private struct Metrics {
        let top, bottom, network, pairGap, synapse, synapseGap, title, titleGap, body: CGFloat
        let bodyLines: Int
        let signatureGap: CGFloat
        /// Cuánto aire puede quedar arriba de los hallazgos: lo que sobra del alto va abajo, antes de la firma.
        let leadSpace: CGFloat
    }

    private var metrics: Metrics {
        switch format {
        case .story:
            // Márgenes seguros de las historias: arriba y abajo la app de Instagram pone su interfaz.
            // La firma va lo más abajo que deja la barra de responder de Instagram (≈ 250 px).
            Metrics(top: 250, bottom: 280, network: 1000, pairGap: 40, synapse: 880, synapseGap: 96,
                    title: 104, titleGap: 48, body: 46, bodyLines: 7, signatureGap: 96, leadSpace: 90)
        case .feed:
            Metrics(top: 120, bottom: 112, network: 700, pairGap: 28, synapse: 760, synapseGap: 64,
                    title: 88, titleGap: 36, body: 40, bodyLines: 5, signatureGap: 72, leadSpace: 48)
        }
    }

    var body: some View {
        let m = metrics
        return content(m)
            .padding(.horizontal, 96)
            .padding(.top, m.top)
            .padding(.bottom, m.bottom)
            .frame(width: format.size.width, height: format.size.height, alignment: .topLeading)
            .background(alignment: .top) {
                ZStack(alignment: .top) {
                    Palette.gray
                    NeuralNetworkBackground(.tall)
                        .frame(height: m.network)
                        .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
                }
            }
            .environment(\.colorScheme, .light)
    }

    private func content(_ m: Metrics) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Los hallazgos arrancan arriba, con poco aire; lo que sobra del alto queda antes de la firma, que va abajo.
            Spacer(minLength: 0)
                .frame(maxHeight: m.leadSpace)
            HStack(alignment: .top, spacing: 48) {
                concept(spark.conceptA, alignment: .leading)
                concept(spark.conceptB, alignment: .trailing)
            }
            .padding(.bottom, m.pairGap)

            if crow {
                // El cuervo sobre la vara, mirando el gancho que talló; el rosa es el nudo, sobre negro.
                CrowCarving(t: nil, stays: true)
                    .frame(width: m.synapse * 0.86)
                    .frame(maxWidth: .infinity)
                    .padding(.top, m.pairGap)
                    .padding(.bottom, m.synapseGap)
            } else {
                Synapse(.lit)
                    .frame(width: m.synapse)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, m.synapseGap)
            }

            Text(spark.title)
                .font(Font(LumbreFont.uiDisplay(.sparkHero, size: m.title) as CTFont))
                .foregroundStyle(Palette.neuron)
                .lineSpacing(6)
                .lineLimit(4)
                .minimumScaleFactor(0.6)
                .padding(.bottom, m.titleGap)

            Text(spark.body)
                .font(.system(size: m.body, weight: .regular))
                .foregroundStyle(Palette.neuron.opacity(0.85))
                .lineSpacing(12)
                .lineLimit(crow ? max(m.bodyLines - 2, 3) : m.bodyLines)
                .minimumScaleFactor(0.7)

            if crow {
                Text("¿Qué harías vos con esto?")
                    .font(Font(LumbreFont.uiDisplay(.title1, size: m.body * 1.25) as CTFont))
                    .foregroundStyle(Palette.neuron)
                    .padding(.top, m.titleGap)
            }

            Spacer(minLength: m.signatureGap)

            HStack(alignment: .center, spacing: 24) {
                LumbreMark().frame(width: 96)
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(verbatim: "Lumbre")
                        .font(Font(LumbreFont.uiDisplay(.title1, size: 72) as CTFont))
                        .foregroundStyle(Palette.neuron)
                    // Con el cuervo, el rosa es el nudo del gancho: el punto va en tinta.
                    Circle()
                        .fill(crow ? Palette.neuron : Palette.spark)
                        .frame(width: 18, height: 18)
                }
                Spacer(minLength: 0)
                Text(crow ? "Hacé tu gancho" : "Donde tus ideas hacen gancho")
                    .font(.system(size: crow ? 38 : 32, weight: crow ? .semibold : .medium))
                    .foregroundStyle(Palette.neuron.opacity(crow ? 1 : 0.65))
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private func concept(_ concept: Concept, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 12) {
            Text(concept.categoryName)
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Palette.neuron.opacity(0.65))
                // Una categoría larga no empuja el título de su neurona ni desalinea las dos columnas.
                .lineLimit(1)
            Text(concept.title)
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(Palette.neuron)
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }

    /// PNG del tamaño del formato (1080 × 1920 o 1080 × 1350).
    @MainActor
    static func render(_ spark: Spark, format: ShareCardFormat = .story) -> UIImage? {
        let renderer = ImageRenderer(content: ShareCardView(spark: spark, format: format))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(format.size)
        return renderer.uiImage
    }
}

/// La imagen para la hoja de compartir. Cuenta `spark_shared` cuando el destino la pide.
struct ShareCardImage: Transferable {
    let png: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { image in
            Analytics.track(.sparkShared(activityType: nil))
            return image.png
        }
        .suggestedFileName(String(localized: "Lumbre-gancho.png"))
    }
}

/// Vista previa de la tarjeta antes de compartirla.
struct ShareCardSheet: View {
    let spark: Spark

    @Environment(\.dismiss) private var dismiss
    @State private var format: ShareCardFormat = .story
    @State private var image: UIImage?
    @State private var png: Data?
    @State private var renderFailed = false

    var body: some View {
        NavigationStack {
            VStack(spacing: Space.s5) {
                Picker("Formato", selection: $format) {
                    ForEach(ShareCardFormat.allCases) { format in
                        Text(format.label).tag(format)
                    }
                }
                .pickerStyle(.segmented)
                // La vista previa es la misma vista que se renderiza, achicada para que entre.
                GeometryReader { proxy in
                    let size = format.size
                    let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
                    ShareCardView(spark: spark, format: format)
                        .scaleEffect(scale)
                        .frame(width: size.width * scale, height: size.height * scale)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
                        .accessibilityHidden(true)
                        // VoiceOver la lee como una imagen. El elemento va encima y no en la tarjeta achicada: con
                        // `scaleEffect`, el recuadro del foco quedaba del tamaño real y corrido hacia arriba.
                        .overlay {
                            Color.clear
                                .accessibilityElement()
                                .accessibilityLabel(Text(spark.accessibilitySummary))
                                .accessibilityAddTraits(.isImage)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if let png, let image {
                    ShareLink(
                        item: ShareCardImage(png: png),
                        message: FeatureFlag.shareCardCrow.isEnabled ? Text(StoreLinks.shareMessage(campaign: "share_card")) : nil,
                        preview: SharePreview(spark.title, image: Image(uiImage: image))
                    ) {
                        Label { Text("Compartir imagen") } icon: { BrandIcon(.pass) }
                    }
                    .buttonStyle(.lumbre(.primary, fullWidth: true))
                } else if renderFailed {
                    ActionNotice(text: "No pudimos armar la imagen. Probá de nuevo.", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                } else {
                    CrowLoader(width: 48)
                        .frame(minHeight: 48)
                }
            }
            .padding(Space.s4)
            .background(Palette.surface)
            .navigationTitle("Tarjeta para compartir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                .withoutGlass()
            }
            .onAppear { Analytics.screen("share_card") }
            .task(id: format) {
                // Cada formato se arma de nuevo; mientras tanto no se puede compartir el anterior.
                image = nil
                png = nil
                renderFailed = false
                guard let rendered = ShareCardView.render(spark, format: format) else {
                    renderFailed = true
                    return
                }
                image = rendered
                png = rendered.pngData()
                Analytics.track(.shareCardCreated(mode: spark.mode, format: format.rawValue))
            }
        }
        .presentationDetents([.large])
    }
}

#if DEBUG
#Preview("Tarjeta") {
    ShareCardView(spark: MockData.todaySpark)
        .scaleEffect(0.3)
        .frame(width: 324, height: 576)
}

#Preview("Sheet") {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            ShareCardSheet(spark: MockData.recentSparks[0])
        }
}

#Preview("Tarjeta feed") {
    ShareCardView(spark: MockData.todaySpark, format: .feed)
        .scaleEffect(0.3)
        .frame(width: 324, height: 405)
}
#endif
