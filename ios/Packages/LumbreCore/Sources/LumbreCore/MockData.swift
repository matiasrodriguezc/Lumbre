import Foundation

// Solo en Debug (tests, previews y `-mock`): Release no puede usar los datos de prueba.

#if DEBUG
public enum MockData {
    /// Los datos de prueba en inglés, para las capturas de tienda en inglés: `-mockLanguage en` al lanzar la app.
    /// Por defecto (y en los tests) quedan en español.
    public static let isEnglish = UserDefaults.standard.string(forKey: "mockLanguage") == "en"

    /// El texto en el idioma de los datos de prueba.
    static func t(_ es: String, _ en: String) -> String { isEnglish ? en : es }

    public static let domains: [Domain] = [
        Domain(slug: "arquitectura", name: t("Arquitectura y urbanismo", "Architecture and urbanism"), symbol: "building.2"),
        Domain(slug: "tecnologia", name: t("Tecnología", "Technology"), symbol: "cpu"),
        Domain(slug: "ingenieria", name: t("Ingeniería", "Engineering"), symbol: "gearshape.2"),
        Domain(slug: "marketing", name: t("Marketing y comunicación", "Marketing and communication"), symbol: "megaphone"),
        Domain(slug: "historia", name: t("Historia y arqueología", "History and archaeology"), symbol: "building.columns"),
        Domain(slug: "cocina", name: t("Cocina y gastronomía", "Cooking and gastronomy"), symbol: "fork.knife"),
        Domain(slug: "economia", name: t("Economía y finanzas", "Economics and finance"), symbol: "chart.line.uptrend.xyaxis"),
        Domain(slug: "biologia", name: t("Biología y naturaleza", "Biology and nature"), symbol: "leaf"),
    ]

    /// Nombres cortos, como los escribiría un usuario; mismos que el seed de la base.
    public static let categories: [Category] = zip(
        ["arquitectura", "tecnologia", "ingenieria", "marketing", "historia", "cocina", "economia", "biologia"],
        isEnglish
            ? ["Urban planning", "Software", "Engineering", "Marketing", "History", "Cooking", "Economics", "Biology"]
            : ["Urbanismo", "Software", "Ingeniería", "Marketing", "Historia", "Cocina", "Economía", "Biología"]
    )
    .map { slug, name in Category(name: name, domain: domains.first { $0.slug == slug }) }
    .sorted { $0.name < $1.name }

    /// Email de la cuenta de prueba: ya existe, así que un invitado no lo puede usar para crear otra.
    public static let existingAccountEmail = "ana@lumbre.test"

    public static let profile = Profile(
        creativeProfiles: [.software, .curiosity],
        sparkTime: .default,
        timezone: "America/Argentina/Buenos_Aires",
        locale: isEnglish ? "en" : "es",
        plan: .free,
        email: "ana@lumbre.test",
        isOnboarded: true
    )

    static func category(_ slug: String) -> Category {
        categories.first { $0.domain?.slug == slug }!
    }

    static func daysAgo(_ days: Double) -> Date {
        Date.now.addingTimeInterval(-days * 86_400)
    }

    /// El tiempo como ingrediente: `-mockOldFinds` hace que algunos hallazgos lleven meses o años en la Colección (y que
    /// el gancho de hoy cruce uno de hace 14 meses con uno de ayer).
    static let mockOldFinds = ProcessInfo.processInfo.arguments.contains("-mockOldFinds")

    static func aged(_ days: Double, old: Double) -> Date {
        daysAgo(mockOldFinds ? old : days)
    }

    public static let concepts: [Concept] = [
        Concept(category: category("marketing"), title: t("Escasez intencional", "Intentional scarcity"),
                thesis: t("Limitar la oferta sube el valor percibido y la atención.", "Limiting supply raises perceived value and attention."),
                sourceType: .voice, createdAt: daysAgo(0.1)),
        Concept(category: category("arquitectura"), title: t("Onda verde de semáforos", "Green wave traffic lights"),
                thesis: t("Sincronizar semáforos crea un flujo continuo a velocidad constante.", "Syncing traffic lights creates a continuous flow at a steady speed."),
                principle: t("Coordinar los tiempos de varias etapas evita las esperas entre ellas.", "Coordinating the timing of several stages removes the waits between them."),
                distilled: true, confidence: .high,
                sourceType: .text, createdAt: daysAgo(1)),
        Concept(category: category("ingenieria"), title: t("Separación ciclónica", "Cyclonic separation"),
                thesis: t("Un flujo en espiral separa partículas por fuerza centrífuga, sin filtro.", "A spiral flow separates particles by centrifugal force, with no filter."),
                principle: t("Un movimiento rotatorio ordena elementos por su masa.", "A rotating motion sorts things by their mass."),
                distilled: true, confidence: .high,
                sourceType: .link, sourceURL: URL(string: "https://example.com/ciclones"),
                sourceTitle: t("Cómo funcionan los ciclones industriales", "How industrial cyclones work"), createdAt: daysAgo(2)),
        Concept(category: category("tecnologia"), title: "Code review",
                thesis: t("Revisar cambios en pares reduce errores y reparte el conocimiento del código.", "Reviewing changes in pairs cuts bugs and spreads knowledge of the code."),
                sourceType: .selection, sourceTitle: "Engineering practices",
                excerpt: "Code review is the single biggest thing you can do to improve your code.", createdAt: aged(3, old: 430)),
        Concept(category: category("cocina"), title: t("Fermentación lenta", "Slow fermentation"),
                thesis: t("El tiempo transforma ingredientes simples en sabores complejos sin agregar nada.", "Time turns simple ingredients into complex flavors without adding anything."),
                sourceType: .screenshot, createdAt: aged(5, old: 200)),
        Concept(category: category("historia"), title: t("Ruinas como archivo", "Ruins as an archive"),
                thesis: t("Lo que queda de una ciudad cuenta cómo vivía la gente mejor que sus documentos.", "What remains of a city tells how people lived better than its records do."),
                sourceType: .link, sourceURL: URL(string: "https://example.com/pompeya"),
                sourceTitle: t("Pompeya, capa por capa", "Pompeii, layer by layer"), createdAt: daysAgo(8)),
        Concept(category: category("economia"), title: t("Interés compuesto", "Compound interest"),
                thesis: t("Pequeñas ganancias que se reinvierten crecen de forma exponencial con el tiempo.", "Small gains that get reinvested grow exponentially over time."),
                sourceType: .scan, createdAt: aged(12, old: 800)),
        Concept(category: category("biologia"), title: t("Micorrizas", "Mycorrhizae"),
                thesis: t("Los hongos conectan las raíces de un bosque y reparten nutrientes entre árboles.", "Fungi link a forest’s roots and share nutrients between trees."),
                status: .draft, distilled: true, confidence: .medium,
                sourceType: .pdf, sourceTitle: t("Redes subterráneas.pdf", "Underground networks.pdf"), createdAt: daysAgo(20)),
    ] + bridgeConcepts

