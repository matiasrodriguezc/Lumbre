import LumbreCore
import LumbreDesign
import SwiftUI

/// "Lo hice" para compartir (auditoría G9, flag `done_share`): después de "¡Picó!", una tarjeta para mandarle a una
/// persona. El mismo sistema que la tarjeta del gancho: gris de marca, el cuervo, Fraunces y la firma con "Hacé tu
/// gancho". El único rosa es el ojo del cuervo, sobre negro; el punto del wordmark va en tinta.
struct DoneCardView: View {
    let sparkTitle: String
    var format: ShareCardFormat = .story

    private var isStory: Bool { format == .story }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Lo de arriba y la firma reparten el aire: el bloque queda centrado.
            Spacer(minLength: isStory ? 40 : 20)
            // El cuervo parado sobre el gancho que sacó del tronco (Bluff et al. 2010; Klump et al. 2015).
            ZStack(alignment: .bottom) {
                HookGlyph()
                    .foregroundStyle(Palette.neuron)
                    .frame(width: isStory ? 560 : 460)
                    .offset(y: isStory ? 26 : 22)
                CrowPose(headAngle: -11)
                    .frame(width: isStory ? 260 : 210)
                    .offset(x: isStory ? -70 : -56, y: isStory ? -30 : -24)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, isStory ? 120 : 72)

            Text("¡Picó!")
                .font(Font(LumbreFont.uiDisplay(.sparkHero, size: isStory ? 150 : 120) as CTFont))
                .foregroundStyle(Palette.neuron)
                .padding(.bottom, isStory ? 40 : 28)
            Text("Hice algo con esta idea:")
                .font(.system(size: isStory ? 46 : 40, weight: .regular))
                .foregroundStyle(Palette.neuron.opacity(0.85))
                .padding(.bottom, 16)
            Text(sparkTitle)
                .font(Font(LumbreFont.uiDisplay(.title1, size: isStory ? 84 : 72) as CTFont))
                .foregroundStyle(Palette.neuron)
                .lineSpacing(6)
                .lineLimit(4)
                .minimumScaleFactor(0.6)

            Spacer(minLength: isStory ? 96 : 64)

            HStack(alignment: .center, spacing: 24) {
                LumbreMark().frame(width: 96)
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(verbatim: "Lumbre")
                        .font(Font(LumbreFont.uiDisplay(.title1, size: 72) as CTFont))
                        .foregroundStyle(Palette.neuron)
                    Circle()
                        .fill(Palette.neuron)
                        .frame(width: 18, height: 18)
                }
                Spacer(minLength: 0)
                Text("Hacé tu gancho")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(Palette.neuron)
                    .multilineTextAlignment(.trailing)
            }
        }
        .padding(.horizontal, 96)
        .padding(.top, isStory ? 250 : 120)
        .padding(.bottom, isStory ? 280 : 112)
        .frame(width: format.size.width, height: format.size.height, alignment: .topLeading)
        .background(alignment: .top) {
            ZStack(alignment: .top) {
                Palette.gray
                NeuralNetworkBackground(.tall)
                    .frame(height: isStory ? 1000 : 700)
                    .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
            }
        }
        .environment(\.colorScheme, .light)
    }

    @MainActor
    static func render(_ sparkTitle: String, format: ShareCardFormat) -> UIImage? {
        let renderer = ImageRenderer(content: DoneCardView(sparkTitle: sparkTitle, format: format))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(format.size)
        return renderer.uiImage
    }
}

/// Debajo de "¡Picó!": abre la tarjeta para contárselo a alguien. No aparece con el flag apagado.
struct DoneShareButton: View {
    let sparkTitle: String
    @State private var isShowing = false

    var body: some View {
        if FeatureFlag.doneShare.isEnabled {
            Button {
                isShowing = true
            } label: {
                Label { Text("Contáselo a alguien") } icon: { BrandIcon(.pass) }
            }
            .buttonStyle(.lumbre(.secondary, fullWidth: true))
            .sheet(isPresented: $isShowing) { DoneShareSheet(sparkTitle: sparkTitle) }
        }
    }
}

/// Vista previa de la tarjeta de "¡Picó!" y la hoja de compartir, con el link de la tienda en el texto.
struct DoneShareSheet: View {
    let sparkTitle: String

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
                GeometryReader { proxy in
                    let size = format.size
                    let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
                    DoneCardView(sparkTitle: sparkTitle, format: format)
                        .scaleEffect(scale)
                        .frame(width: size.width * scale, height: size.height * scale)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
                        .accessibilityHidden(true)
                        .overlay {
                            Color.clear
                                .accessibilityElement()
                                .accessibilityLabel(Text("¡Picó! Hice algo con esta idea: \(sparkTitle)"))
                                .accessibilityAddTraits(.isImage)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if let png, let image {
                    ShareLink(
                        item: ShareCardImage(png: png),
                        message: Text(doneMessage),
                        preview: SharePreview(sparkTitle, image: Image(uiImage: image))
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
            .navigationTitle("Contáselo a alguien")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                .withoutGlass()
            }
            .onAppear { Analytics.screen("done_card") }
            .task(id: format) {
                image = nil
                png = nil
                renderFailed = false
                guard let rendered = DoneCardView.render(sparkTitle, format: format) else {
                    renderFailed = true
                    return
                }
                image = rendered
                png = rendered.pngData()
                Analytics.track(.doneCardCreated(format: format.rawValue))
            }
        }
        .presentationDetents([.large])
    }

    private var doneMessage: String {
        String(localized: "Hice algo con una idea que me dio Lumbre. Hacé tu gancho: \(StoreLinks.appStore(campaign: "done_card").absoluteString)")
    }
}

#if DEBUG
#Preview("¡Picó!") {
    DoneCardView(sparkTitle: "Podcast × ruinas")
        .scaleEffect(0.3)
        .frame(width: 324, height: 576)
}
#endif
