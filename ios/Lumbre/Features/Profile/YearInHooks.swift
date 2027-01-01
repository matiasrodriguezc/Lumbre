import LumbreCore
import LumbreDesign
import SwiftUI
import UniformTypeIdentifiers

/// Los dos formatos de la pieza: la historia (PNG) y la lámina para imprimir (PDF A4, vectorial).
enum YearPosterFormat: String, CaseIterable, Identifiable {
    /// 1080 × 1920, para historias.
    case story
    /// A4 vertical. Se diseña a 150 ppp (1240 × 1754) y se exporta como PDF, que no pierde definición al imprimir.
    case print

    var id: String { rawValue }

    var size: CGSize {
        switch self {
        case .story: CGSize(width: 1080, height: 1920)
        case .print: CGSize(width: 1240, height: 1754)
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .story: "Para historias"
        case .print: "Para imprimir"
        }
    }

    /// A4 en puntos PDF.
    static let a4 = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
}

/// Tu año en ganchos (flag `year_in_hooks`): la pieza grande. El cuervo tallando el gancho de tapa, el año en números
/// de Fraunces y hasta seis ganchos. Fija en el tema gris; el único rosa es el nudo del gancho, sobre negro.
struct YearPosterView: View {
    let data: YearInHooks
    var format: YearPosterFormat = .story

    private struct Metrics {
        let side, top, bottom, kicker, year, crow, number, title, meta, rowPadding, mark, wordmark, closing, link: CGFloat
        let titleLines, bodyLines: Int
    }

    private var metrics: Metrics {
        switch format {
        case .story:
            // Márgenes seguros de las historias, un poco más justos que la tarjeta del gancho: acá entran seis.
            Metrics(side: 96, top: 200, bottom: 230, kicker: 30, year: 230, crow: 500, number: 36, title: 48, meta: 27,
                    rowPadding: 20, mark: 72, wordmark: 60, closing: 34, link: 22, titleLines: 1, bodyLines: 1)
        case .print:
            Metrics(side: 120, top: 130, bottom: 120, kicker: 30, year: 250, crow: 540, number: 36, title: 48, meta: 27,
                    rowPadding: 20, mark: 72, wordmark: 60, closing: 34, link: 22, titleLines: 1, bodyLines: 1)
        }
    }

    var body: some View {
        let m = metrics
        VStack(alignment: .leading, spacing: 0) {
            Text("Tu año en ganchos")
                .font(.system(size: m.kicker, weight: .semibold))
                .textCase(.uppercase)
                .tracking(5)
                .foregroundStyle(Palette.neuron.opacity(0.65))
            Text(verbatim: String(data.year))
                .font(Font(LumbreFont.uiDisplay(.counter, size: m.year) as CTFont))
                .foregroundStyle(Palette.neuron)
                .lineLimit(1)
                .padding(.top, -m.year * 0.06)
            // La tapa: el cuervo parado sobre la vara, mirando el gancho que talló.
            CrowCarving(t: nil, stays: true)
                .frame(width: m.crow, height: m.crow / 3)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.top, -m.year * 0.1)
            Spacer(minLength: m.rowPadding)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(data.hooks.enumerated()), id: \.element.id) { offset, hook in
                    row(hook, number: offset + 1, m)
                }
            }
            Spacer(minLength: m.rowPadding * 2)
            footer(m)
        }
        .padding(.horizontal, m.side)
        .padding(.top, m.top)
        .padding(.bottom, m.bottom)
        .frame(width: format.size.width, height: format.size.height, alignment: .topLeading)
        .background(Palette.gray)
        .environment(\.colorScheme, .light)
    }

    private func row(_ hook: YearHook, number: Int, _ m: Metrics) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: m.number * 0.8) {
            Text(verbatim: String(format: "%02d", number))
                .font(Font(LumbreFont.uiDisplay(.title1, size: m.number) as CTFont))
                .foregroundStyle(Palette.neuron.opacity(0.45))
                .monospacedDigit()
            VStack(alignment: .leading, spacing: 8) {
                Text(hook.title)
                    .font(Font(LumbreFont.uiDisplay(.title1, size: m.title) as CTFont))
                    .foregroundStyle(Palette.neuron)
                    .lineLimit(m.titleLines)
                    .minimumScaleFactor(0.6)
                idea(hook, m)
                    .font(.system(size: m.meta, weight: .regular))
                    .lineLimit(m.bodyLines)
                    .lineSpacing(4)
            }
        }
        .padding(.vertical, m.rowPadding)
        // Las filas no se achican para entrar: el aire lo ceden los espacios de arriba.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) {
            Rectangle().fill(Palette.neuron.opacity(0.14)).frame(height: 2)
        }
    }

    /// La idea, y si picó, dicho antes.
    private func idea(_ hook: YearHook, _ m: Metrics) -> Text {
        let body = Text(verbatim: hook.body).foregroundColor(Palette.neuron.opacity(0.65))
        guard hook.reason == .picked else { return body }
        return Text("¡Picó!").font(.system(size: m.meta, weight: .semibold)).foregroundColor(Palette.neuron)
            + Text(verbatim: "  ") + body
    }

    private func footer(_ m: Metrics) -> some View {
        HStack(alignment: .center, spacing: 22) {
            LumbreMark().frame(width: m.mark)
            HStack(alignment: .lastTextBaseline, spacing: 5) {
                Text(verbatim: "Lumbre")
                    .font(Font(LumbreFont.uiDisplay(.title1, size: m.wordmark) as CTFont))
                    .foregroundStyle(Palette.neuron)
                // El rosa es el nudo del gancho: el punto va en tinta.
                Circle()
                    .fill(Palette.neuron)
                    .frame(width: 15, height: 15)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6) {
                Text("Hacé tu gancho")
                    .font(.system(size: m.closing, weight: .semibold))
                    .foregroundStyle(Palette.neuron)
                Text(verbatim: YearPoster.displayLink)
                    .font(.system(size: m.link, weight: .regular))
                    .foregroundStyle(Palette.neuron.opacity(0.65))
                    .lineLimit(1)
            }
        }
    }
}

