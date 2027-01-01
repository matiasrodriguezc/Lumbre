-- Curadores invitados (Lo que juntó el cuervo): algunos meses los seis hallazgos los elige alguien de afuera (una
-- diseñadora, un científico, una creadora), con su nombre y una línea en su voz. La app muestra "Elegido por …" con la
-- nota en la hoja y en la tarjeta de Hoy; sin curador (null), nada cambia.
--
-- Son por fila (mes e idioma): el nombre va igual en las dos, la nota traducida. Los dos juntos o ninguno.
-- Enero, febrero y marzo de 2027 quedan sin curador: los eligió el cuervo. No se inventan curadores: un mes con
-- invitado llega con su propia migración, con el nombre y la nota que la persona aprobó.

alter table public.crow_collections
  add column curator_name text check (curator_name is null or (curator_name = btrim(curator_name) and char_length(curator_name) between 2 and 60)),
  add column curator_note text check (curator_note is null or (curator_note = btrim(curator_note) and char_length(curator_note) between 2 and 160
                                                               and position(E'\n' in curator_note) = 0)),
  add constraint crow_collections_curator_pair check ((curator_name is null) = (curator_note is null));

comment on column public.crow_collections.curator_name is
  'Curador invitado del mes (nombre público, como quiere que aparezca). Null: lo eligió el cuervo.';
comment on column public.crow_collections.curator_note is
  'Una línea del curador invitado, en su voz y en el idioma de la fila. Va junto con curator_name.';
