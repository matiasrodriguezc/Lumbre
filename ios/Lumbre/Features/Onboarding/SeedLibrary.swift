import Foundation
import LumbreCore

/// Biblioteca de hallazgos de ejemplo para el onboarding corto (auditoría G1, flag `short_onboarding`): seis por
/// campo, para elegir de un toque en vez de escribir. Salen del pool curado del set de evaluación
/// (`backend/eval/concepts.v1.json`), que tiene autor o fuente en cada uno: no se suman afirmaciones sin respaldo.
/// Cada uno se guarda como un hallazgo de texto, con su campo como categoría.
struct LibrarySeed: Identifiable, Hashable {
    /// Estable entre idiomas: `campo-n`.
    let id: String
    let title: String
    let thesis: String
}

struct LibraryField: Identifiable, Hashable {
    /// `nature`, `psychology`…: estable entre idiomas.
    let id: String
    /// El nombre del campo, que es también la categoría del hallazgo.
    let name: String
    let seeds: [LibrarySeed]
}

enum SeedLibrary {
    /// Los campos que van primero para cada perfil; después, el resto, para que haya choque entre mundos.
    static func fields(for profiles: [CreativeProfile]) -> [LibraryField] {
        var order: [String] = profiles.flatMap { profile -> [String] in
            switch profile {
            case .software: ["software", "psychology"]
            case .content: ["writing", "art"]
            case .business: ["business", "psychology"]
            case .design: ["design", "art"]
            case .curiosity: ["nature", "history"]
            }
        }
        for field in all.map(\.id) where !order.contains(field) {
            order.append(field)
        }
        var seen = Set<String>()
        return order.filter { seen.insert($0).inserted }.compactMap { id in all.first { $0.id == id } }
    }

    static func seed(_ id: LibrarySeed.ID) -> (LibrarySeed, LibraryField)? {
        for field in all {
            if let seed = field.seeds.first(where: { $0.id == id }) { return (seed, field) }
        }
        return nil
    }

    /// Guarda un hallazgo de ejemplo en la Colección con su título curado. La captura arma el título con las primeras
    /// palabras de la idea (y a un invitado nadie se lo mejora), así que después se le pone el del ejemplo.
    static func save(_ seed: LibrarySeed, in field: LibraryField, api: any LumbreAPI) async throws {
        try await saveCurated(title: seed.title, thesis: seed.thesis, category: field.name, api: api)
    }

    /// El mismo camino para cualquier hallazgo curado (también Lo que juntó el cuervo): se captura como texto y
    /// después se le pone el título curado y, si lo trae, el principio.
    /// Con `crowFind`, el servidor lo guarda como está en la colección, y solo durante su mes.
    static func saveCurated(title: String, thesis: String, category: String, principle: String? = nil,
                            crowFind: CrowFindRef? = nil, api: any LumbreAPI) async throws {
        let result = try await api.capture(CaptureRequest(thesis: thesis, category: category, source: .text, sourceTitle: title,
                                                          crowFind: crowFind))
        let current = result.concepts.first
        let needsTitle = current?.title != title
        let needsPrinciple = principle != nil && current?.principle != principle
        if needsTitle || needsPrinciple {
            _ = try? await api.updateConcept(id: result.conceptID, ConceptUpdate(title: needsTitle ? title : nil,
                                                                                principle: needsPrinciple ? principle : nil))
        }
    }