    public static let todaySpark = Spark(
        conceptA: concepts[1],
        conceptB: concepts[3],
        title: t("Semáforos × code review", "Traffic lights × code review"),
        body: t("Un trabajo que sale rápido le abre paso al siguiente del mismo autor, como una onda verde. Por ejemplo, en un equipo de software, el PR que se aprueba en una hora deja al próximo con revisión prioritaria.", "Work that moves fast clears the way for the same author’s next piece, like a green wave. For example, on a software team, a PR approved within an hour gives the next one priority review."),
        status: .pending,
        scheduledFor: Calendar.current.startOfDay(for: .now),
        createdAt: .now,
        distancePercentile: 72
    )

    /// Curadores invitados (flag `guest_curators`): `-mockCurator` le pone a la colección del mes un curador de PRUEBA.
    /// Ficticio y marcado como tal: no es una persona real ni un curador acordado.
    static var mockCurator: CrowCurator? {
        guard ProcessInfo.processInfo.arguments.contains("-mockCurator") else { return nil }
        return CrowCurator(name: t("Curadora de prueba", "Test curator"),
                           note: t("(Ejemplo) Elegí seis cosas que me hicieron mirar dos veces.", "(Sample) I picked six things that made me look twice."))
    }

    /// Lo que juntó el cuervo (flag `crow_collection`), con los hallazgos de enero y febrero de 2027 de la migración:
    /// la del mes (abierta, se puede guardar) y la del mes pasado (cerrada, para leer).
    public static var crowCollections: [CrowCollection] {
        let calendar = Calendar.current
        let previous = calendar.date(byAdding: .month, value: -1, to: .now) ?? .now
        return [
            CrowCollection(month: CrowCollection.monthKey(for: .now), locale: isEnglish ? "en" : "es", finds: crowFinds,
                           curator: mockCurator),
            CrowCollection(month: CrowCollection.monthKey(for: previous), locale: isEnglish ? "en" : "es", finds: crowFindsPast),
        ]
    }

