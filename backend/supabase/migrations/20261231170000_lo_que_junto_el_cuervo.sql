-- Lo que juntó el cuervo (flag crow_collection de la app): seis hallazgos curados por mes, de arte, ciencia, diseño,
-- naturaleza y cultura, con la voz breve del cuervo. Como las marcas que curan cultura alrededor de lo que hacen: no es
-- contenido del usuario ni sale de la IA; lo escribimos nosotros.
--
-- Una fila por mes y por idioma. `items` es una lista de exactamente 6 objetos:
--   { "title", "thesis", "principle", "field", "source" (o null) }
-- "title" y "thesis" son el hallazgo como se guarda en la Colección; "principle" es el principio que usa el
-- emparejamiento; "field" es el campo, que al guardar pasa a ser la categoría. La app pide el último mes que ya empezó
-- (month <= el primer día del mes en curso), en su idioma.
--
-- Reglas del contenido: solo hechos conocidos y verificables; nada de citas, cifras ni anécdotas inventadas. Si algo no
-- se puede sostener, no entra. Cada mes mezcla campos.
--
-- La leen los usuarios autenticados (los invitados también: su sesión anónima es `authenticated`). Nadie escribe
-- desde la app: los meses nuevos llegan con otra migración.

create table public.crow_collections (
  month date not null check (extract(day from month) = 1),
  locale text not null check (locale in ('es', 'en')),
  items jsonb not null check (jsonb_typeof(items) = 'array' and jsonb_array_length(items) = 6),
  created_at timestamptz not null default now(),
  primary key (month, locale)
);

comment on table public.crow_collections is
  'Lo que juntó el cuervo: seis hallazgos curados por mes y por idioma (title, thesis, principle, field, source).';

alter table public.crow_collections enable row level security;
revoke all on public.crow_collections from anon, authenticated;
grant select on public.crow_collections to authenticated;
create policy "crow_collections: la leen todos los usuarios" on public.crow_collections
  for select to authenticated using (true);

