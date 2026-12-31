import Foundation
import OSLog
import Supabase

// SupabaseLumbreAPI: los proyectos y el planificador.

extension SupabaseLumbreAPI {
    // MARK: - Proyectos y planificador

    public func projects() async throws -> [Project] {
        try await perform {
            let data = try await client.from("projects")
                .select(QueryColumns.project)
                .order("created_at")
                .execute()
                .data
            return try decode([ProjectDTO].self, data).map(\.model)
        }
    }

    public func createProject(_ draft: ProjectDraft, aim: Bool) async throws -> Project {
        try await perform {
            let params = CreateProjectParams(
                p_name: draft.name, p_problem: ProjectDraft.clean(draft.problem), p_audience: ProjectDraft.clean(draft.audience),
                p_constraints: ProjectDraft.clean(draft.constraints), p_aim: aim
            )
            let data = try await client.rpc("create_project", params: params).execute().data
            // La RPC puede devolver la fila o solo el id.
            if let row = try? decode(ProjectDTO.self, data) { return row.model }
            if let rows = try? decode([ProjectDTO].self, data), let row = rows.first { return row.model }
            let id = try decode(UUID.self, data)
            let row = try await client.from("projects").select(QueryColumns.project).eq("id", value: id).single().execute().data
            return try decode(ProjectDTO.self, row).model
        }
    }

    public func renameProject(id: Project.ID, to name: String) async throws {
        try await perform {
            try await client.from("projects").update(["name": AnyJSON.string(name)]).eq("id", value: id).execute()
        }
    }

    public func updateProject(id: Project.ID, _ draft: ProjectDraft) async throws {
        try await perform {
            let body = ProjectUpdateBody(
                name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines), problem: ProjectDraft.clean(draft.problem),
                audience: ProjectDraft.clean(draft.audience), constraints: ProjectDraft.clean(draft.constraints)
            )
            try await client.from("projects").update(body).eq("id", value: id).execute()
        }
    }

    public func setProjectAim(_ id: Project.ID?) async throws {
        try await perform {
            try await client.rpc("set_project_aim", params: ProjectAimParams(p_project: id)).execute()
        }
    }

    public func changeAim(_ change: AimChange) async throws -> TodayState {
        let aim: TodayAimBody.Aim = switch change {
        case .project(let id): .init(projectId: id, skipToday: nil)
        case .freeToday: .init(projectId: nil, skipToday: true)
        }
        return try await perform {
            let today: TodayDTO = try await functions.call("today", body: TodayAimBody(aim: aim), timeout: 90)
            return today.model
        }
    }

    public func stuck(projectID: Project.ID, reason: StuckReason, note: String?) async throws -> StuckResult {
        let body = StuckBody(projectId: projectID, reason: reason.rawValue, note: note)
        return try await perform {
            let response: StuckDTO = try await functions.call("spark", body: body, timeout: 90)
            guard let result = response.model else { throw LumbreAPIError.unexpected }
            return result
        }
    }

    public func deleteProject(id: Project.ID) async throws {
        try await perform {
            try await client.from("projects").delete().eq("id", value: id).execute()
        }
    }

    public func sparks(inProject id: Project.ID) async throws -> [Spark] {
        try await perform {
            try await loadSparks(inProject: id)
        }
    }

    private func loadSparks(inProject id: Project.ID) async throws -> [Spark] {
        let data = try await client.from("sparks")
            .select(QueryColumns.spark)
            .eq("project_id", value: id)
            .order("created_at", ascending: false)
            .execute()
            .data
        return try decode([SparkDTO].self, data).map(\.model)
    }

    /// Se arma en el teléfono: el proyecto, sus chispas y el hilo del planificador de cada una.
    public func exportProjectMarkdown(id: Project.ID) async throws -> String {
        try await perform {
            async let nameData = client.from("projects").select("name").eq("id", value: id).single().execute().data
            let sparks = try await loadSparks(inProject: id)
            let name = try decode(SparkDTO.ProjectName.self, try await nameData).name
            let plans = try await withThrowingTaskGroup(of: (Spark.ID, [PlannerMessage]).self) { group in
                for spark in sparks {
                    group.addTask { (spark.id, try await loadPlannerMessages(sparkID: spark.id)) }
                }
                return try await group.reduce(into: [Spark.ID: [PlannerMessage]]()) { $0[$1.0] = $1.1 }
            }
            return MarkdownExport.project(name: name, sparks: sparks, plans: plans)
        }
    }

    public func plannerMessages(sparkID: Spark.ID) async throws -> [PlannerMessage] {
        try await perform {
            try await loadPlannerMessages(sparkID: sparkID)
        }
    }

    private func loadPlannerMessages(sparkID: Spark.ID) async throws -> [PlannerMessage] {
        let data = try await client.from("planner_messages")
            .select(QueryColumns.plannerMessage)
            .eq("thread.spark_id", value: sparkID)
            .order("id")
            .execute()
            .data
        return try decode([PlannerMessageDTO].self, data).map(\.model)
    }

    /// Streaming por SSE: emite cada `delta` y termina con `done`. Cancelar el stream corta la conexión.
    public func sendPlannerMessage(sparkID: Spark.ID, text: String, mode: PlannerMode, method: PlannerMethod, lens: PlannerLens?) -> AsyncThrowingStream<String, Error> {
        let body = PlannerBody(sparkId: sparkID, message: text, mode: mode.rawValue, method: method.rawValue, lens: lens?.rawValue)
        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await perform {
                        try await functions.events("planner", body: body) { event in
                            switch try PlannerEvent(event) {
                            case .text(let text):
                                continuation.yield(text)
                                return true
                            case .done:
                                return false
                            case .ignored:
                                return true
                            }
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
