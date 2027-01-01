// Configuración de la web. Lo único que cambia entre local y producción. No hay claves secretas acá:
// las Edge Functions son públicas (verify_jwt = false) y validan su propio anti-abuso.

const LOCAL = ["localhost", "127.0.0.1", "[::1]"].includes(location.hostname) || location.hostname.endsWith(".localhost");

export const config = {
  // Edge Functions de Supabase. En producción, la URL del proyecto de prod (paso 41).
  apiUrl: LOCAL ? "http://127.0.0.1:55521/functions/v1" : "https://PROYECTO.supabase.co/functions/v1",

  // PostHog (opcional). Sin clave, no se carga nada ni se manda ningún evento.
  posthogKey: "",
  posthogHost: "https://eu.i.posthog.com",

  // Valores por defecto de los flags de la web. Con PostHog, se pisan con los flags web_waitlist, web_demo_spark,
  // web_setting (el escenario: los lugares donde aparecen los hallazgos y la franja del monte) y web_angles (las páginas
  // por ángulo para anuncios: notas.html, contenido.html y negocio.html; ver docs/marketing/angulos.md).
  // web_bandada cambia el cierre de la fila por "Sumate a la primera bandada" (qué incluye, sin descuentos ni cupos).
  // web_bandada_credits muestra la casilla "Quiero mi nombre en los créditos" y el nombre opcional: queda apagado hasta
  // que /waitlist guarde esos datos (hoy los ignora; ver docs/marketing/angulos.md, "Primera bandada").
  // web_feathers pone plumas que caen detrás de la página (como la bienvenida de la app) y web_feather_cursor cambia el
  // cursor por la pluma (en los campos de texto queda el cursor de texto).
  // El servidor tiene además sus propios interruptores en app_config (web_waitlist_enabled, web_demo_enabled).
  flags: {
    web_waitlist: true,
    web_demo_spark: true,
    web_setting: true,
    web_angles: true,
    web_bandada: true,
    web_bandada_credits: false,
    web_feathers: true,
    web_feather_cursor: true,
  },
};