insert into public.crow_collections (month, locale, items) values
  ('2027-01-01', 'es', $items$[
  {
    "title": "El atajo de las hormigas",
    "thesis": "Las hormigas dejan un rastro de feromonas al ir y volver de la comida. Por el camino más corto van y vuelven más rápido, ese rastro se refuerza antes y la colonia termina usándolo.",
    "principle": "Lo que se usa más se refuerza, y lo más corto se usa más.",
    "field": "Naturaleza",
    "source": null
  },
  {
    "title": "4′33″ de John Cage",
    "thesis": "En 4′33″, la obra de John Cage de 1952, el intérprete no toca ninguna nota: la música es lo que suena en la sala mientras tanto.",
    "principle": "Sacar lo que se espera hace escuchar lo que siempre estuvo.",
    "field": "Música",
    "source": "John Cage, 1952"
  },
  {
    "title": "El mapa del metro de Harry Beck",
    "thesis": "En 1931 Harry Beck dibujó el mapa del metro de Londres sin respetar las distancias reales: solo líneas rectas, ángulos fijos y el orden de las estaciones.",
    "principle": "Para orientarse importa el orden de las conexiones, no la distancia real.",
    "field": "Diseño",
    "source": "Harry Beck, 1931"
  },
  {
    "title": "La placa olvidada de Fleming",
    "thesis": "En 1928 Alexander Fleming encontró una placa de bacterias contaminada por un hongo y, en vez de tirarla, notó que alrededor del hongo las bacterias no crecían. De ahí salió la penicilina.",
    "principle": "Un error mirado con atención puede ser el hallazgo.",
    "field": "Ciencia",
    "source": "Alexander Fleming, 1928"
  },
  {
    "title": "Sherezade deja la historia por la mitad",
    "thesis": "En Las mil y una noches, Sherezade le cuenta al rey una historia cada noche y la deja sin terminar; él la mantiene con vida para saber cómo sigue.",
    "principle": "Lo que queda sin terminar hace que el otro vuelva.",
    "field": "Literatura",
    "source": "Las mil y una noches"
  },
  {
    "title": "El óculo del Panteón",
    "thesis": "La cúpula del Panteón de Roma tiene en lo alto un óculo abierto, sin vidrio, y el círculo de sol que entra recorre el interior a lo largo del día.",
    "principle": "Un hueco bien puesto ordena todo el espacio.",
    "field": "Arquitectura",
    "source": "Panteón de Roma"
  }
]$items$::jsonb),
  ('2027-01-01', 'en', $items$[
  {
    "title": "The ants' shortcut",
    "thesis": "Ants leave a pheromone trail as they go to food and back. On the shortest path they make the round trip faster, that trail gets reinforced sooner and the colony ends up using it.",
    "principle": "What gets used more gets reinforced, and the shortest gets used most.",
    "field": "Nature",
    "source": null
  },
  {
    "title": "John Cage's 4′33″",
    "thesis": "In 4′33″, John Cage's 1952 piece, the performer plays no notes: the music is whatever sounds in the room in the meantime.",
    "principle": "Removing what's expected makes you hear what was always there.",
    "field": "Music",
    "source": "John Cage, 1952"
  },
  {
    "title": "Harry Beck's Tube map",
    "thesis": "In 1931 Harry Beck drew the London Underground map without keeping real distances: only straight lines, fixed angles and the order of the stations.",
    "principle": "To find your way, the order of the connections matters, not the real distance.",
    "field": "Design",
    "source": "Harry Beck, 1931"
  },
  {
    "title": "Fleming's forgotten plate",
    "thesis": "In 1928 Alexander Fleming found a bacteria plate contaminated by a mold and, instead of throwing it out, noticed that no bacteria grew around the mold. Penicillin came from there.",
    "principle": "A mistake looked at closely can be the discovery.",
    "field": "Science",
    "source": "Alexander Fleming, 1928"
  },
  {
    "title": "Scheherazade stops halfway",
    "thesis": "In One Thousand and One Nights, Scheherazade tells the king a story each night and leaves it unfinished; he keeps her alive to find out what happens next.",
    "principle": "What's left unfinished brings the other person back.",
    "field": "Literature",
    "source": "One Thousand and One Nights"
  },
  {
    "title": "The Pantheon's oculus",
    "thesis": "The dome of the Pantheon in Rome has an open oculus at the top, with no glass, and the circle of sunlight that comes in travels across the interior through the day.",
    "principle": "One well-placed opening organizes the whole space.",
    "field": "Architecture",
    "source": "Pantheon, Rome"
  }
]$items$::jsonb),
  ('2027-02-01', 'es', $items$[
  {
    "title": "Los diques de los castores",
    "thesis": "Los castores construyen diques que inundan parte del valle y crean lagunas y humedales que después usan muchas otras especies.",
    "principle": "Quien cambia el lugar cambia lo que puede vivir en él.",
    "field": "Naturaleza",
    "source": null
  },
  {
    "title": "Las dos salas de Semmelweis",
    "thesis": "En el hospital de Viena, Ignaz Semmelweis vio que en la sala atendida por médicos morían muchas más madres que en la de parteras. Hizo lavar las manos con cloro antes de atender y las muertes bajaron.",
    "principle": "Comparar dos casos casi iguales deja ver la diferencia que importa.",
    "field": "Medicina",
    "source": "Ignaz Semmelweis, 1847"
  },
  {
    "title": "Los recortes de Matisse",
    "thesis": "Ya mayor, y con dificultades para pintar de pie después de una operación, Henri Matisse empezó a recortar papeles pintados con gouache y a componer sus obras con ellos.",
    "principle": "Cuando la herramienta de siempre se vuelve difícil, una más simple puede abrir otra obra.",
    "field": "Arte",
    "source": "Henri Matisse"
  },
  {
    "title": "La cuerda que frena la línea",
    "thesis": "En las fábricas de Toyota cualquier operario puede tirar de una cuerda, el andon, para frenar la línea cuando ve un problema.",
    "principle": "Si cualquiera puede frenar, los problemas aparecen temprano.",
    "field": "Industria",
    "source": "Sistema de producción de Toyota"
  },
  {
    "title": "Las Variaciones Goldberg",
    "thesis": "En las Variaciones Goldberg, Bach escribe treinta variaciones sobre el bajo de un aria, y al final el aria vuelve tal cual.",
    "principle": "Una base fija deja variar todo lo demás.",
    "field": "Música",
    "source": "Johann Sebastian Bach"
  },
  {
    "title": "Diecisiete sonidos",
    "thesis": "El haiku japonés se escribe en diecisiete sonidos, repartidos en tres tramos de cinco, siete y cinco.",
    "principle": "Un límite estricto obliga a quedarse con lo esencial.",
    "field": "Literatura",
    "source": null
  }
]$items$::jsonb),
  ('2027-02-01', 'en', $items$[
  {
    "title": "Beaver dams",
    "thesis": "Beavers build dams that flood part of the valley and create ponds and wetlands that many other species then use.",
    "principle": "Whoever changes the place changes what can live in it.",
    "field": "Nature",
    "source": null
  },
  {
    "title": "Semmelweis's two wards",
    "thesis": "At the Vienna hospital, Ignaz Semmelweis saw that far more mothers died in the ward run by doctors than in the one run by midwives. He had hands washed with chlorine before each delivery and deaths fell.",
    "principle": "Comparing two nearly identical cases reveals the difference that matters.",
    "field": "Medicine",
    "source": "Ignaz Semmelweis, 1847"
  },
  {
    "title": "Matisse's cut-outs",
    "thesis": "Late in life, and finding it hard to paint standing up after an operation, Henri Matisse began cutting out papers painted with gouache and composing his works with them.",
    "principle": "When the usual tool gets hard, a simpler one can open new work.",
    "field": "Art",
    "source": "Henri Matisse"
  },
  {
    "title": "The cord that stops the line",
    "thesis": "In Toyota's factories any worker can pull a cord, the andon, to stop the line when they see a problem.",
    "principle": "If anyone can stop the line, problems surface early.",
    "field": "Industry",
    "source": "Toyota Production System"
  },
  {
    "title": "The Goldberg Variations",
    "thesis": "In the Goldberg Variations, Bach writes thirty variations over the bass line of an aria, and at the end the aria returns unchanged.",
    "principle": "A fixed base lets everything else vary.",
    "field": "Music",
    "source": "Johann Sebastian Bach"
  },
  {
    "title": "Seventeen sounds",
    "thesis": "The Japanese haiku is written in seventeen sounds, split into three stretches of five, seven and five.",
    "principle": "A strict limit forces you to keep only the essential.",
    "field": "Literature",
    "source": null
  }
]$items$::jsonb),
  ('2027-03-01', 'es', $items$[
  {
    "title": "El vuelo en V",
    "thesis": "Muchas aves grandes migran en V: cada una vuela detrás y al costado de la de adelante, donde el aire que deja esa ala sube y la ayuda a sostenerse.",
    "principle": "Ir en el lugar justo detrás de otro hace más liviano el camino.",
    "field": "Naturaleza",
    "source": null
  },
  {
    "title": "Los huecos de Mendeléyev",
    "thesis": "En 1869 Dmitri Mendeléyev ordenó los elementos conocidos y dejó huecos para los que faltaban. Predijo cómo serían, y años después aparecieron el galio, el escandio y el germanio.",
    "principle": "Un buen orden muestra también lo que falta.",
    "field": "Química",
    "source": "Dmitri Mendeléyev, 1869"
  },
  {
    "title": "El efecto Kuleshov",
    "thesis": "Lev Kuleshov montó el mismo primer plano de un actor junto a imágenes distintas, y el público creyó ver en esa misma cara emociones distintas.",
    "principle": "El sentido no está en una imagen sino en lo que tiene al lado.",
    "field": "Cine",
    "source": "Lev Kuleshov"
  },
  {
    "title": "El ladrillo de 1958",
    "thesis": "Los ladrillos de LEGO que se patentaron en 1958 todavía encastran con los que se fabrican hoy.",
    "principle": "Si el encastre no cambia, todo lo nuevo sirve con lo viejo.",
    "field": "Diseño",
    "source": "LEGO, 1958"
  },
  {
    "title": "Las siete piezas del tangram",
    "thesis": "El tangram, un rompecabezas chino de siete piezas, alcanza para armar una enorme cantidad de figuras: personas, animales, barcos.",
    "principle": "Pocas piezas fijas alcanzan para formar muchas figuras.",
    "field": "Juegos",
    "source": null
  },
  {
    "title": "Los abrojos de De Mestral",
    "thesis": "George de Mestral volvió de una caminata con abrojos pegados a la ropa y al pelo de su perro. Los miró con un microscopio, vio sus ganchitos y de ahí salió el velcro.",
    "principle": "Mirar de cerca cómo resuelve algo la naturaleza da una solución que nadie buscaba.",
    "field": "Invención",
    "source": "George de Mestral"
  }
]$items$::jsonb),
  ('2027-03-01', 'en', $items$[
  {
    "title": "Flying in a V",
    "thesis": "Many large birds migrate in a V: each one flies behind and to the side of the one ahead, where the air off that wing rises and helps hold it up.",
    "principle": "The right spot behind someone else makes the way lighter.",
    "field": "Nature",
    "source": null
  },
  {
    "title": "Mendeleev's gaps",
    "thesis": "In 1869 Dmitri Mendeleev arranged the known elements and left gaps for the missing ones. He predicted what they would be like, and years later gallium, scandium and germanium turned up.",
    "principle": "A good order also shows what's missing.",
    "field": "Chemistry",
    "source": "Dmitri Mendeleev, 1869"
  },
  {
    "title": "The Kuleshov effect",
    "thesis": "Lev Kuleshov cut the same close-up of an actor next to different images, and audiences believed they saw different emotions on that same face.",
    "principle": "Meaning isn't in one image but in what sits next to it.",
    "field": "Film",
    "source": "Lev Kuleshov"
  },
  {
    "title": "The 1958 brick",
    "thesis": "The LEGO bricks patented in 1958 still fit the ones made today.",
    "principle": "If the fit never changes, everything new works with the old.",
    "field": "Design",
    "source": "LEGO, 1958"
  },
  {
    "title": "The tangram's seven pieces",
    "thesis": "The tangram, a Chinese puzzle of seven pieces, is enough to build a huge number of figures: people, animals, boats.",
    "principle": "A few fixed pieces are enough for many figures.",
    "field": "Games",
    "source": null
  },
  {
    "title": "De Mestral's burrs",
    "thesis": "George de Mestral came back from a walk with burrs stuck to his clothes and his dog's fur. He looked at them under a microscope, saw their tiny hooks and Velcro came from there.",
    "principle": "Looking closely at how nature solves something gives a solution nobody was looking for.",
    "field": "Invention",
    "source": "George de Mestral"
  }
]$items$::jsonb)

on conflict (month, locale) do nothing;