    static let crowFindsPast: [CrowFind] = [
        CrowFind(title: t("Los diques de los castores", "Beaver dams"),
                 thesis: t("Los castores construyen diques que inundan parte del valle y crean lagunas y humedales que después usan muchas otras especies.",
                           "Beavers build dams that flood part of the valley and create ponds and wetlands that many other species then use."),
                 principle: t("Quien cambia el lugar cambia lo que puede vivir en él.", "Whoever changes the place changes what can live in it."),
                 field: t("Naturaleza", "Nature"), source: nil),
        CrowFind(title: t("Las dos salas de Semmelweis", "Semmelweis's two wards"),
                 thesis: t("En el hospital de Viena, Ignaz Semmelweis vio que en la sala atendida por médicos morían muchas más madres que en la de parteras. Hizo lavar las manos con cloro antes de atender y las muertes bajaron.",
                           "At the Vienna hospital, Ignaz Semmelweis saw that far more mothers died in the ward run by doctors than in the one run by midwives. He had hands washed with chlorine before each delivery and deaths fell."),
                 principle: t("Comparar dos casos casi iguales deja ver la diferencia que importa.", "Comparing two nearly identical cases reveals the difference that matters."),
                 field: t("Medicina", "Medicine"), source: t("Ignaz Semmelweis, 1847", "Ignaz Semmelweis, 1847")),
        CrowFind(title: t("Los recortes de Matisse", "Matisse's cut-outs"),
                 thesis: t("Ya mayor, y con dificultades para pintar de pie después de una operación, Henri Matisse empezó a recortar papeles pintados con gouache y a componer sus obras con ellos.",
                           "Late in life, and finding it hard to paint standing up after an operation, Henri Matisse began cutting out papers painted with gouache and composing his works with them."),
                 principle: t("Cuando la herramienta de siempre se vuelve difícil, una más simple puede abrir otra obra.", "When the usual tool gets hard, a simpler one can open new work."),
                 field: t("Arte", "Art"), source: t("Henri Matisse", "Henri Matisse")),
        CrowFind(title: t("La cuerda que frena la línea", "The cord that stops the line"),
                 thesis: t("En las fábricas de Toyota cualquier operario puede tirar de una cuerda, el andon, para frenar la línea cuando ve un problema.",
                           "In Toyota's factories any worker can pull a cord, the andon, to stop the line when they see a problem."),
                 principle: t("Si cualquiera puede frenar, los problemas aparecen temprano.", "If anyone can stop the line, problems surface early."),
                 field: t("Industria", "Industry"), source: t("Sistema de producción de Toyota", "Toyota Production System")),
        CrowFind(title: t("Las Variaciones Goldberg", "The Goldberg Variations"),
                 thesis: t("En las Variaciones Goldberg, Bach escribe treinta variaciones sobre el bajo de un aria, y al final el aria vuelve tal cual.",
                           "In the Goldberg Variations, Bach writes thirty variations over the bass line of an aria, and at the end the aria returns unchanged."),
                 principle: t("Una base fija deja variar todo lo demás.", "A fixed base lets everything else vary."),
                 field: t("Música", "Music"), source: t("Johann Sebastian Bach", "Johann Sebastian Bach")),
        CrowFind(title: t("Diecisiete sonidos", "Seventeen sounds"),
                 thesis: t("El haiku japonés se escribe en diecisiete sonidos, repartidos en tres tramos de cinco, siete y cinco.",
                           "The Japanese haiku is written in seventeen sounds, split into three stretches of five, seven and five."),
                 principle: t("Un límite estricto obliga a quedarse con lo esencial.", "A strict limit forces you to keep only the essential."),
                 field: t("Literatura", "Literature"), source: nil),
    ]

    static let crowFinds: [CrowFind] = [
        CrowFind(title: t("El atajo de las hormigas", "The ants' shortcut"),
                 thesis: t("Las hormigas dejan un rastro de feromonas al ir y volver de la comida. Por el camino más corto van y vuelven más rápido, ese rastro se refuerza antes y la colonia termina usándolo.",
                           "Ants leave a pheromone trail as they go to food and back. On the shortest path they make the round trip faster, that trail gets reinforced sooner and the colony ends up using it."),
                 principle: t("Lo que se usa más se refuerza, y lo más corto se usa más.", "What gets used more gets reinforced, and the shortest gets used most."),
                 field: t("Naturaleza", "Nature"), source: nil),
        CrowFind(title: t("4′33″ de John Cage", "John Cage's 4′33″"),
                 thesis: t("En 4′33″, la obra de John Cage de 1952, el intérprete no toca ninguna nota: la música es lo que suena en la sala mientras tanto.",
                           "In 4′33″, John Cage's 1952 piece, the performer plays no notes: the music is whatever sounds in the room in the meantime."),
                 principle: t("Sacar lo que se espera hace escuchar lo que siempre estuvo.", "Removing what's expected makes you hear what was always there."),
                 field: t("Música", "Music"), source: t("John Cage, 1952", "John Cage, 1952")),
        CrowFind(title: t("El mapa del metro de Harry Beck", "Harry Beck's Tube map"),
                 thesis: t("En 1931 Harry Beck dibujó el mapa del metro de Londres sin respetar las distancias reales: solo líneas rectas, ángulos fijos y el orden de las estaciones.",
                           "In 1931 Harry Beck drew the London Underground map without keeping real distances: only straight lines, fixed angles and the order of the stations."),
                 principle: t("Para orientarse importa el orden de las conexiones, no la distancia real.", "To find your way, the order of the connections matters, not the real distance."),
                 field: t("Diseño", "Design"), source: t("Harry Beck, 1931", "Harry Beck, 1931")),
        CrowFind(title: t("La placa olvidada de Fleming", "Fleming's forgotten plate"),
                 thesis: t("En 1928 Alexander Fleming encontró una placa de bacterias contaminada por un hongo y, en vez de tirarla, notó que alrededor del hongo las bacterias no crecían. De ahí salió la penicilina.",
                           "In 1928 Alexander Fleming found a bacteria plate contaminated by a mold and, instead of throwing it out, noticed that no bacteria grew around the mold. Penicillin came from there."),
                 principle: t("Un error mirado con atención puede ser el hallazgo.", "A mistake looked at closely can be the discovery."),
                 field: t("Ciencia", "Science"), source: t("Alexander Fleming, 1928", "Alexander Fleming, 1928")),
        CrowFind(title: t("Sherezade deja la historia por la mitad", "Scheherazade stops halfway"),
                 thesis: t("En Las mil y una noches, Sherezade le cuenta al rey una historia cada noche y la deja sin terminar; él la mantiene con vida para saber cómo sigue.",
                           "In One Thousand and One Nights, Scheherazade tells the king a story each night and leaves it unfinished; he keeps her alive to find out what happens next."),
                 principle: t("Lo que queda sin terminar hace que el otro vuelva.", "What's left unfinished brings the other person back."),
                 field: t("Literatura", "Literature"), source: t("Las mil y una noches", "One Thousand and One Nights")),
        CrowFind(title: t("El óculo del Panteón", "The Pantheon's oculus"),
                 thesis: t("La cúpula del Panteón de Roma tiene en lo alto un óculo abierto, sin vidrio, y el círculo de sol que entra recorre el interior a lo largo del día.",
                           "The dome of the Pantheon in Rome has an open oculus at the top, with no glass, and the circle of sunlight that comes in travels across the interior through the day."),
                 principle: t("Un hueco bien puesto ordena todo el espacio.", "One well-placed opening organizes the whole space."),
                 field: t("Arquitectura", "Architecture"), source: t("Panteón de Roma", "Pantheon, Rome")),
    ]

