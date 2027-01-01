import SwiftUI
import UIKit

/// Un mensaje del planificador Pro en clave editorial: sin globos, como una entrevista impresa.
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

    /// Tu pregunta, en serif cursiva con un filete negro; la respuesta, texto suelto firmado por el cuervo.
    @ViewBuilder
    public var body: some View {
        switch role {
        case .user:
            HStack(alignment: .top, spacing: Space.s3) {
                Rectangle().fill(Palette.ink).frame(width: 2)
                Text(text)
                    .modifier(QuestionFont())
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
}

/// Tu pregunta: Fraunces cursiva a 20 pt, que crece con el tamaño de texto como `.title3` (auditoría E14).
private struct QuestionFont: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let size = UIFontMetrics(forTextStyle: .title3).scaledValue(for: 20, compatibleWith: traits)
        content.font(Font(LumbreFont.uiDisplay(.title2, size: size) as CTFont).italic())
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
