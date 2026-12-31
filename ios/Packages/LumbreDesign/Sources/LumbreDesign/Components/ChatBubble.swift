import SwiftUI

/// Burbuja del planificador Pro. El usuario va a la derecha sobre `surface-alt`;
/// el planificador a la izquierda sobre `surface`, identificado en `pro-text`.
public extension EnvironmentValues {
    /// El chat en clave editorial (flag `editorial_planner`): sin globos, como una entrevista impresa.
    @Entry var editorialChat: Bool = false
}

public struct ChatBubble: View {
    public enum Role: Sendable {
        case user
        case planner
    }

    let role: Role
    let text: String
    let isStreaming: Bool

    /// - Parameters:
    ///   - text: Markdown liviano (negrita, cursiva, código y links en línea; los saltos de línea se respetan).
    ///   - isStreaming: la respuesta todavía llega: la última palabra se ve en gris hasta que llega la siguiente.
    public init(role: Role, text: String, isStreaming: Bool = false) {
        self.role = role
        self.text = text
        self.isStreaming = isStreaming
    }

    @Environment(\.editorialChat) private var editorial

    public var body: some View {
        if editorial { editorialBody } else { bubbleBody }
    }

    /// Tu pregunta, en serif cursiva con un filete negro; la respuesta, texto suelto firmado por el cuervo.
    @ViewBuilder
    private var editorialBody: some View {
        switch role {
        case .user:
            HStack(alignment: .top, spacing: Space.s3) {
                Rectangle().fill(Palette.ink).frame(width: 2)
                Text(text)
                    .font(Font(LumbreFont.uiDisplay(.title2, size: 18) as CTFont).italic())
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, Space.s3)
            .accessibilityElement(children: .combine)
        case .planner:
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack(spacing: 6) {
                    Crow(asleep: true).frame(width: 20)
                    Text("Planificador", bundle: .module)
                        .font(.caption.weight(.semibold))
                        .tracking(0.9)
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.inkMuted)
                }
                .accessibilityHidden(true)
                content
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var bubbleBody: some View {
        HStack {
            if role == .user { Spacer(minLength: Space.s10) }
            VStack(alignment: .leading, spacing: 2) {
                if role == .planner {
                    Text("Planificador", bundle: .module)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.proText)
                }
                content
                    .frame(maxWidth: role == .planner ? .infinity : nil, alignment: .leading)
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .background(background)
            .overlay {
                if role == .planner {
                    shape.strokeBorder(Palette.border, lineWidth: 1)
                }
            }
            if role == .planner { Spacer(minLength: Space.s10) }
        }
        .accessibilityElement(children: .combine)
    }

    /// Mientras llega, un `**` o un `` ` `` sin cerrar se cierra al final: si no, el markdown se ve crudo hasta que
    /// termina la frase y después salta a negrita.
    static func closingOpenMarks(_ text: String) -> String {
        var closed = text
        if text.components(separatedBy: "**").count % 2 == 0 { closed += "**" }
        if text.filter({ $0 == "`" }).count % 2 == 1 { closed += "`" }
        // Un `*` suelto al final es el comienzo de un `**` que todavía no llegó.
        if closed.hasSuffix("*") && !closed.hasSuffix("**") { closed.removeLast() }
        return closed
    }

    static func lastWordLength(_ chars: AttributedString.CharacterView) -> Int {
        // Incluye los espacios del final, para contar desde el final del texto.
        var count = 0
        var sawWord = false
        for c in chars.reversed() {
            if c.isWhitespace && sawWord { break }
            if !c.isWhitespace { sawWord = true }
            count += 1
        }
        return sawWord ? count : 0
    }

    private var content: Text {
        let source = isStreaming ? Self.closingOpenMarks(text) : text
        let markdown = (try? AttributedString(
            markdown: source,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace, failurePolicy: .returnPartiallyParsedIfPossible)
        )) ?? AttributedString(text)
        guard isStreaming else { return Text(markdown) }
        // La última palabra que llegó todavía está "fresca": en gris, y se asienta en tinta con la siguiente.
        var styled = markdown
        let tail = Self.lastWordLength(styled.characters)
        if tail > 0 {
            let start = styled.characters.index(styled.endIndex, offsetBy: -tail)
            styled[start..<styled.endIndex].foregroundColor = Palette.inkMuted
        }
        return Text(styled)
    }

    private var shape: UnevenRoundedRectangle {
        let big: CGFloat = 18
        let small: CGFloat = 6
        return role == .user
            ? UnevenRoundedRectangle(topLeadingRadius: big, bottomLeadingRadius: big, bottomTrailingRadius: small, topTrailingRadius: big, style: .continuous)
            : UnevenRoundedRectangle(topLeadingRadius: big, bottomLeadingRadius: small, bottomTrailingRadius: big, topTrailingRadius: big, style: .continuous)
    }

    private var background: some View {
        shape.fill(role == .user ? Palette.surfaceAlt : Palette.surface)
    }
}

#Preview {
    VStack(spacing: Space.s2) {
        ChatBubble(role: .user, text: "¿Cómo arranco con Podcast × ruinas este fin de semana?")
        ChatBubble(role: .planner, text: "Empezá por un **piloto** de 10 minutos en un solo lugar.\n1. Elegir el sitio\n2. Pedir permiso", isStreaming: true)
    }
    .padding()
    .background(Palette.bg)
    .preferredColorScheme(.light)
}
