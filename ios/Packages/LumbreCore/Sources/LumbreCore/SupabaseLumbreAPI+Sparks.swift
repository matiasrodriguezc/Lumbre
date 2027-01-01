import Foundation
import OSLog
import Supabase

// SupabaseLumbreAPI: Hoy, los ganchos y la Colección.

extension SupabaseLumbreAPI {
    // MARK: - Hoy y chispas

    public func today() async throws -> TodayState {
        try await perform {
            let today: TodayDTO = try await functions.call("today", body: EmptyBody(), timeout: 90)
            return today.model
        }
    }

    public func bridgeTopics() async throws -> BridgeTopics? {
        try await perform {
            let envelope: BridgeEnvelopeDTO = try await functions.call("bridge-topics", body: EmptyBody(), timeout: 60)
            return envelope.bridge?.model
        }
    }

    public func weeklySummary() async throws -> WeeklySummary? {
        try await perform {
            let envelope: WeeklyEnvelopeDTO = try await functions.call("weekly-summary", body: EmptyBody(), timeout: 60)
            return envelope.summary?.model
        }
    }

    public func pendingFollowup() async throws -> IdeaFollowup? {
        try await perform {
            let data = try await client.rpc("pending_followup").execute().data
            return try decode([IdeaFollowupDTO].self, data).first?.model
        }
    }

    public func plannerTrial() async throws -> PlannerTrial? {
        try await perform {
            let data = try await client.rpc("planner_trial").execute().data
            return try decode([PlannerTrialDTO].self, data).first?.model
        }
    }

    public func answerFollowup(id: IdeaFollowup.ID, answer: FollowupAnswer) async throws {
        try await perform {
            _ = try await client.rpc("answer_followup", params: AnswerFollowupParams(p_id: id, p_answer: answer.rawValue)).execute()
        }
    }

    public func annotateFollowup(id: IdeaFollowup.ID, note: String?, reason: FollowupReason?) async throws {
        try await perform {
            let params = AnnotateFollowupParams(p_id: id, p_note: note.flatMap(FollowupNote.clean), p_reason: reason?.rawValue)
            _ = try await client.rpc("annotate_followup", params: params).execute()
        }
    }

    public func followupNotes() async throws -> [FollowupNote] {
        try await perform {
            let data = try await client.rpc("followup_notes").execute().data
            return try decode([FollowupNoteDTO].self, data).compactMap(\.model)
        }
    }

    public func chooseWeeklySpark(summaryID: WeeklySummary.ID, sparkID: Spark.ID) async throws -> Int {
        try await perform {
            let data = try await client.rpc("choose_weekly_spark", params: ChooseWeeklySparkParams(p_summary: summaryID, p_spark: sparkID))
                .execute().data
            return try decode(Int.self, data)
        }
    }

    public func tasteEcho() async throws -> [TasteTerm] {
        try await perform {
            let data = try await client.rpc("taste_echo").execute().data
            return try decode([TasteTermDTO].self, data).map { TasteTerm(term: $0.term, mentions: $0.mentions) }
        }
    }

    public func crowCollections() async throws -> [CrowCollection] {
        try await perform {
            let locale = CrowCollection.locale
            let data = try await client.from("crow_collections")
                // Todas las columnas: así los curadores invitados llegan cuando la base tiene la migración, y si todavía no
                // la tiene, la app sigue andando sin ellos.
                .select("*")
                .eq("locale", value: locale)
                .lte("month", value: CrowCollection.monthKey(for: .now))
                .order("month", ascending: false)
                .limit(24)
                .execute().data
            return try decode([CrowCollectionDTO].self, data).map { $0.model(locale: locale) }
        }
    }