    static var all: [LibraryField] {
        [
            LibraryField(id: "nature", name: String(localized: "Naturaleza"), seeds: [
                LibrarySeed(id: "nature-1", title: String(localized: "Quorum sensing bacteriano"),
                            thesis: String(localized: "Algunas bacterias liberan moléculas señal y solo encienden ciertos genes, como los de la bioluminiscencia, cuando la concentración indica que son muchas.")),
                LibrarySeed(id: "nature-2", title: String(localized: "Criptobiosis del tardígrado"),
                            thesis: String(localized: "Ante la sequía, el tardígrado pierde casi toda su agua, frena el metabolismo y puede revivir años después al rehidratarse.")),
                LibrarySeed(id: "nature-3", title: String(localized: "Especies pioneras"),
                            thesis: String(localized: "Después de un incendio, las primeras plantas que crecen preparan el suelo y la sombra para las especies que las van a reemplazar.")),
                LibrarySeed(id: "nature-4", title: String(localized: "Guías de néctar ultravioletas"),
                            thesis: String(localized: "Muchas flores tienen dibujos que solo se ven en ultravioleta y que guían a las abejas hasta el néctar.")),
                LibrarySeed(id: "nature-5", title: String(localized: "El panal hexagonal"),
                            thesis: String(localized: "Las celdas hexagonales del panal dividen el espacio usando la menor cantidad de cera, algo que Thomas Hales demostró en 1999.")),
                LibrarySeed(id: "nature-6", title: String(localized: "Ecolocalización de murciélagos"),
                            thesis: String(localized: "Los murciélagos emiten chillidos y, por el eco que vuelve, saben la distancia y la forma de lo que tienen adelante.")),
            ]),
            LibraryField(id: "psychology", name: String(localized: "Psicología"), seeds: [
                LibrarySeed(id: "psychology-1", title: String(localized: "Estado de flujo"),
                            thesis: String(localized: "Mihály Csíkszentmihályi describió el flujo como la concentración total que aparece cuando el desafío está a la altura de la habilidad.")),
                LibrarySeed(id: "psychology-2", title: String(localized: "Residuo de atención"),
                            thesis: String(localized: "Sophie Leroy mostró que al saltar de una tarea a otra parte de la atención se queda pegada en la anterior y baja el rendimiento.")),
                LibrarySeed(id: "psychology-3", title: String(localized: "Regla del pico y el final"),
                            thesis: String(localized: "Kahneman encontró que juzgamos una experiencia por su momento más intenso y por cómo terminó, no por el promedio.")),
                LibrarySeed(id: "psychology-4", title: String(localized: "El premortem de Gary Klein"),
                            thesis: String(localized: "Gary Klein propone que, antes de arrancar un proyecto, el equipo imagine que ya fracasó y escriba por qué pasó.")),
                LibrarySeed(id: "psychology-5", title: String(localized: "Efecto IKEA"),
                            thesis: String(localized: "Las personas valoran más un mueble que armaron ellas mismas que uno idéntico que les dieron armado.")),
                LibrarySeed(id: "psychology-6", title: String(localized: "Aversión a la pérdida"),
                            thesis: String(localized: "Kahneman y Tversky mostraron que perder algo duele más o menos el doble de lo que alegra ganar algo del mismo valor.")),
            ]),
            LibraryField(id: "history", name: String(localized: "Historia"), seeds: [
                LibrarySeed(id: "history-1", title: String(localized: "Código Morse y frecuencia"),
                            thesis: String(localized: "El código Morse asignó los códigos más cortos a las letras más usadas en inglés, como la E, que es un solo punto.")),
                LibrarySeed(id: "history-2", title: String(localized: "Contabilidad por partida doble"),
                            thesis: String(localized: "La partida doble, que Luca Pacioli describió en 1494, registra cada movimiento dos veces para que los errores salten solos.")),
                LibrarySeed(id: "history-3", title: String(localized: "Señales viales de Kinneir y Calvert"),
                            thesis: String(localized: "Jock Kinneir y Margaret Calvert diseñaron las señales viales británicas con minúsculas porque la forma de la palabra se reconoce mejor a velocidad.")),
                LibrarySeed(id: "history-4", title: String(localized: "Los talleres de la Bauhaus"),
                            thesis: String(localized: "En la primera Bauhaus cada taller tenía dos maestros: un artista que enseñaba la forma y un artesano que enseñaba el oficio.")),
                LibrarySeed(id: "history-5", title: String(localized: "El cronómetro de Harrison"),
                            thesis: String(localized: "El problema de medir la longitud en el mar lo resolvió John Harrison, un carpintero y relojero, mientras los astrónomos buscaban la respuesta en el cielo.")),
                LibrarySeed(id: "history-6", title: String(localized: "Origen de la cuarentena"),
                            thesis: String(localized: "La palabra cuarentena viene de los cuarenta días que Venecia hacía esperar a los barcos durante las epidemias de peste.")),
            ]),
            LibraryField(id: "business", name: String(localized: "Negocios"), seeds: [
                LibrarySeed(id: "business-1", title: String(localized: "Ley de Goodhart"),
                            thesis: String(localized: "Cuando una medida se convierte en objetivo deja de ser una buena medida, porque la gente empieza a optimizar el número.")),
                LibrarySeed(id: "business-2", title: String(localized: "Paradoja de Jevons"),
                            thesis: String(localized: "William Jevons notó que las máquinas de vapor más eficientes no redujeron el consumo de carbón en Inglaterra: lo aumentaron.")),
                LibrarySeed(id: "business-3", title: String(localized: "Efecto señuelo"),
                            thesis: String(localized: "Dan Ariely mostró que agregar una suscripción que casi nadie elegiría cambiaba cuál de las otras opciones compraba la gente.")),
                LibrarySeed(id: "business-4", title: String(localized: "Memos de seis páginas"),
                            thesis: String(localized: "En las reuniones directivas de Amazon no se usan diapositivas: se empieza leyendo en silencio un memo narrativo de seis páginas.")),
                LibrarySeed(id: "business-5", title: String(localized: "Hacer cosas que no escalan"),
                            thesis: String(localized: "Paul Graham aconseja que una startup consiga sus primeros usuarios a mano, uno por uno, aunque no sea sostenible.")),
                LibrarySeed(id: "business-6", title: String(localized: "El milkshake de Christensen"),
                            thesis: String(localized: "Clayton Christensen descubrió que muchos compraban milkshakes a la mañana para hacer más llevadero el viaje al trabajo.")),
            ]),
            LibraryField(id: "design", name: String(localized: "Diseño"), seeds: [
                LibrarySeed(id: "design-1", title: String(localized: "Puertas de Norman"),
                            thesis: String(localized: "Hay puertas con manijas que invitan a tirar cuando hay que empujar, y la gente se equivoca aunque haya un cartel.")),
                LibrarySeed(id: "design-2", title: String(localized: "Menos, pero mejor"),
                            thesis: String(localized: "Dieter Rams sostenía que un buen producto es discreto como una herramienta y deja lugar a quien lo usa.")),
                LibrarySeed(id: "design-3", title: String(localized: "Ojos en la calle"),
                            thesis: String(localized: "Jane Jacobs observó que las veredas con comercios y gente a toda hora son más seguras porque siempre hay alguien mirando.")),
                LibrarySeed(id: "design-4", title: String(localized: "Capas de un edificio"),
                            thesis: String(localized: "Stewart Brand describe los edificios en capas que cambian a distinta velocidad: terreno, estructura, fachada, instalaciones, distribución y muebles.")),
                LibrarySeed(id: "design-5", title: String(localized: "Torres de viento persas"),
                            thesis: String(localized: "Las torres de viento de Irán captan la brisa en lo alto y la bajan a la casa, enfriándola sin gastar energía.")),
                LibrarySeed(id: "design-6", title: String(localized: "El efecto rampa"),
                            thesis: String(localized: "Las rampas en las esquinas se hicieron para sillas de ruedas y hoy las usan cochecitos, valijas, bicicletas y repartidores.")),
            ]),
            LibraryField(id: "software", name: String(localized: "Software"), seeds: [
                LibrarySeed(id: "software-1", title: String(localized: "Ley de Conway"),
                            thesis: String(localized: "Los sistemas que diseña una organización terminan copiando la estructura de comunicación de los equipos que los construyen.")),
                LibrarySeed(id: "software-2", title: String(localized: "Separar deploy de lanzamiento"),
                            thesis: String(localized: "Con feature flags el código se sube apagado y después se prende de a poco para un porcentaje creciente de usuarios.")),
                LibrarySeed(id: "software-3", title: String(localized: "Debugging con patito de goma"),
                            thesis: String(localized: "Explicarle el código línea por línea a un patito de goma suele revelar el error antes de terminar la explicación.")),
                LibrarySeed(id: "software-4", title: String(localized: "Deuda técnica"),
                            thesis: String(localized: "Ward Cunningham comparó los atajos en el código con una deuda: ahorran tiempo hoy y cobran intereses en cada cambio futuro.")),
                LibrarySeed(id: "software-5", title: String(localized: "El nivel 1-1 de Mario"),
                            thesis: String(localized: "El primer nivel de Super Mario Bros. enseña a saltar, esquivar y agarrar hongos sin una sola línea de texto.")),
                LibrarySeed(id: "software-6", title: String(localized: "Coyote time"),
                            thesis: String(localized: "Muchos juegos de plataformas dejan saltar unos instantes después de haber salido del borde, y el jugador ni lo nota.")),
            ]),
            LibraryField(id: "writing", name: String(localized: "Escritura"), seeds: [
                LibrarySeed(id: "writing-1", title: String(localized: "La teoría del iceberg"),
                            thesis: String(localized: "Hemingway sostenía que si el escritor conoce bien lo que omite, el lector siente esas partes como si estuvieran escritas.")),
                LibrarySeed(id: "writing-2", title: String(localized: "Primeros borradores malos"),
                            thesis: String(localized: "Anne Lamott defiende escribir primeros borradores malos a propósito, porque sin ellos no hay material para corregir.")),
                LibrarySeed(id: "writing-3", title: String(localized: "La pirámide invertida"),
                            thesis: String(localized: "En la noticia periodística clásica lo más importante va primero y los detalles después, en orden decreciente.")),
                LibrarySeed(id: "writing-4", title: String(localized: "Franklin reescribe el Spectator"),
                            thesis: String(localized: "Benjamin Franklin aprendió a escribir resumiendo ensayos del Spectator, reescribiéndolos días después y comparándolos con el original.")),
                LibrarySeed(id: "writing-5", title: String(localized: "Las fórmulas homéricas"),
                            thesis: String(localized: "Milman Parry mostró que los epítetos repetidos de Homero eran piezas listas que permitían a los aedos componer versos en vivo.")),
                LibrarySeed(id: "writing-6", title: String(localized: "Regla de los 180 grados"),
                            thesis: String(localized: "En una escena de diálogo la cámara se queda de un lado de una línea imaginaria para que el público no pierda quién mira a quién.")),
            ]),
            LibraryField(id: "art", name: String(localized: "Arte"), seeds: [
                LibrarySeed(id: "art-1", title: String(localized: "Estrategias oblicuas de Eno"),
                            thesis: String(localized: "Brian Eno y Peter Schmidt crearon un mazo de cartas con consignas raras para sacar una sesión de grabación de un bloqueo.")),
                LibrarySeed(id: "art-2", title: String(localized: "Orquesta sin director"),
                            thesis: String(localized: "La Orquesta de Cámara Orpheus toca sin director: los músicos rotan quién lidera según la obra.")),
                LibrarySeed(id: "art-3", title: String(localized: "La fundamental ausente"),
                            thesis: String(localized: "Aunque un parlante chico no reproduzca la nota grave de un bajo, el oído la escucha igual a partir de sus armónicos.")),
                LibrarySeed(id: "art-4", title: String(localized: "Las series de Monet"),
                            thesis: String(localized: "Monet pintó la misma catedral de Ruan y las mismas parvas de heno decenas de veces, a distintas horas y estaciones.")),
                LibrarySeed(id: "art-5", title: String(localized: "Kintsugi, la grieta dorada"),
                            thesis: String(localized: "El kintsugi japonés repara la cerámica rota con laca y polvo de oro, y deja la grieta a la vista en vez de esconderla.")),
                LibrarySeed(id: "art-6", title: String(localized: "Pentimentos bajo la pintura"),
                            thesis: String(localized: "Las radiografías de cuadros antiguos muestran figuras borradas y posturas corregidas debajo de la pintura final.")),
            ]),
            LibraryField(id: "cooking", name: String(localized: "Cocina"), seeds: [
                LibrarySeed(id: "cooking-1", title: String(localized: "La brigada de Escoffier"),
                            thesis: String(localized: "Auguste Escoffier organizó la cocina en partidas con un responsable cada una, para que las partes de un plato se preparen en paralelo.")),
                LibrarySeed(id: "cooking-2", title: String(localized: "Probar mientras se cocina"),
                            thesis: String(localized: "Los cocineros prueban la comida durante toda la cocción y ajustan sal, ácido o fuego antes de servir, no después.")),
                LibrarySeed(id: "cooking-3", title: String(localized: "Fermentación en frío"),
                            thesis: String(localized: "Dejar la masa de pan en la heladera durante la noche hace la fermentación más lenta y le da más sabor.")),
                LibrarySeed(id: "cooking-4", title: String(localized: "Nixtamalización del maíz"),
                            thesis: String(localized: "Cocinar el maíz con cal libera la niacina; cuando Europa adoptó el maíz sin esa técnica aparecieron epidemias de pelagra.")),
                LibrarySeed(id: "cooking-5", title: String(localized: "Ceviche sin fuego"),
                            thesis: String(localized: "En el ceviche el jugo de limón cambia las proteínas del pescado y lo vuelve opaco y firme, como si se hubiera cocinado.")),
                LibrarySeed(id: "cooking-6", title: String(localized: "Una pizca de sal en lo dulce"),
                            thesis: String(localized: "Una pizca de sal en un postre baja el amargor y hace que lo dulce se sienta más claro.")),
            ]),
        ]
    }
}