    public static let project = Project(name: t("Canal de YouTube", "YouTube channel"), createdAt: daysAgo(4))
    /// El problema del proyecto con `-mockAim` (paso 99).
    public static let projectProblem = t("Que los videos se vean hasta el final", "Get people to watch the videos to the end")

    /// El cuerpo de un gancho de prueba con el formato de spark.v2: la idea en una oración y un ejemplo. Con un proyecto
    /// en la mira suma la prueba más chica ("Probala esta semana:").
    static func hookBody(_ a: Concept, _ b: Concept, project: Project? = nil) -> String {
        let english = Locale.current.language.languageCode?.identifier == "en"
        let idea = english
            ? "What makes “\(a.title.lowercased())” work can also shape “\(b.title.lowercased())”."
            : "Lo que hace funcionar “\(a.title.lowercased())” también puede ordenar “\(b.title.lowercased())”."
        let example = english
            ? "For example, \(lowerFirst(b.thesis))"
            : "Por ejemplo, \(lowerFirst(b.thesis))"
        guard let project else { return "\(idea) \(example)" }
        let test = english
            ? "Try it this week: one small piece for “\(project.name)”."
            : "Probala esta semana: una pieza chica para «\(project.name)»."
        return "\(idea) \(example) \(test)"
    }

    static func lowerFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.lowercased() + text.dropFirst()
    }

    public static let recentSparks: [Spark] = [
        Spark(
            conceptA: Concept(category: category("marketing"), title: t("Formato podcast", "Podcast format"),
                              thesis: t("Una conversación larga genera confianza que un anuncio no logra.", "A long conversation builds trust an ad never will."),
                              sourceType: .audio, createdAt: daysAgo(9)),
            conceptB: concepts[5],
            title: t("Podcast × ruinas", "Podcast × ruins"),
            body: t("Contar un lugar de arriba hacia abajo, una capa por vez, como quien excava. Por ejemplo, un podcast con un episodio por capa de la misma ciudad.", "Tell a place from the top down, one layer at a time, like someone digging. For example, a podcast with one episode per layer of the same city."),
            status: .saved,
            projectID: project.id,
            projectName: project.name,
            scheduledFor: Calendar.current.startOfDay(for: daysAgo(1)),
            createdAt: daysAgo(1),
            distancePercentile: 12
        ),
        Spark(
            conceptA: concepts[4],
            conceptB: concepts[6],
            title: t("Fermentación × interés compuesto", "Fermentation × compound interest"),
            body: t("Las ideas viejas rinden más si cada vuelta las mejora un poco en vez de reemplazarlas. Por ejemplo, un newsletter donde cada edición retoma una idea anterior y le suma algo.", "Old ideas pay off more when each pass improves them a little instead of replacing them. For example, a newsletter where each issue picks up an earlier idea and adds to it."),
            status: .revealed,
            scheduledFor: Calendar.current.startOfDay(for: daysAgo(2)),
            createdAt: daysAgo(2)
        ),
    ]

    /// Una segunda chispa guardada en la semana (`-mockWeekly`), para que el resumen tenga dos para comparar.
    public static let weeklySavedSpark = Spark(
        conceptA: concepts[0],
        conceptB: concepts[2],
        title: t("Escasez × ciclones", "Scarcity × cyclones"),
        body: t("La espera puede armar la comunidad antes de que empiece lo que se espera. Por ejemplo, un taller que abre recién cuando se anotan diez personas.", "The wait can build the community before the thing itself begins. For example, a workshop that only opens once ten people sign up."),
        status: .saved,
        scheduledFor: Calendar.current.startOfDay(for: daysAgo(3)),
        createdAt: daysAgo(3)
    )

    /// Ganchos guardados a lo largo del año, para Tu año en ganchos: uno picó y otro se guardó para el proyecto en la mira.
    public static let yearSparks: [Spark] = [
        yearSpark("e0000000-0000-0000-0000-000000000001", concepts[7], concepts[3], t("Micorrizas × code review", "Mycorrhizae × code review"),
                  t("Que cada revisión deje algo para el equipo, no solo para el cambio. Por ejemplo, una nota corta que queda en la guía cada vez que un PR enseña algo.", "Let every review leave something for the team, not just for the change. For example, a short note added to the guide whenever a PR teaches something."), days: 40),
        yearSpark("e0000000-0000-0000-0000-000000000002", concepts[1], concepts[4], t("Onda verde × fermentación", "Green wave × fermentation"),
                  t("Darle a cada etapa su tiempo justo para que la siguiente no espere. Por ejemplo, un calendario de publicación donde cada pieza reposa un día antes de pasar a la otra.", "Give each stage just the right time so the next one never waits. For example, a publishing calendar where each piece rests a day before moving on."), days: 75,
                  aimed: true),
        yearSpark("e0000000-0000-0000-0000-000000000003", concepts[6], concepts[5], t("Interés compuesto × ruinas", "Compound interest × ruins"),
                  t("Lo que se deja a la vista cada año se vuelve una capa que cuenta la historia. Por ejemplo, un archivo anual donde nada se borra, solo se suma.", "What you leave in sight each year becomes a layer that tells the story. For example, a yearly archive where nothing is deleted, only added."), days: 130),
        yearSpark("e0000000-0000-0000-0000-000000000004", concepts[2], concepts[7], t("Ciclones × micorrizas", "Cyclones × mycorrhizae"),
                  t("Separar lo que sirve sin frenar el flujo. Por ejemplo, una bandeja de entrada que se ordena sola por cuánto pesa cada mensaje.", "Separate what's useful without stopping the flow. For example, an inbox that sorts itself by how much each message weighs."), days: 190),
        yearSpark("e0000000-0000-0000-0000-000000000005", concepts[0], concepts[6], t("Escasez × interés compuesto", "Scarcity × compound interest"),
                  t("Poco, pero que rinda cada vez más. Por ejemplo, una sola clase por mes que retoma la anterior.", "Little, but paying off more each time. For example, a single class a month that picks up the last one."), days: 240),
        yearSpark("e0000000-0000-0000-0000-000000000006", concepts[5], concepts[1], t("Ruinas × onda verde", "Ruins × green wave"),
                  t("Recorrer un lugar al ritmo en que se fue armando. Por ejemplo, una visita guiada que avanza por épocas, sin frenar.", "Walk a place at the pace it was built. For example, a guided tour that moves through eras without stopping."), days: 300),
    ]

    /// Los que tuvieron "Sí, hice algo" (¡Picó!).
    public static let yearDoneSparkIDs: Set<Spark.ID> = [UUID(uuidString: "e0000000-0000-0000-0000-000000000003")!]

    private static func yearSpark(_ id: String, _ a: Concept, _ b: Concept, _ title: String, _ body: String, days: Double,
                                  aimed: Bool = false) -> Spark {
        Spark(id: UUID(uuidString: id)!, conceptA: a, conceptB: b, title: title, body: body, mode: .extra, status: .saved,
              aimedProject: aimed ? project.ref : nil, createdAt: daysAgo(days))
    }

    /// Diarias de días anteriores que nunca se abrieron (`-mockMissed`): cuatro, para ver que el repaso muestra tres.
    public static let missedSparks: [Spark] = [
        missed(concepts[0], concepts[4], t("Escasez × fermentación", "Scarcity × fermentation"),
               t("Lo que se hace esperar vale más cuando la espera se nota en el resultado. Por ejemplo, una edición limitada que sale solo cuando la idea fermentó lo suficiente.", "What makes you wait is worth more when the wait shows in the result. For example, a limited edition that only ships once the idea has fermented enough."), days: 3),
        missed(concepts[2], concepts[5], t("Ciclones × ruinas", "Cyclones × ruins"),
               t("Ordenar dejando que el peso de cada cosa la ubique sola. Por ejemplo, un archivo donde lo pesado cae al fondo y lo liviano queda arriba para revisar.", "Sort by letting each thing’s weight place it on its own. For example, an archive where the heavy stuff drops and the light stuff stays on top to review."), days: 4),
        missed(concepts[1], concepts[6], t("Semáforos × interés compuesto", "Traffic lights × compound interest"),
               t("Cumplir a tiempo hace que lo siguiente cueste menos, y eso se acumula. Por ejemplo, una lista de hábitos donde cada uno cumplido pone el próximo en verde.", "Doing things on time makes the next one cost less, and that adds up. For example, a habit list where each one done turns the next one green."), days: 5),
        missed(concepts[3], concepts[4], t("Code review × fermentación", "Code review × fermentation"),
               t("Un trabajo mejora si reposa antes de que alguien lo juzgue. Por ejemplo, un PR que se revisa recién al día siguiente, como una masa madre.", "Work gets better if it rests before anyone judges it. For example, a PR reviewed only the next day, like a sourdough starter."), days: 6),
    ]

    private static func missed(_ a: Concept, _ b: Concept, _ title: String, _ body: String, days: Double) -> Spark {
        Spark(conceptA: a, conceptB: b, title: title, body: body, status: .pending,
              scheduledFor: Calendar.current.startOfDay(for: daysAgo(days)), createdAt: daysAgo(days))
    }

    public static let plannerThread: [PlannerMessage] = [
        PlannerMessage(id: 1, role: .user, content: t("Armame un backlog para el primer mes.", "Build me a backlog for the first month."), createdAt: daysAgo(1)),
        PlannerMessage(id: 2, role: .assistant, content: t("1. Elegir la ciudad y 4 capas de excavación.\n2. Guion del episodio piloto.\n3. Grabar con un arqueólogo invitado.\n4. Publicar y medir retención al minuto 3.", "1. Pick the city and 4 excavation layers.\n2. Script the pilot episode.\n3. Record with a guest archaeologist.\n4. Publish and measure retention at minute 3."), createdAt: daysAgo(1)),
    ]

    public static let quota: SparkQuota = SparkQuota(
        available: 1,
        total: 1,
        refillsAt: nextOccurrence(of: .default),
        conceptsUntilExtra: 3
    )

    /// Los tres cuartos de Disney sin modelo, con la misma lógica que el proveedor local del backend:
    /// avanza por respuestas en cada cuarto (Soñador 3, Realista 2, Crítico 3) y cierra con la síntesis.
    static func disneyReply(history: [PlannerMessage], to text: String) -> String {
        var current: PlannerRoom?
        var turns: [PlannerRoom: Int] = [:]
        var lastCounted: PlannerRoom?
        for message in history {
            if message.role == .assistant {
                // Un pedido de lente no cuenta como respuesta del cuarto.
                if message.lens != nil, let lastCounted { turns[lastCounted, default: 0] -= 1 }
                lastCounted = nil
                current = message.room ?? current
            } else if let current {
                turns[current, default: 0] += 1
                lastCounted = current
            }
        }
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let skip = ["siguiente cuarto", "pasemos", "pasamos"].contains { folded.contains($0) }
        func answers(_ room: PlannerRoom) -> Int { (turns[room] ?? 0) + (current == room ? 1 : 0) }
        func mark(_ room: PlannerRoom, _ body: String) -> String { "[[room:\(room.rawValue)]]\n\n" + body }

        switch current {
        case nil:
            return mark(.dreamer, "Entramos al cuarto del Soñador. Imaginá que este gancho funciona por completo: sin presupuesto, sin reglas y sin nadie que diga que no. ¿Cómo se ve? ¿Quién lo usa y qué cambia en su día?")
        case .dreamer where !skip && answers(.dreamer) == 1:
            return mark(.dreamer, "Ahora más grande: ¿qué pasa si en vez de unas pocas personas lo usa todo un país?")
        case .dreamer where !skip && answers(.dreamer) == 2:
            return mark(.dreamer, "Una vez más, sin techo: si dentro de diez años esto fuera lo primero que la gente piensa cuando escucha la idea, ¿cómo sería?")
        case .dreamer:
            return mark(.realist, "Pasamos al cuarto del Realista. Para volver real ese sueño: ¿cuáles son los pasos, qué gente hace falta, cuánta plata y qué es lo primero que tiene que pasar?")
        case .realist where !skip && answers(.realist) == 1:
            return mark(.realist, "Bajemos lo primero a tierra: ¿qué podés hacer esta semana, con lo que ya tenés, para que eso pase?")
        case .realist:
            return mark(.critic, "Pasamos al cuarto del Crítico. Primera pregunta: ¿qué le falta a esto?")
        case .critic where !skip && answers(.critic) == 1:
            return mark(.critic, "Segunda: ¿qué puede salir mal?")
        case .critic where !skip && answers(.critic) == 2:
            return mark(.critic, "Última: ¿quién odiaría esto, y por qué?")
        case .instinct:
            // Solo del método v3; en el v2 no hay marca de este cuarto, pero si aparece sigue al Crítico.
            return mark(.critic, "Pasamos al cuarto del Crítico. Primera pregunta: ¿qué le falta a esto?")
        case .critic:
            let least = [PlannerRoom.dreamer, .realist, .critic].min { (turns[$0] ?? 0) < (turns[$1] ?? 0) } ?? .dreamer
            let names: [PlannerRoom: String] = [.dreamer: "Soñador", .realist: "Realista", .critic: "Crítico"]
            return mark(.plan, """
            **El sueño**: que este gancho sea lo que todos usan sin pensarlo.

            **El plan**:
            1. Esta semana: probar la versión más chica con 3 personas.
            2. Armar el mecanismo central con el primer hallazgo.
            3. Sumar el segundo como el detalle que lo hace distinto.
            4. Medir si vuelven solos.
            5. Decidir qué se corta y qué crece.

            **Los tres agujeros**:
            - Falta saber quién lo pide hoy. Arreglo: hablar con cinco personas antes de construir.
            - Puede salir caro. Arreglo: hacerlo a mano la primera vez.
            - Lo odiarían quienes viven del sistema actual. Arreglo: sumarlos como aliados desde el paso 1.

            **El cuarto que salteás**: el \(names[least] ?? "Soñador"). Volvé ahí la próxima vez antes de pasar al siguiente.
            """)
        case .plan:
            return mark(.plan, "Elegí una sola cosa del plan para esta semana y medí si cambia algo.")
        }
    }

    /// Las dos preguntas fijas del Crítico v3 y el banco del oficio (las mismas que planner.v3 en el backend).
    static let criticFixed = [
        "¿Cuál es el insight detrás de esto, la verdad que la gente siente y nadie dice? Si todavía no lo ves, puede que por ahora sea una observación.",
        "¿Responde a un problema real de alguien, y de quién?",
    ]
    static let criticBank = [
        "¿Qué la hace distinta de lo que ya hace su categoría?",
        "¿Se puede contar en una frase a alguien que no sabe nada del tema?",
        "¿Da para muchas piezas o se agota en una?",
        "¿A quién le consultarías antes de seguir, y qué te diría?",
        "¿En qué momento puede decepcionar a quien la prueba?",
        "¿Qué parte podrías sacar y seguiría funcionando?",
        "¿Qué tendría que ser cierto para que funcione?",
    ]

    /// El método v3 sin modelo, con la misma lógica que el proveedor local del backend: núcleo de la idea, Soñador con
    /// empujón y versiones opuestas, Realista en dos preguntas, "Tu opinión" (no se saltea) y el Crítico con dos fijas
    /// y una del banco. La síntesis retoma lo que dijo la persona en "Tu opinión".
    static func disneyV3Reply(history: [PlannerMessage], to text: String, threadID: String) -> String {
        var current: PlannerRoom?
        var turns: [PlannerRoom: Int] = [:]
        var lastCounted: PlannerRoom?
        var instinctPending: String?
        var instinct: String?
        var asked = false
        for message in history {
            if message.role == .assistant {
                if message.lens != nil {
                    if let lastCounted { turns[lastCounted, default: 0] -= 1 }
                    lastCounted = nil
                    continue
                }
                lastCounted = nil
                if let pending = instinctPending, message.room != .instinct { instinct = pending }
                instinctPending = nil
                asked = message.room == .instinct
                current = message.room ?? current
            } else {
                if let current {
                    turns[current, default: 0] += 1
                    lastCounted = current
                }
                if asked { instinctPending = message.content }
            }
        }
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let skip = ["siguiente cuarto", "pasemos", "pasamos"].contains { folded.contains($0) }
        func answers(_ room: PlannerRoom) -> Int { (turns[room] ?? 0) + (current == room ? 1 : 0) }
        func mark(_ room: PlannerRoom, _ body: String) -> String { "[[room:\(room.rawValue)]]\n\n" + body }
        let askInstinct = mark(.instinct, "Antes de pasar al Crítico: en una línea, ¿qué te parece tu idea, así como te sale?")
        // Estable por hilo, como criticBankQuestion en el backend (hashValue cambia en cada arranque: no sirve).
        let bank = criticBank[threadID.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF } % criticBank.count]

        switch current {
        case nil:
            return mark(.dreamer, """
            **La idea en una frase**: un podcast que baja una capa de la ciudad por episodio.
            **Qué toma de cada hallazgo**: del primero, que lo de abajo explica lo de arriba; del segundo, que contar por capítulos retiene.

            Entramos al cuarto del Soñador. Si esto funcionara por completo, sin presupuesto ni nadie que diga que no, ¿cómo se vería un día cualquiera de quien lo usa?
            """)
        case .dreamer where !skip && answers(.dreamer) == 1:
            return mark(.dreamer, "Ahora más grande: si en vez de unas pocas personas lo usara todo un país, ¿qué parte se volvería enorme?")
        case .dreamer where !skip && answers(.dreamer) == 2:
            return mark(.dreamer, "Ahora dos versiones opuestas que cambien una sola cosa, por ejemplo para quién es: ¿cómo sería la versión para chicos y cómo la versión para expertos?")
        case .dreamer:
            return mark(.realist, "Pasamos al cuarto del Realista. Para que pase, ¿qué es lo primero que tiene que ocurrir, con qué gente y con qué plata?")
        case .realist where !skip && answers(.realist) == 1:
            return mark(.realist, "Bajemos eso a esta semana: ¿qué podés hacer con lo que ya tenés para que arranque?")
        case .realist:
            return askInstinct
        case .instinct where skip:
            return askInstinct
        case .instinct:
            return mark(.critic, "Gracias. Pasamos al cuarto del Crítico. Primera pregunta: \(criticFixed[0])")
        case .critic where !skip && answers(.critic) == 1:
            return mark(.critic, "Segunda: \(criticFixed[1])")
        case .critic where !skip && answers(.critic) == 2:
            return mark(.critic, "Última: \(bank)")
        case .critic:
            let least = [PlannerRoom.dreamer, .realist, .critic].min { (turns[$0] ?? 0) < (turns[$1] ?? 0) } ?? .dreamer
            let names: [PlannerRoom: String] = [.dreamer: "Soñador", .realist: "Realista", .critic: "Crítico"]
            let instinctLine = instinct.map {
                "**Tu instinto**: antes del Crítico dijiste «\($0.trimmingCharacters(in: .whitespacesAndNewlines))». Lo que contestaste después lo matiza, no lo contradice."
            } ?? "**Tu instinto**: no lo dijiste antes del Crítico."
            return mark(.plan, """
            **El sueño**: que este gancho sea algo que todos usan sin pensarlo.

            **El plan**:
            1. Esta semana: probar la versión más chica con 3 personas.
            2. Armar el mecanismo central con el primer hallazgo.
            3. Sumar el segundo como el detalle que lo hace distinto.
            4. Medir si vuelven solos.
            5. Decidir qué se corta y qué crece.

            **Los tres agujeros**:
            - El insight todavía lo tenés que nombrar vos. Arreglo: escuchar a cinco personas antes de construir.
            - No está claro de quién es el problema. Arreglo: elegir una sola persona y diseñar para ella.
            - La pregunta del banco quedó abierta. Arreglo: volver a ella después de la primera prueba.

            \(instinctLine)

            **El cuarto que salteás**: el \(names[least] ?? "Soñador"). Volvé ahí la próxima vez antes de pasar al siguiente.
            """)
        case .plan:
            return mark(.plan, "Elegí una sola cosa del plan para esta semana y medí si cambia algo.")
        }
    }

    /// Las lentes con el formato de planner_lens.v2 (mismos títulos que el proveedor local del backend).
    static func lensReply(_ lens: PlannerLens, mode: PlannerMode) -> String {
        let body = switch lens {
        case .businessModel: """
            **Para quién**: quien hoy resuelve a mano lo que toca el primer hallazgo y lo sufre cada semana.
            **El problema**: hay algo valioso en esa idea y hoy no hay una forma simple de aprovecharlo.
            **La propuesta**: este gancho, una forma de usar eso con la regla del segundo hallazgo.
            **Por qué estos dos hallazgos**: uno pone el mecanismo y el otro el detalle que lo hace distinto. Juntos son difíciles de copiar.
            **Cómo llega**: una comunidad donde ya estén esas personas, un contenido que muestre el cruce y el boca a boca de las primeras diez.
            **Cómo cobra**: suscripción mensual que paga quien lo usa. Precio: supuesto a validar.
            **Qué cuesta**: tu tiempo para armar la primera versión y para hablar con las primeras personas.
            **El experimento**: ofrecerlo a cinco personas esta semana, a mano, y ver si alguna paga o deja una seña.
            """
        case .plot: """
            **Logline**: alguien que vive según el primer hallazgo descubre el segundo y tiene que elegir entre los dos antes de perder lo que más quiere.
            **El mundo**: un lugar chico, hoy, donde todos hacen las cosas como siempre.
            **Protagonista**: quiere que todo siga igual; necesita, aunque no lo sepa, que algo cambie.
            **El conflicto**: la regla del segundo hallazgo choca con todo lo que conoce.
            **Tres actos**:
            1. Planteo: la vida ordenada y la primera grieta.
            2. Confrontación: prueba la regla nueva y le sale caro.
            3. Desenlace: encuentra la forma de hacer las dos cosas a la vez.
            **El giro**: lo que parecía la amenaza era la otra mitad de la idea.
            **Primera escena**: abre en un día cualquiera, con un gesto repetido mil veces. Esta vez, algo no encaja.
            """
        case .post: """
            **Primera línea**: Junté dos ideas que no tenían nada que ver y no me lo esperaba.
            **El post**: Hace un tiempo guardé una idea sobre cómo las ciudades esconden capas de historia.

            Hace poco guardé otra sobre por qué una historia por capítulos retiene más que un dato suelto.

            Cruzándolas salió esto: un podcast que baja una capa de la ciudad por episodio.

            Todavía no sé si funciona, pero esta semana lo voy a probar en chico.
            **Cierre**: ¿Qué dos ideas tuyas, que no tienen nada que ver, cruzarías?
            **Otras dos primeras líneas**:
            - Dos ideas que no tenían nada que ver, y una tercera que no puedo dejar de pensar.
            - ¿Qué pasa si mirás un podcast con los ojos de un arqueólogo?
            """
        case .threePlaces: """
            **Lugar 1**: un producto. El gancho como algo que se usa todos los días; lo del primer hallazgo es lo que se toca.
            **Lugar 2**: un evento. Una noche donde la gente vive la regla del segundo hallazgo en el cuerpo, no en una pantalla.
            **Lugar 3**: una pieza de contenido. Una serie corta que muestra el cruce con un caso por semana.
            **Dónde se sostiene mejor**: en el evento la idea sigue siendo la misma sin forzarla; en el producto se achica a una función. Si solo funcionara en uno, sería una ejecución y no una idea.
            """
        case .pitch: """
            **La historia en 5 líneas**:
            1. Había una vez gente que vivía según el primer hallazgo.
            2. Todos los días hacían lo mismo, aunque algo no cerraba.
            3. Hasta que un día alguien probó la regla del segundo hallazgo.
            4. Por eso nació este gancho.
            5. Hasta que finalmente lo raro pasó a ser lo normal.
            **Las tres objeciones**:
            - «Ya existe algo parecido.» Respuesta: lo que existe toma uno de los dos hallazgos; esto toma los dos.
            - «¿Quién lo pide?» Respuesta: todavía es un supuesto a validar con cinco personas esta semana.
            - «Sale caro.» Respuesta: la primera versión se hace a mano, sin construir nada.
            **La frase para cerrar**: lo que pasa cuando dos ideas que no tenían nada que ver se cruzan.
            """
        }
        let deep = mode == .deep && lens != .post && lens != .pitch
            ? "\n\nPara la versión larga: elegí una sola pieza de esto y bajala a una prueba de esta semana."
            : ""
        return "[[lens:\(lens.rawValue)]]\n\n" + body + deep
    }

    static func plannerReply(to text: String, mode: PlannerMode) -> String {
        mode == .deep
            ? "Plan en tres etapas. Primero, validá el problema con 5 personas. Segundo, armá la versión más chica que lo resuelva en una semana. Tercero, medí si vuelven solos. El riesgo principal: que la idea sea linda pero nadie la necesite hoy."
            : "Buena pregunta. Arrancaría por lo más chico que puedas probar esta semana y lo mediría con una sola métrica."
    }

    static func normalized(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Próxima vez que llega la hora de la chispa, hoy o mañana.
    public static func nextOccurrence(of time: SparkTime, after now: Date = .now, calendar: Calendar = .current) -> Date {
        let today = calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: now) ?? now
        return today > now ? today : calendar.date(byAdding: .day, value: 1, to: today) ?? today
    }
}
#endif