/// Cómo se arma y se comparte la pieza.
enum YearPoster {
    static let campaign = "year_in_hooks"

    /// El link de la tienda sin el `https://` ni la campaña: para leerlo en papel.
    static var displayLink: String {
        let url = StoreLinks.appStore(campaign: campaign)
        return (url.host() ?? "") + url.path()
    }

    static var shareMessage: String {
        String(localized: "Mi año en ganchos. Hacé tu gancho en Lumbre: \(StoreLinks.appStore(campaign: campaign).absoluteString)")
    }

    /// PNG de 1080 × 1920.
    @MainActor
    static func renderImage(_ data: YearInHooks, format: YearPosterFormat) -> UIImage? {
        let renderer = ImageRenderer(content: YearPosterView(data: data, format: format))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(format.size)
        return renderer.uiImage
    }

    /// PDF A4 vectorial: la misma vista, llevada a la hoja. El texto queda como texto y el cuervo como trazo.
    @MainActor
    static func renderPDF(_ data: YearInHooks) -> URL? {
        let url = FileManager.default.temporaryDirectory
            .appending(path: ["lumbre", String(data.year)].joined(separator: "-"))
            .appendingPathExtension("pdf")
        let renderer = ImageRenderer(content: YearPosterView(data: data, format: .print))
        renderer.proposedSize = ProposedViewSize(YearPosterFormat.print.size)
        var ok = false
        renderer.render { size, draw in
            var box = YearPosterFormat.a4
            guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            context.beginPDFPage(nil)
            context.scaleBy(x: box.width / size.width, y: box.height / size.height)
            draw(context)
            context.endPDFPage()
            context.closePDF()
            ok = true
        }
        return ok ? url : nil
    }
}

/// La historia para la hoja de compartir.
struct YearPosterImage: Transferable {
    let png: Data
    let hooks: Int

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { image in
            Analytics.track(.yearInHooksShared(format: YearPosterFormat.story.rawValue, hooks: image.hooks))
            return image.png
        }
        .suggestedFileName(String(localized: "Lumbre-tu-año.png"))
    }
}

/// La lámina en PDF para la hoja de compartir (imprimir, guardar en Archivos, mandar).
struct YearPosterPDF: Transferable {
    let url: URL
    let hooks: Int

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { file in
            Analytics.track(.yearInHooksShared(format: YearPosterFormat.print.rawValue, hooks: file.hooks))
            return SentTransferredFile(file.url)
        }
    }
}

/// La hoja: la pieza achicada, el formato y Compartir. Con menos de tres ganchos guardados, el cuervo espera.
struct YearInHooksSheet: View {
    /// `profile` o `today`.
    let entry: String

    @Environment(\.api) private var api
    @Environment(\.dismiss) private var dismiss
    @State private var data: YearInHooks?
    @State private var loadError: Error?
    @State private var format: YearPosterFormat = .story
    @State private var image: UIImage?
    @State private var png: Data?
    @State private var pdf: URL?
    @State private var renderFailed = false

    private let year = YearInHooks.year(for: .now)

    var body: some View {
        NavigationStack {
            Group {
                if let data {
                    if data.hasEnough {
                        poster(data)
                    } else {
                        YearInHooksWaiting(year: data.year)
                    }
                } else if let loadError {
                    LoadErrorView(error: loadError) { Task { await load() } }
                } else {
                    CrowLoader(width: 56)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityLabel(Text("Cargando"))
                }
            }
            .padding(Space.s4)
            .background(Palette.surface)
            .navigationTitle("Tu año en ganchos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                SheetCloseToolbarItem { dismiss() }
            }
            .task { await load() }
            .task(id: renderKey) { render() }
            .onAppear {
                Analytics.screen("year_in_hooks")
                Analytics.track(.yearInHooksOpened(entry: entry))
            }
        }
        .presentationDetents([.large])
    }

