import Foundation

// Hacé gancho con alguien (flag `shared_hook`): un gancho entre un hallazgo tuyo y uno de otra persona.
// El backend es `POST /shared-hook` (backend/supabase/functions/shared-hook). De cada lado viajan solo el título y el
// principio del hallazgo elegido; antes de aceptar, quien abre el link ve solo el título.

/// Un lado del gancho: lo único que se comparte de un hallazgo.
public struct SharedHookSide: Hashable, Sendable, Codable {
    public let title: String
    public let principle: String?
    /// Con qué nombre firmó esa persona en este gancho. Opcional.
    public let name: String?

    public init(title: String, principle: String?, name: String?) {
        self.title = title
        self.principle = principle
        self.name = name
    }
}

/// Un gancho con alguien, como lo ve cada uno (`mine` es lo propio, `theirs` lo del otro).
public struct SharedHook: Identifiable, Hashable, Sendable, Codable {
    public enum Role: String, Sendable, Codable { case inviter, invitee }
    public enum Status: String, Sendable, Codable { case ready, waiting, expired }

    public let id: UUID
    public let role: Role
    public let status: Status
    public let title: String?
    public let body: String?
    public let mine: SharedHookSide?
    public let theirs: SharedHookSide?
    /// Solo para quien invitó, mientras espera: para volver a mandar el link.
    public let token: String?
    public let createdAt: Date
    public let acceptedAt: Date?
    public let expiresAt: Date

    public init(id: UUID = UUID(), role: Role, status: Status, title: String? = nil, body: String? = nil, mine: SharedHookSide?,
                theirs: SharedHookSide?, token: String? = nil, createdAt: Date, acceptedAt: Date? = nil, expiresAt: Date) {
        self.id = id
        self.role = role
        self.status = status
        self.title = title
        self.body = body
        self.mine = mine
        self.theirs = theirs
        self.token = token
        self.createdAt = createdAt
        self.acceptedAt = acceptedAt
        self.expiresAt = expiresAt
    }

    public var isReady: Bool { status == .ready && title != nil && body != nil }

    /// El link para volver a mandar mientras espera.
    public var inviteLink: URL? { token.flatMap { SharedHookLink.isValidToken($0) ? LumbreDeepLink.sharedHook($0).url : nil } }
}

/// El link recién creado.
public struct SharedHookInvite: Hashable, Sendable, Codable {
    public let id: UUID
    public let token: String
    public let expiresAt: Date

    public init(id: UUID, token: String, expiresAt: Date) {
        self.id = id
        self.token = token
        self.expiresAt = expiresAt
    }

    public var link: URL { LumbreDeepLink.sharedHook(token).url }
}

/// Lo que ve quien abre el link antes de aceptar: el título y el nombre (si lo dejó). Nada más.
public struct SharedHookPreview: Hashable, Sendable, Codable {
    public enum State: String, Sendable, Codable {
        /// Se puede hacer el gancho.
        case open
        case expired
        /// Ya lo usó otra persona.
        case taken
        /// Es tu propio link.
        case own
        /// Ya lo hiciste: `hookID` lleva a él.
        case joined
    }

    public let title: String
    public let name: String?
    public let expiresAt: Date
    public let state: State
    public let hookID: UUID?

    public init(title: String, name: String?, expiresAt: Date, state: State, hookID: UUID? = nil) {
        self.title = title
        self.name = name
        self.expiresAt = expiresAt
        self.state = state
        self.hookID = hookID
    }

    enum CodingKeys: String, CodingKey {
        case title, name, expiresAt, state
        case hookID = "hookId"
    }
}

/// Reglas del lado de la app: el nombre con el que se firma, el token del link y el texto para compartir.
public enum SharedHookLink {
    public static let nameLimit = 24
    public static let inviteDays = 7

    /// Igual que el servidor: una línea, sin `<>` ni controles, hasta 24 caracteres. Vacío → nil.
    public static func cleanName(_ value: String) -> String? {
        let cleaned = value.unicodeScalars.map { scalar -> String in
            if CharacterSet.controlCharacters.contains(scalar) || scalar == "<" || scalar == ">" { return " " }
            return String(scalar)
        }.joined()
        let collapsed = cleaned.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let clipped = String(collapsed.prefix(nameLimit)).trimmingCharacters(in: .whitespaces)
        return clipped.isEmpty ? nil : clipped
    }

    /// 16 a 64 caracteres de base64url, como el check de la tabla.
    public static func isValidToken(_ token: String) -> Bool {
        (16...64).contains(token.count) && token.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }

    /// El mensaje que va con el link: el link de la app y, para quien no la tiene, el de la tienda.
    /// Nunca lleva el título del hallazgo: eso lo decide la persona en su mensaje.
    public static func shareText(link: URL, storeLink: URL, intro: String, storeLine: String) -> String {
        "\(intro)\n\(link.absoluteString)\n\n\(storeLine)\n\(storeLink.absoluteString)"
    }
}

// MARK: - DTOs de POST /shared-hook

struct SharedHookBody: Encodable, Sendable {
    let action: String
    var conceptId: UUID?
    var name: String?
    var token: String?
    var id: UUID?
    var reason: String?
    var note: String?
}

struct SharedHookInviteEnvelope: Decodable { let invite: SharedHookInvite }
struct SharedHookPreviewEnvelope: Decodable { let preview: SharedHookPreview }
struct SharedHookEnvelope: Decodable { let hook: SharedHook }
struct SharedHookListEnvelope: Decodable { let hooks: [SharedHook] }