    /// Los guardados del año (por `saved_at`, en el huso de la persona) y cuáles tuvieron un "Sí, hice algo".
    public func yearInHooks(year: Int) async throws -> YearInHooks {
        try await perform {
            guard let bounds = YearInHooks.bounds(of: year) else { return YearInHooks(year: year, savedCount: 0, hooks: []) }
            let data = try await client.from("sparks")
                .select(QueryColumns.spark)
                .eq("status", value: SparkStatus.saved.rawValue)
                .gte("saved_at", value: bounds.start.ISO8601Format())
                .lt("saved_at", value: bounds.end.ISO8601Format())
                .order("saved_at", ascending: false)
                .limit(500)
                .execute().data
            let saved = try decode([SparkDTO].self, data).map(\.model)
            guard saved.count >= YearInHooks.minimumSaved else { return YearInHooks.make(year: year, saved: saved, done: []) }
            struct DoneRow: Decodable { let spark_id: UUID }
            // Son pocas (una o dos preguntas por idea con plan) y la RLS deja ver solo las propias: se cruzan acá, sin
            // mandar cientos de ids en la URL.
            let doneData = try await client.from("idea_followups")
                .select("spark_id")
                .eq("answer", value: "done")
                .gte("answered_at", value: bounds.start.ISO8601Format())
                .execute().data
            let savedIDs = Set(saved.map(\.id))
            let done = Set(try decode([DoneRow].self, doneData).map(\.spark_id)).intersection(savedIDs)
            return YearInHooks.make(year: year, saved: saved, done: done)
        }
    }

    public func revealSpark(id: Spark.ID) async throws {
        try await perform {
            // Solo una pendiente pasa a vista: si ya se guardó o descartó, no se toca.
            try await client.from("sparks")
                .update(["status": AnyJSON.string(SparkStatus.revealed.rawValue)])
                .eq("id", value: id)
                .eq("status", value: SparkStatus.pending.rawValue)
                .execute()
        }
    }

    public func saveSpark(id: Spark.ID, projectID: Project.ID?) async throws {
        try await perform {
            // Con el flag `spark_neuron`, la primera vez que se guarda nace su neurona (si el servidor también lo tiene).
            try await client.rpc("save_spark", params: SaveSparkParams(
                p_spark: id, p_project: projectID, p_as_neuron: FeatureFlag.sparkNeuron.isEnabled
            )).execute()
        }
    }

    public func sendFeedback(sparkID: Spark.ID, feedback: SparkFeedback) async throws {
        try await perform {
            try await client.from("sparks")
                .update(["status": AnyJSON.string(SparkStatus.discarded.rawValue), "feedback": .string(feedback.rawValue)])
                .eq("id", value: sparkID)
                .execute()
        }
    }

    public func requestSpark(pick: (Concept.ID, Concept.ID)?) async throws -> Spark {
        let body = SparkRequestBody(mode: pick == nil ? "extra" : "pick", conceptIds: pick.map { [$0.0, $0.1] })
        return try await perform {
            let response: SparkEnvelopeDTO = try await functions.call("spark", body: body, timeout: 90)
            return response.spark.model
        }
    }

    public func requestFirstSparkRetry() async throws -> Spark {
        let body = SparkRequestBody(mode: "retry", conceptIds: nil)
        return try await perform {
            let response: SparkEnvelopeDTO = try await functions.call("spark", body: body, timeout: 90)
            return response.spark.model
        }
    }

    public func recentSparks() async throws -> [Spark] {
        try await perform {
            let data = try await client.from("sparks")
                .select(QueryColumns.spark)
                .order("created_at", ascending: false)
                .limit(60)
                .execute()
                .data
            // La diaria de hoy la muestra Hoy.
            let today = Calendar.current
            return try decode([SparkDTO].self, data).map(\.model).filter { spark in
                !(spark.mode == .daily && spark.scheduledFor.map(today.isDateInToday) == true)
            }
        }
    }

    public func spark(id: Spark.ID) async throws -> Spark {
        try await perform {
            let data = try await client.from("sparks").select(QueryColumns.spark).eq("id", value: id).single().execute().data
            return try decode(SparkDTO.self, data).model
        }
    }

