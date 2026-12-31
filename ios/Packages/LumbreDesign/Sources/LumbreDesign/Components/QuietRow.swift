import SwiftUI

/// La fila de las pantallas más simples (paso 95h): un título, una línea debajo como mucho y, si hace falta, una
/// etiqueta chica a la derecha o una forma del cuervo a la izquierda. Sin íconos del sistema ni tarjeta; una línea
/// fina abajo separa las filas.
public struct QuietRow<Leading: View>: View {
    let title: String
    let subtitle: String?
    let trailing: String?
    let leading: Leading

    public init(_ title: String, subtitle: String? = nil, trailing: String? = nil, @ViewBuilder leading: () -> Leading) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
        self.leading = leading()
    }

    public var body: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            leading
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let trailing {
                Text(trailing.uppercased())
                    .font(.caption2.weight(.medium))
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

public extension QuietRow where Leading == EmptyView {
    init(_ title: String, subtitle: String? = nil, trailing: String? = nil) {
        self.init(title, subtitle: subtitle, trailing: trailing) { EmptyView() }
    }
}

/// Una fila que lleva a otra pantalla: texto a la izquierda y un valor apagado a la derecha, con la misma flecha que las listas del sistema, para que todas las filas que llevan a otra pantalla se vean iguales.
public struct QuietLinkLabel: View {
    let title: LocalizedStringKey
    let value: Text?

    public init(_ title: LocalizedStringKey, value: Text? = nil) {
        self.title = title
        self.value = value
    }

    public var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(Palette.ink)
            Spacer()
            if let value {
                value.foregroundStyle(Palette.inkMuted)
            }
            QuietChevron()
        }
        .font(.body)
        .padding(.vertical, Space.s3)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: 1) }
        .contentShape(Rectangle())
    }
}

/// La flecha de las filas que llevan a otra pantalla. Con los botones de la marca (paso 95l), la flecha fina de los
/// pies editoriales; si no, la de las listas del sistema.
public struct QuietChevron: View {
    @Environment(\.brandButtons) private var brandButtons
    public init() {}

    public var body: some View {
        if brandButtons {
            BrandIcon(.forward, system: "chevron.forward", scale: 0.8)
                .foregroundStyle(Palette.inkMuted)
                .accessibilityHidden(true)
        } else {
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
    }
}
