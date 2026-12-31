import os
os.chdir("/Users/matiasrodriguezc/Desktop/GitHub/Lumbre/design/exploraciones/universo-cuervo")
def svg(n): return open(n + ".svg").read()
def inner(n):
    s = svg(n); return s[s.index(">") + 1:s.rindex("</svg>")]
def wrap(n, vb, h=44): return f'<svg viewBox="{vb}" height="{h}">{inner(n)}</svg>'
crow = inner("cuervo-animable")
ra, rb = open("roce-a.svg").read(), open("roce-b.svg").read()
STAR = "M12 1 Q12 12 23 12 Q12 12 12 23 Q12 12 1 12 Q12 12 12 1Z"
meter = wrap("meter-despierto", "0 0 40 40") + wrap("meter-dormido", "0 0 40 40")
ramita = wrap("meter-ramita-llena", "0 0 30 30")
twig_pisar = inner("meter-ramita-llena")

CSS = open("pagina.css").read()
html = f"""<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Universo del cuervo · propuesta</title><style>{CSS}</style><main>
<span class="tag">Paso 95b · propuesta para aprobar</span>
<h1>El cuervo y sus ramitas</h1>
<p class="lead">El cuervo de Nueva Caledonia hace herramientas con ramitas. En Lumbre, cada hallazgo es una ramita. Cuando dos ramitas de mundos distintos se cruzan, salta la chispa. Y con chispas se hace la lumbre.</p>
<p>Una sola historia une el nombre, el logo y lo que hace la app: el cuervo junta material, las ramitas hacen chispa y la chispa enciende la lumbre. El vocabulario aprobado no cambia (hallazgo, Colección, Proyectos y chispa); cambia el mundo que se dibuja alrededor.</p>

<h2>Lo que se sabe del cuervo, y lo que usamos</h2>
<p>Cada gesto y cada frase sale de algo comprobado. La regla de voz "no prometer ciencia que no hay" vale también para el cuervo.</p>
<table>
<tr><th>Lo que hace el cuervo</th><th>Fuente</th><th>Dónde aparece en Lumbre</th></tr>
<tr><td>Talla herramientas con gancho a partir de ramitas con horquilla, y con gancho saca comida varias veces más rápido.</td><td>Hunt 1996, <i>Nature</i>; St Clair et al. 2018</td><td>El hallazgo es una ramita; el ícono de Proyectos es la herramienta con gancho.</td></tr>
<tr><td>Sin entrenamiento, algunos cuervos unieron piezas que solas no servían en una herramienta que sí. Uno armó herramientas de 3 y 4 piezas.</td><td>von Bayern et al. 2018, <i>Scientific Reports</i></td><td>La idea de fondo de la chispa: dos piezas que solas no alcanzan.</td></tr>
<tr><td>Mira la punta de la herramienta con su ojo preferido: cada cuervo es "de ojo izquierdo" o "de ojo derecho".</td><td>Martinho et al. 2014, <i>Current Biology</i></td><td>El ojo rosa es el que mira. El ladeo de cabeza es nuestro gesto para eso: no decimos que el cuervo lo haga así.</td></tr>
<tr><td>Entre un uso y otro, guarda la herramienta bajo la pata o metida en un agujero (84 % de las veces en un estudio con 9 cuervos).</td><td>Klump et al. 2015, <i>Proc. R. Soc. B</i></td><td>Al guardar un hallazgo, el cuervo pisa la ramita.</td></tr>
<tr><td>Los jóvenes pasan cerca de un año con sus padres y usan las herramientas que ellos dejan.</td><td>Holzhaider, Hunt y Gray 2010</td><td>Reserva para el onboarding o el texto de la marca; no se usa en la interfaz.</td></tr>
</table>
<p class="cap"><b>No decimos:</b> que el cuervo colecciona cosas brillantes, que enseña a sus crías, que se reconoce en el espejo, que es "más inteligente que un nene de 7 años", que lleva sus herramientas volando ni que hace fuego. El fuego es nuestro: las ramitas son del cuervo, la chispa es de Lumbre.</p>

<h2>El reveal: cómo salta la chispa</h2>
<p>Hoy es una sinapsis: dos neuronas estiran el axón y salta la estrella. Se reemplaza por una de estas dos escenas, con los mismos tiempos (900 ms) y el mismo háptico. Las dos ramitas llevan el nombre de cada hallazgo, como hoy las neuronas.</p>
<div class="grid g2">
 <div class="card"><span class="tag rec">Recomendada</span><h3>A · El roce</h3>
  <div class="art roce"><svg viewBox="0 0 140 60"><g class="a">{ra}</g><g class="b">{rb}</g><g class="estrella"><g transform="translate(58,18)"><path d="{STAR}" fill="#FF3EA5"/></g></g></svg></div>
  <p class="cap">Dos ramitas entran desde los costados, se cruzan y en el cruce salta la chispa. Es como se prende un fuego con palitos: ata la chispa al nombre Lumbre.</p></div>
 <div class="card"><span class="tag">B · El encastre</span><h3>&nbsp;</h3>
  <div class="art" style="height:70px">{svg("reveal-1")}</div>
  <div class="art" style="height:70px">{svg("reveal-4")}</div>
  <p class="cap">Las dos ramitas se encastran en una sola herramienta con gancho y la chispa queda en la unión. Más fiel al cuervo, pero se lee peor en chico y no conecta con el fuego.</p></div>
</div>

<h2>Cómo se mueve el cuervo</h2>
<p>Cuatro gestos, siempre los mismos, cada uno con un significado. Nunca más de uno a la vez en pantalla, y todos se apagan con Reducir movimiento.</p>
<div class="grid g4">
 <div class="card"><div class="art ladeo"><svg viewBox="0 0 120 112">{crow}</svg></div><h3>Ladeo</h3><p class="cap">Curiosidad: pone lo nuevo frente al ojo. Una vez, cuando aparece algo nuevo: un aviso, un estado vacío, la prueba del planificador.</p></div>
 <div class="card"><div class="art picoteo"><svg viewBox="0 0 120 112">{crow}</svg></div><h3>Picoteo</h3><p class="cap">Trabajando. Reemplaza al impulso que viaja por el axón en los cargando.</p></div>
 <div class="card"><div class="art parpadeo"><svg viewBox="0 0 120 112">{crow}</svg></div><h3>Parpadeo</h3><p class="cap">Hay una chispa lista. El ojo rosa parpadea una vez en el contador de Hoy.</p></div>
 <div class="card"><div class="art pisar"><svg viewBox="-20 0 160 120"><g transform="translate(34,109)">{open("ramita-suelo.svg").read()}</g><g class="cuervo">{crow}</g></svg></div><h3>Pisar la ramita</h3><p class="cap">Algo quedó guardado: el cuervo apoya la pata sobre la ramita, como guarda su herramienta. Reemplaza al tilde de "Guardado".</p></div>
</div>

<h2>Las piezas que cambian</h2>
<table><tr><th>Hoy (mundo neurona)</th><th>Propuesta (mundo cuervo)</th><th style="width:120px"></th></tr>
<tr><td>Contador de chispas: neurona chica encendida o dormida, y neuronas que faltan para la extra</td><td>La cabeza del cuervo con el ojo rosa si hay chispa; gris y con el ojo cerrado si no. A la derecha, tres ramitas que se van llenando.</td><td><div style="display:flex;gap:6px">{meter}</div></td></tr>
<tr><td>La neurona chica de las listas, el planificador y el widget</td><td>Una ramita: es el ícono del hallazgo en todas partes.</td><td>{ramita}</td></tr>
<tr><td>Fondo: la red dormida</td><td>Splash y onboarding: el cuervo posado en una rama larga. Encabezados: lisos, o ramitas caídas muy quietas.</td><td></td></tr>
<tr><td>Pestañas: neurona, red y circuito; Perfil con un cerebro</td><td>Hoy: la cabeza del cuervo. Colección: tres ramitas. Proyectos: la herramienta con gancho. Perfil: una persona, sin cerebro. Capturar: +.</td><td></td></tr>
<tr><td>Estados vacíos: neuronas solas o cortadas</td><td>Escenas del cuervo: sin ramitas, con dos ramitas lejos, con una ramita partida y con ramitas sueltas.</td><td></td></tr>
<tr><td>Cargando: un impulso por el axón</td><td>El cuervo picotea.</td><td></td></tr>
<tr><td>Onboarding: dos conos de crecimiento que se tocan</td><td>El roce: dos ramitas se cruzan y salta la chispa.</td><td></td></tr>
<tr><td>Tarjeta para compartir</td><td>El roce con los nombres de los dos hallazgos, el cuervo chico y el único rosa en la chispa.</td><td></td></tr>
</table>

<h2>Pestañas</h2>
<div class="grid g4">
 <div class="card"><div class="art">{svg("tab-hoy")}</div><h3>Hoy</h3></div>
 <div class="card"><div class="art">{svg("tab-coleccion")}</div><h3>Colección</h3></div>
 <div class="card"><div class="art">{svg("tab-proyectos")}</div><h3>Proyectos</h3></div>
 <div class="card"><div class="art"><svg viewBox="0 0 100 100"><circle cx="50" cy="34" r="17" fill="#0E0E10"/><path d="M18 88 C20 64 34 56 50 56 C66 56 80 64 82 88Z" fill="#0E0E10"/></svg></div><h3>Perfil</h3></div>
</div>

<h2>Fondos</h2>
<div class="grid g2">
 <div class="card"><span class="tag rec">Splash y onboarding</span><div class="art" style="height:230px">{svg("fondo-rama")}</div><p class="cap">El cuervo posado en una rama. Nunca detrás de texto corrido.</p></div>
 <div class="card"><span class="tag">Encabezados (opcional)</span><div class="art" style="height:230px">{svg("fondo-monte")}</div><p class="cap">Ramitas caídas, muy quietas. Si se ve como ruido, los encabezados quedan lisos.</p></div>
</div>

<h2>Estados vacíos</h2>
<div class="grid g4">
 <div class="card"><div class="art">{svg("vacio-coleccion")}</div><h3>Colección vacía</h3><p class="cap">El cuervo, solo, con la cabeza ladeada.</p></div>
 <div class="card"><div class="art">{svg("vacio-antes")}</div><h3>Antes de la chispa</h3><p class="cap">Dos ramitas lejos; el cuervo duerme.</p></div>
 <div class="card"><div class="art">{svg("vacio-sin-conexion")}</div><h3>Sin conexión</h3><p class="cap">Una ramita partida.</p></div>
 <div class="card"><div class="art">{svg("vacio-proyectos")}</div><h3>Sin proyectos</h3><p class="cap">Ramitas sueltas, todavía sin juntar.</p></div>
</div>
</main></html>"""
open("index.html", "w").write(html)
print(len(html))
