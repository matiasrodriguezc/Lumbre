import LumbreCore
import LumbreDesign
import SwiftUI

// El planificador: el composer, con los atajos, las lentes y la prueba de free.

extension PlannerView {
    // MARK: Composer

    /// Con tamaños de accesibilidad, los atajos y el modo bajan al final del chat y en la barra queda solo el campo:
    /// con todo abajo, la barra tapaba casi toda la pantalla y "Plan profundo" se cortaba por sílabas.
    var isLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    /// Con tamaños de accesibilidad, el largo se cortaba en "pr…".
    var placeholder: LocalizedStringKey { isLargeText ? "Preguntá…" : "Escribí o preguntá…" }

    var composer: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if !isLargeText {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Space.s2) { quickReplyButtons }
                }
                .scrollClipDisabled()

                modePicker
            }

            if currentRoom == .instinct {
                // "Tu opinión" va con tus palabras: la pluma traza su línea (paso 95e).
                QuillMark().frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(alignment: .bottom, spacing: Space.s2) {
                TextField(placeholder, text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($isComposing)
                    .padding(.horizontal, Space.s3)
                    .padding(.vertical, Space.s2 + 2)
                    .frame(minHeight: 44)
                    .background(Palette.surfaceAlt, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                if isStreaming {
                    Button {
                        stop()
                    } label: {
                        Image(systemName: "stop.fill")
                            .font(.body.weight(.bold))
                            .foregroundStyle(Palette.ink)
                            .frame(width: 44, height: 44)
                            .background(Palette.surfaceAlt, in: Circle())
                    }
                    .accessibilityLabel("Detener respuesta")
                } else {
                    Button {
                        send(draft)
                    } label: {
                        Group {
                            // La pluma: lo que escribís sale con ella.
                            Image("tab-pluma")
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 20, height: 20)
                        }
                        .foregroundStyle(Palette.onAccent)
                        .frame(width: 44, height: 44)
                        .background(Palette.accent, in: Circle())
                    }
                    .disabled(trimmedDraft.isEmpty || isLoading)
                    .opacity(trimmedDraft.isEmpty ? 0.4 : 1)
                    .accessibilityLabel("Enviar")
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s3)
        .padding(.bottom, Space.s2)
        // Opaco: el mensaje que llega no se ve a través de los atajos y el campo.
        .background(Palette.bg.ignoresSafeArea(edges: .bottom))
            }

    var quickReplyButtons: some View {
        Group {
            ForEach(quickReplies, id: \.label) { reply in
                Button {
                    send(reply.prompt)
                } label: {
                    LumbreChip(reply.label, variant: .select)
                }
                .buttonStyle(.plain)
                .disabled(isStreaming || isLoading)
            }
            ForEach(composerLenses, id: \.self) { lens in
                Button {
                    send(lens.prompt, lens: lens)
                } label: {
                    LumbreChip(lens.title, variant: .select)
                }
                .buttonStyle(.plain)
                .disabled(isStreaming || isLoading)
                .accessibilityLabel(Text("Lente: \(lens.title)"))
            }
            if showsLensMenu {
                lensMenu
            }
        }
    }

    var modePicker: some View {
        Group {
            if isLargeText {
                VStack(alignment: .leading, spacing: Space.s2) {
                    modeOptions
                    quotaLabel(alignment: .leading)
                }
            } else {
                // Los modos van siempre en una línea cada uno: si el saldo no entra al lado, baja debajo en vez de
                // partir "Plan profundo" en dos renglones.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Space.s2) {
                        modeOptions
                        Spacer(minLength: Space.s2)
                        quotaLabel(alignment: .trailing)
                    }
                    VStack(alignment: .leading, spacing: Space.s1) {
                        HStack(spacing: Space.s2) { modeOptions }
                        quotaLabel(alignment: .leading)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var modeOptions: some View {
        modeOption(.quick, title: "Rápido")
        // En la prueba de free no hay plan profundo.
        if !inTrial {
            modeOption(.deep, title: "Plan profundo")
        }
    }

    @ViewBuilder
    private func quotaLabel(alignment: TextAlignment) -> some View {
        if let quota = quotaText {
            quota
                .font(.caption.weight(.medium))
                .foregroundStyle(Palette.inkMuted)
                .multilineTextAlignment(alignment)
                .fixedSize(horizontal: isLargeText ? false : true, vertical: false)
        }
    }

    private func modeOption(_ option: PlannerMode, title: LocalizedStringKey) -> some View {
        let selected = mode == option
        return Button {
            mode = option
        } label: {
            HStack(spacing: Space.s1) {
                Text(title)
                if option == .deep {
                    Text("Pro")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Palette.onPro)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Palette.pro, in: Capsule())
                }
            }
            .font(.footnote.weight(.semibold))
            .lineLimit(isLargeText ? nil : 1)
            .fixedSize(horizontal: !isLargeText, vertical: false)
            .foregroundStyle(selected ? (option == .deep ? Palette.proText : Palette.ink) : Palette.inkMuted)
            .padding(.horizontal, Space.s3)
            .padding(.vertical, 6)
            .frame(minHeight: 32)
            .background {
                let shape = Capsule()
                // Sin bordes: el elegido tiene fondo y el otro queda solo con el texto.
                if selected {
                    shape.fill(Palette.surfaceAlt)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// "Te quedan 280 · 58 profundos este mes".
    private var quotaText: Text? {
        if inTrial, let trial {
            return trial.remaining == 1
                ? Text("Te queda 1 de \(trial.total) de la prueba")
                : Text("Te quedan \(trial.remaining) de \(trial.total) de la prueba")
        }
        let quick = credits.first { $0.kind == .planner }
        let deep = credits.first { $0.kind == .plannerDeep }
        switch mode {
        case .quick:
            guard let quick else { return nil }
            switch quick.remaining {
            case 0: return Text("No te quedan este mes")
            case 1: return Text("Te queda 1 este mes")
            default: return Text("Te quedan \(quick.remaining) este mes")
            }
        case .deep:
            guard let deep else { return nil }
            switch deep.remaining {
            case 0: return Text("No te quedan profundos")
            case 1: return Text("Te queda 1 profundo")
            default: return Text("Te quedan \(deep.remaining) profundos")
            }
        }
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isStreaming: Bool { pending != nil }
}