    private var renderKey: String { "\(format.rawValue)-\(data?.hooks.count ?? -1)" }

    private func poster(_ data: YearInHooks) -> some View {
        VStack(spacing: Space.s5) {
            Picker("Formato", selection: $format) {
                ForEach(YearPosterFormat.allCases) { format in
                    Text(format.label).tag(format)
                }
            }
            .pickerStyle(.segmented)
            // La vista previa es la misma vista que se renderiza, achicada para que entre.
            GeometryReader { proxy in
                let size = format.size
                let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
                YearPosterView(data: data, format: format)
                    .scaleEffect(scale)
                    .frame(width: size.width * scale, height: size.height * scale)
                    .clipShape(RoundedRectangle(cornerRadius: format == .print ? 2 : Radius.md, style: .continuous))
                    .accessibilityHidden(true)
                    .overlay {
                        Color.clear
                            .accessibilityElement()
                            .accessibilityLabel(Text(accessibilitySummary(data)))
                            .accessibilityAddTraits(.isImage)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            shareButton(data)
        }
    }

    @ViewBuilder
    private func shareButton(_ data: YearInHooks) -> some View {
        let preview = Image(uiImage: image ?? UIImage())
        let title = Text("Tu año en ganchos")
        if format == .story, let png {
            ShareLink(item: YearPosterImage(png: png, hooks: data.hooks.count), message: Text(YearPoster.shareMessage),
                      preview: SharePreview(title, image: preview)) {
                Label { Text("Compartir imagen") } icon: { BrandIcon(.pass) }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
        } else if format == .print, let pdf {
            ShareLink(item: YearPosterPDF(url: pdf, hooks: data.hooks.count), preview: SharePreview(title, image: preview)) {
                Label { Text("Compartir PDF") } icon: { BrandIcon(.pass) }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
        } else if renderFailed {
            ActionNotice(text: "No pudimos armar la imagen. Probá de nuevo.", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
        } else {
            CrowLoader(width: 48)
                .frame(minHeight: 48)
        }
    }

    private func accessibilitySummary(_ data: YearInHooks) -> String {
        let titles = data.hooks.map(\.title).joined(separator: ", ")
        return String(localized: "Tu año en ganchos, \(String(data.year)): \(titles)")
    }

    private func load() async {
        guard data == nil else { return }
        do {
            data = try await api.yearInHooks(year: year)
            loadError = nil
        } catch is CancellationError {
            return
        } catch {
            loadError = error
        }
    }

    private func render() {
        image = nil
        png = nil
        pdf = nil
        renderFailed = false
        guard let data, data.hasEnough else { return }
        switch format {
        case .story:
            guard let rendered = YearPoster.renderImage(data, format: .story) else {
                renderFailed = true
                return
            }
            image = rendered
            png = rendered.pngData()
        case .print:
            image = YearPoster.renderImage(data, format: .print)
            guard let url = YearPoster.renderPDF(data) else {
                renderFailed = true
                return
            }
            pdf = url
        }
    }
}

/// Menos de tres ganchos guardados en el año: el cuervo sigue juntando. Sin culpa y sin apuro.
struct YearInHooksWaiting: View {
    let year: Int

    var body: some View {
        VStack(spacing: Space.s4) {
            Spacer(minLength: 0)
            CrowPose(eyeLit: false)
                .frame(width: 96)
                .accessibilityHidden(true)
            Text(verbatim: String(year))
                .lumbreDisplay(.title2)
                .foregroundStyle(Palette.inkMuted)
            Text("Todavía estoy juntando ramitas. Cuando guardes tres ganchos, acá va a estar tu año.")
                .font(.body)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .combine)
    }
}

/// La tarjeta de Hoy, del 15 de diciembre al 31 de enero, una vez. El cuervo con el ojo en tinta.
struct YearInHooksCard: View {
    let year: Int
    let onOpen: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            CrowPose(eyeLit: false)
                .frame(width: 52)
                .padding(.top, Space.s1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Tu año en ganchos")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Junté tus mejores ganchos de \(String(year)) en una pieza para guardar o imprimir.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Space.s3) {
                    Button("Ahora no", action: onClose)
                        .buttonStyle(.lumbre(.ghost, fullWidth: true))
                    Button("Verla", action: onOpen)
                        .buttonStyle(.lumbre(.secondary, fullWidth: true))
                }
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
#Preview("Historia") {
    YearPosterView(data: YearInHooks.make(year: 2026, saved: MockData.yearSparks, done: MockData.yearDoneSparkIDs))
        .scaleEffect(0.3)
        .frame(width: 324, height: 576)
}

#Preview("Para imprimir") {
    YearPosterView(data: YearInHooks.make(year: 2026, saved: MockData.yearSparks, done: MockData.yearDoneSparkIDs), format: .print)
        .scaleEffect(0.28)
        .frame(width: 347, height: 491)
}
#endif
