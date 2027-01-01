import Foundation
import LumbreCore

/// El texto de cada lección de El oficio (flag `craft_levels`), en el catálogo (`copy.json`, pantalla `oficio`).
/// Escritas en nuestras palabras a partir de `docs/diseno-app.md`: una idea y un ejercicio chico por lección, hasta 120
/// palabras. Sin citas inventadas ni cifras; cuando la idea viene de alguien con nombre, se dice en una línea.
struct CraftLessonCopy {
    let title: String
    let paragraphs: [String]
    /// De dónde sale la idea, si tiene autor.
    let source: String?
    let exercise: String
    /// El botón que lleva al lugar donde se hace.
    let action: String
}

extension CraftLesson {
    var copy: CraftLessonCopy {
        switch self {
        case .rawMaterial:
            CraftLessonCopy(
                title: String(localized: "Juntá material crudo"),
                paragraphs: [
                    String(localized: "Una idea nueva casi nunca sale de la nada: sale de juntar cosas que ya existen. Por eso el primer paso no es pensar, es juntar."),
                    String(localized: "Hay dos clases de material. El específico: tu trabajo y tu problema. Y el general: todo lo demás que te llama la atención. El general es el que más se descuida y el que más sorprende cuando se cruza. No hace falta que sirva para algo hoy."),
                ],
                source: String(localized: "Los dos materiales son de James Webb Young, en A Technique for Producing Ideas (1940)."),
                exercise: String(localized: "Guardá un hallazgo de algo que no tenga nada que ver con lo que hacés."),
                action: String(localized: "Capturar"))
        case .principle:
            CraftLessonCopy(
                title: String(localized: "El principio detrás del hallazgo"),
                paragraphs: [
                    String(localized: "Un hallazgo vale por lo que se puede llevar a otro lado. El dato suelto sirve poco: «las abejas hacen celdas hexagonales». El principio viaja: «con la forma justa se gasta menos material»."),
                    String(localized: "Ver esa relación es buena parte del oficio: sacar la regla general de un caso y probarla en otro. Cada hallazgo de tu colección tiene su principio. No es sagrado: si lo decís mejor con tus palabras, cambialo."),
                ],
                source: String(localized: "Que las ideas dependen de ver relaciones es de James Webb Young."),
                exercise: String(localized: "Abrí un hallazgo y reescribí su principio con tus palabras."),
                action: String(localized: "Ir a la Colección"))
        case .distantFields:
            CraftLessonCopy(
                title: String(localized: "Cruzar mundos lejanos"),
                paragraphs: [
                    String(localized: "Si juntás dos cosas del mismo campo, lo que sale probablemente ya se le ocurrió a alguien. Si vienen de mundos lejanos, aparece lo raro. Pero si todo es lejano, la idea queda sin piso."),
                    String(localized: "Lo que mejor funciona es una mezcla casi toda conocida con un toque de afuera. Por eso el gancho junta un hallazgo de un mundo con uno de otro: uno hace de mango y el otro se vuelve el gancho."),
                ],
                source: String(localized: "Lo cuenta David Epstein a partir de un estudio de Brian Uzzi sobre trabajos científicos."),
                exercise: String(localized: "En el gancho de hoy, fijate qué toma de cada hallazgo."),
                action: String(localized: "Ir a Hoy"))
        case .incubation:
            CraftLessonCopy(
                title: String(localized: "Dejala incubar"),
                paragraphs: [
                    String(localized: "Después de juntar y cruzar, hay un momento en que conviene soltar el problema. Young recomendaba dejarlo y hacer otra cosa: según él, la idea suele llegar cuando no la estás buscando."),
                    String(localized: "Por eso Lumbre te da un gancho por día y no cien. Entre uno y otro pasa una noche. No es tiempo perdido: es parte del método."),
                ],
                source: String(localized: "Las etapas de incubación y de aparición de la idea son de James Webb Young."),
                exercise: String(localized: "Leé el gancho de hoy y no hagas nada con él hasta mañana. Fijate qué te quedó."),
                action: String(localized: "Ir a Hoy"))
        case .ideaFirst:
            CraftLessonCopy(
                title: String(localized: "La idea antes que la ejecución"),
                paragraphs: [
                    String(localized: "Una idea entra en una frase. Una ejecución es una de las muchas formas de llevarla a cabo: un video, un producto, un cartel."),
                    String(localized: "Si no hay frase, lo que tenés es una táctica: algo llamativo que se agota en sí mismo. La prueba es simple: si podés contarla en una oración y se te ocurren tres formas distintas de hacerla, la idea tiene patas."),
                ],
                source: String(localized: "Sale de la práctica de directores creativos como Jason Murray y Adam Morgan."),
                exercise: String(localized: "Tomá el gancho de hoy y decí su idea en una sola frase. Después, tres formas de hacerla."),
                action: String(localized: "Ir a Hoy"))
        case .smallestTest:
            CraftLessonCopy(
                title: String(localized: "La prueba más chica"),
                paragraphs: [
                    String(localized: "Una idea no se valida pensándola más: se valida tocando el mundo. ¿Cuál es la versión más chica que podés probar esta semana, con lo que tenés y sin pedirle permiso a nadie?"),
                    String(localized: "Un boceto, un mensaje a una persona, una página con un botón. Si sale mal, aprendiste barato. Si sale bien, ya empezaste."),
                ],
                source: nil,
                exercise: String(localized: "En el planificador de una idea, tocá «La prueba más chica»."),
                action: String(localized: "Abrir el planificador"))
        case .taste:
            CraftLessonCopy(
                title: String(localized: "El gusto se forma"),
                paragraphs: [
                    String(localized: "El gusto no se trae: se forma. Se forma mirando cosas variadas, sabiendo de dónde vienen y, sobre todo, preguntándote por qué algo te gusta."),
                    String(localized: "«Me gusta» no alcanza. «Me gusta porque se entiende de lejos» ya es un criterio. Y ojo con los algoritmos: te muestran más de lo que ya te gusta, y así el gusto se achica."),
                ],
                source: String(localized: "Sale de los ensayos de Design Theory sobre estética y de la práctica de directores de arte."),
                exercise: String(localized: "La próxima vez que guardes algo, anotá en una línea qué te gustó."),
                action: String(localized: "Capturar"))
        case .critique:
            CraftLessonCopy(
                title: String(localized: "Criticar preguntando"),
                paragraphs: [
                    String(localized: "Una idea mejora cuando alguien la critica. Pero un veredicto («no funciona») cierra la conversación, y una pregunta la abre: ¿para quién es? ¿Qué tendría que pasar para que falle? ¿Es un insight o una observación?"),
                    String(localized: "Cuando critiques lo tuyo o lo de otro, no reescribas: preguntá. Quien hizo la idea es quien mejor la arregla."),
                ],
                source: String(localized: "Que la idea crece con la crítica es de James Webb Young; dirigir con preguntas viene de la práctica de la dirección creativa."),
                exercise: String(localized: "Volvé a la idea con la que hiciste algo y hacete una pregunta difícil en el planificador."),
                action: String(localized: "Abrir el planificador"))
        case .letGo:
            CraftLessonCopy(
                title: String(localized: "Soltar sin drama"),
                paragraphs: [
                    String(localized: "La mayoría de los ganchos no van a servir, y está bien: para llegar a una buena idea se pasa por muchas flojas. Soltar una no es fracasar, es elegir."),
                    String(localized: "Lo que sí sirve es saber por qué la soltaste: era obvia, quedó muy lejos, ya la tenías. Ese motivo afina los próximos cruces y te dice algo de tu criterio."),
                ],
                source: String(localized: "Que más intentos traen más aciertos, y también más fracasos, lo cuenta David Epstein."),
                exercise: String(localized: "Cuando un gancho no te sirva, decí por qué antes de soltarlo."),
                action: String(localized: "Ir a Hoy"))
        case .ownPrinciples:
            CraftLessonCopy(
                title: String(localized: "Tus propios principios"),
                paragraphs: [
                    String(localized: "Con el tiempo, lo que elegiste y lo que soltaste empieza a mostrar un patrón: eso es tu criterio. Escribilo en dos o tres principios cortos, con tus palabras: «prefiero lo que se puede probar en una semana», «nada que necesite explicación»."),
                    String(localized: "No son reglas para siempre: cambian cuando vos cambiás. El planificador los usa para preguntarte si una idea va con vos."),
                ],
                source: nil,
                exercise: String(localized: "Escribí uno o dos principios."),
                action: String(localized: "Escribir mis principios"))
        }
    }

    /// Qué hace falta para que se abra, dicho como lo que la persona va a hacer.
    var unlockHint: String {
        switch self {
        case .rawMaterial: ""
        case .principle: String(localized: "Se abre cuando tengas 5 hallazgos.")
        case .distantFields: String(localized: "Se abre cuando abras tu primer gancho.")
        case .incubation: String(localized: "Se abre cuando abras 7 ganchos.")
        case .ideaFirst: String(localized: "Se abre cuando guardes un gancho.")
        case .smallestTest: String(localized: "Se abre cuando planifiques una idea.")
        case .taste: String(localized: "Se abre cuando tengas 15 hallazgos.")
        case .critique: String(localized: "Se abre cuando cuentes que una idea picó.")
        case .letGo: String(localized: "Se abre cuando sueltes 3 ganchos.")
        case .ownPrinciples: String(localized: "Se abre cuando planifiques 3 ideas.")
        }
    }
}

extension CraftLevel {
    var name: String {
        switch self {
        case .gather: String(localized: "Juntar")
        case .test: String(localized: "Probar")
        case .choose: String(localized: "Elegir")
        }
    }
}
