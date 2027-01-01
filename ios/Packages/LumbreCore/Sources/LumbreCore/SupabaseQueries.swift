import Foundation
import OSLog
import Supabase

// Las consultas y los cuerpos que SupabaseLumbreAPI manda a PostgREST y a las Edge Functions.

// MARK: - Consultas de PostgREST

/// Los `select` usan alias para devolver la misma forma que las Edge Functions (los DTOs).
enum QueryColumns {
    static let domain = "slug,name_es,name_en,symbol_ios"
    static let category = "id,name,domain:domains(\(domain))"
    static let concept = "id,title,thesis,principle,status,distilled,confidence,source_type,source_url,source_title,excerpt,from_library,origin_spark_id,origin_lo,origin_hi,created_at,"
        + "category:categories!concepts_category_same_user(\(category))"
    // Dos claves van de sparks a projects (paso 99): cada embed nombra la suya.
    static let spark = "id,title,body,mode,status,feedback,project_id,scheduled_for,created_at,distance_percentile,project:projects!sparks_project_same_user(name),"
        + "aimed_project_id,aimed:projects!sparks_aimed_project_fkey(name),"
        + "concept_a:concepts!sparks_concept_lo_fkey(\(concept)),concept_b:concepts!sparks_concept_hi_fkey(\(concept))"
    static let project = "id,name,created_at,problem,audience,constraints,aimed_at,sparks!sparks_project_same_user(count)"
    static let plannerMessage = "id,role,content,mode,created_at,thread:planner_threads!inner(spark_id)"
    static let profile = "creative_profiles,spark_hour,timezone,locale,plan,onboarded_at,creative_role,principles,principles_asked_at"
}

// MARK: - Cuerpos y parámetros

struct PushTokenParams: Encodable, Sendable {
    let p_token: String
    let p_platform: String
    let p_sandbox: Bool
}

struct CreateProjectParams: Encodable, Sendable {
    let p_name: String
    let p_problem: String?
    let p_audience: String?
    let p_constraints: String?
    let p_aim: Bool
}

struct ProjectAimParams: Encodable, Sendable {
    let p_project: UUID?
}

struct ProjectUpdateBody: Encodable, Sendable {
    let name: String
    let problem: String?
    let audience: String?
    let constraints: String?

    // nil tiene que llegar como null para poder borrar el problema.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(problem, forKey: .problem)
        try container.encode(audience, forKey: .audience)
        try container.encode(constraints, forKey: .constraints)
    }

    enum CodingKeys: String, CodingKey { case name, problem, audience, constraints }
}

struct TodayAimBody: Encodable, Sendable {
    struct Aim: Encodable, Sendable {
        let projectId: UUID?
        let skipToday: Bool?
    }

    let aim: Aim
}

struct StuckBody: Encodable, Sendable {
    let mode = "stuck"
    let projectId: UUID
    let reason: String
    let note: String?
}

struct SaveSparkParams: Encodable, Sendable {
    let p_spark: UUID
    let p_project: UUID?
    let p_as_neuron: Bool
}

struct MoveConceptParams: Encodable, Sendable {
    let p_concept: UUID
    let p_category: String
}

struct ReportRow: Encodable, Sendable {
    let spark_id: UUID
    let reason: String
    let note: String?
}

struct SparkRequestBody: Encodable, Sendable {
    let mode: String
    let conceptIds: [UUID]?
}

struct SearchBody: Encodable, Sendable {
    let query: String
    let limit: Int
}

struct PlannerBody: Encodable, Sendable {
    let sparkId: UUID
    let message: String
    let mode: String
    let method: String
    /// Sin lente no va en el cuerpo.
    let lens: String?
}

/// Cuerpo de `POST /capture`.
struct CaptureBody: Encodable, Sendable {
    struct Attachment: Encodable, Sendable {
        let path: String
        let mimeType: String
    }

    let thesis: String?
    let category: String
    let sourceType: String
    let sourceUrl: String?
    let sourceTitle: String?
    let excerpt: String?
    let localAssetId: String?
    let attachment: Attachment?
    let distill: Bool
    /// `markdown` o `apple_notes` si viene de importar notas; si no, no va.
    let importSource: String?
    let noteText: String?
    let crowFind: CrowFindRef?

    init(_ request: CaptureRequest, attachment: Attachment?) {
        crowFind = request.crowFind
        thesis = request.thesis?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        category = request.category.trimmingCharacters(in: .whitespacesAndNewlines)
        sourceType = request.source.sourceType.rawValue
        sourceUrl = switch request.source {
        case .link(let url): url.absoluteString
        case .selection(let url): url?.absoluteString
        default: nil
        }
        sourceTitle = request.sourceTitle
        excerpt = request.excerpt.map { String($0.prefix(500)) }
        localAssetId = request.localAssetID
        self.attachment = attachment
        distill = request.distill
        importSource = request.importSource?.rawValue
        noteText = request.noteText.map { String($0.prefix(NoteImport.noteTextLimit)) }
    }
}

/// Tipo del archivo que se sube a `capture-temp`.
struct Attachment {
    let mimeType: String
    let fileExtension: String

    init(source: CaptureSource, data: Data) {
        if case .pdf = source {
            (mimeType, fileExtension) = ("application/pdf", "pdf")
        } else if data.starts(with: [0x89, 0x50, 0x4E, 0x47]) {
            (mimeType, fileExtension) = ("image/png", "png")
        } else {
            (mimeType, fileExtension) = ("image/jpeg", "jpg")
        }
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