    public func reportSpark(id: Spark.ID, reason: ReportReason, note: String?) async throws {
        try await perform {
            try await client.from("content_reports")
                .insert(ReportRow(spark_id: id, reason: reason.rawValue, note: note.map { String($0.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500)) }?.nilIfEmpty))
                .execute()
        }
    }

    // MARK: - Bóveda

    public func concepts() async throws -> [Concept] {
        try await perform {
            let data = try await client.from("concepts")
                .select(QueryColumns.concept)
                .order("created_at", ascending: false)
                .execute()
                .data
            return try decode([ConceptDTO].self, data).map(\.model)
        }
    }

    public func searchConcepts(_ query: String) async throws -> [Concept] {
        let query = String(query.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
        guard !query.isEmpty else { return [] }
        return try await perform {
            let response: ConceptListDTO = try await functions.call("search", body: SearchBody(query: query, limit: 30))
            return response.concepts.map(\.model)
        }
    }

    public func concept(id: Concept.ID) async throws -> Concept {
        try await perform {
            try await loadConcept(id)
        }
    }

    private func loadConcept(_ id: Concept.ID) async throws -> Concept {
        let data = try await client.from("concepts").select(QueryColumns.concept).eq("id", value: id).single().execute().data
        return try decode(ConceptDTO.self, data).model
    }

    public func sparks(withConcept id: Concept.ID) async throws -> [Spark] {
        try await perform {
            let data = try await client.from("sparks")
                .select(QueryColumns.spark)
                .or("concept_lo.eq.\(id.uuidString),concept_hi.eq.\(id.uuidString)")
                .order("created_at", ascending: false)
                .execute()
                .data
            return try decode([SparkDTO].self, data).map(\.model)
        }
    }

    public func updateConcept(id: Concept.ID, _ update: ConceptUpdate) async throws -> Concept {
        try await perform {
            var values: [String: AnyJSON] = [:]
            if let title = update.title { values["title"] = .string(title) }
            if let thesis = update.thesis { values["thesis"] = .string(thesis) }
            if update.confirm { values["status"] = .string(ConceptStatus.ready.rawValue) }
            if !values.isEmpty {
                try await client.from("concepts").update(values).eq("id", value: id).execute()
            }
            if let name = update.categoryName {
                try await client.rpc("move_concept", params: MoveConceptParams(p_concept: id, p_category: name)).execute()
            }
            if let principle = update.principle {
                // Auditoría P5: el principio se guarda en /concept, que recalcula el embedding en el momento.
                let response: ConceptEnvelopeDTO = try await functions.call("concept", body: ConceptPrincipleBody(conceptId: id, principle: principle))
                return response.concept.model
            }
            return try await loadConcept(id)
        }
    }

    public func deleteConcept(id: Concept.ID) async throws {
        try await perform {
            try await client.from("concepts").delete().eq("id", value: id).execute()
        }
    }

    public func categories() async throws -> [Category] {
        try await perform {
            let data = try await client.from("categories").select(QueryColumns.category).execute().data
            return try decode([CategoryDTO].self, data).map(\.model)
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }
    }

    public func renameCategory(id: Category.ID, to name: String) async throws {
        try await perform {
            try await client.from("categories").update(["name": AnyJSON.string(name)]).eq("id", value: id).execute()
        }
    }

    public func deleteCategory(id: Category.ID) async throws {
        try await perform {
            try await client.from("categories").delete().eq("id", value: id).execute()
        }
    }

    /// Con un adjunto, primero lo sube a `capture-temp/<user_id>/<uuid>.<ext>`; la función lo procesa y lo borra.
    public func capture(_ request: CaptureRequest) async throws -> CaptureResult {
        try await perform {
            var attachment: CaptureBody.Attachment?
            switch request.source {
            case .image(let data), .pdf(let data):
                let kind = Attachment(source: request.source, data: data)
                let userID = try await client.auth.session.user.id
                let path = "\(userID.uuidString.lowercased())/\(UUID().uuidString.lowercased()).\(kind.fileExtension)"
                try await client.storage.from("capture-temp").upload(path, data: data, options: FileOptions(contentType: kind.mimeType))
                attachment = .init(path: path, mimeType: kind.mimeType)
            default:
                break
            }
            let body = CaptureBody(request, attachment: attachment)
            let result: CaptureResultDTO = try await functions.call("capture", body: body, timeout: request.distill ? 120 : 60)
            return result.model
        }
    }
}
