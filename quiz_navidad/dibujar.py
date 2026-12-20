"""Dibuja las ilustraciones de las preguntas (SVG propios) en imagenes/."""
import math
import random
from pathlib import Path

SALIDA = Path(__file__).parent / "imagenes"
W, H = 1200, 600
ORO, PIEL, CREMA = "#f2c14e", "#d9a066", "#fbf1d8"


def estrellas(n, semilla):
    r = random.Random(semilla)
    return "".join(f'<circle cx="{r.randint(0, W)}" cy="{r.randint(0, 330)}" r="{r.choice([2, 2, 3, 4])}" '
                   f'fill="#fff" opacity="{r.uniform(.4, 1):.2f}"/>' for _ in range(n))


def estrella(x, y, r, color=ORO):
    pts = []
    for i in range(16):
        a, q = math.pi * i / 8, r if i % 4 == 0 else r * .55 if i % 4 == 2 else r * .2
        pts.append(f"{x + q * math.sin(a):.0f},{y - q * math.cos(a):.0f}")
    return f'<circle cx="{x}" cy="{y}" r="{r * .9:.0f}" fill="{color}" opacity=".22"/><polygon points="{" ".join(pts)}" fill="{color}"/>'


def noche(semilla=1, suelo="#1d4a3a", n=70):
    return ('<rect width="1200" height="600" fill="url(#noche)"/>' + estrellas(n, semilla) +
            f'<path d="M0 450Q300 370 620 430T1200 400V600H0Z" fill="{suelo}" opacity=".7"/>'
            f'<path d="M0 500Q400 440 760 490T1200 470V600H0Z" fill="{suelo}"/>')


def dia(suelo="#d9a760", cielo="dia"):
    return (f'<rect width="1200" height="600" fill="url(#{cielo})"/>'
            f'<path d="M0 450Q300 380 640 440T1200 410V600H0Z" fill="{suelo}" opacity=".65"/>'
            f'<path d="M0 510Q420 450 800 500T1200 480V600H0Z" fill="{suelo}"/>')


def plano(color, foco="#fff"):
    return f'<rect width="1200" height="600" fill="{color}"/><circle cx="600" cy="300" r="255" fill="{foco}" opacity=".12"/><circle cx="600" cy="300" r="205" fill="{foco}" opacity=".12"/>'


def persona(x, y, tunica, manto, e=1.0, baston=False, barba=None):
    b = f'<path d="M62 -190V130M62 -190q0 -38 -28 -34" stroke="#6b4423" stroke-width="10" fill="none" stroke-linecap="round"/>' if baston else ""
    p = f'<path d="M-28 -118Q0 -48 28 -118Z" fill="{barba}"/>' if barba else ""
    return (f'<g transform="translate({x} {y}) scale({e})">{b}<path d="M-38 -85H38L78 130H-78Z" fill="{tunica}"/>'
            f'<path d="M-38 -85H0L-34 130H-78Z" fill="{manto}"/><circle cy="-128" r="36" fill="{PIEL}"/>{p}'
            f'<path d="M-46 -78Q-60 -180 0 -182Q60 -180 46 -78L30 -100Q36 -150 0 -150Q-36 -150 -30 -100Z" fill="{manto}"/>'
            f'<path d="M30 -70L66 10" stroke="{tunica}" stroke-width="24" stroke-linecap="round"/><circle cx="66" cy="14" r="12" fill="{PIEL}"/></g>')


def oveja(x, y, e=1.0):
    return (f'<g transform="translate({x} {y}) scale({e})"><path d="M-30 20V62M-10 24V62M22 24V62M40 20V62" stroke="#3b3030" stroke-width="9"/>'
            '<g fill="#f7f2e6"><circle r="36"/><circle cx="-32" cy="4" r="28"/><circle cx="32" cy="2" r="30"/><circle cx="-14" cy="-22" r="26"/><circle cx="18" cy="-22" r="26"/></g>'
            '<ellipse cx="66" cy="-14" rx="22" ry="18" fill="#3b3030"/><ellipse cx="50" cy="-28" rx="12" ry="6" fill="#3b3030"/><circle cx="72" cy="-18" r="3" fill="#fff"/></g>')


def camello(x, y, e=1.0, manto="#8e2f4f"):
    return (f'<g transform="translate({x} {y}) scale({e})"><path d="M-84 20V130M-58 20V130M52 20V130M78 20V130" stroke="#b07a3e" stroke-width="17" stroke-linecap="round"/>'
            '<path d="M-110 10Q-112 -52 -62 -58Q-34 -118 0 -60Q62 -62 92 -42Q122 -60 124 -140" stroke="#c98f4e" stroke-width="32" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
            '<path d="M-118 10Q-110 -60 0 -70Q112 -60 100 20Q40 46 -60 42Z" fill="#c98f4e"/><path d="M118 -152Q146 -172 182 -144Q186 -124 160 -124L116 -126Z" fill="#c98f4e"/><circle cx="146" cy="-148" r="4" fill="#222"/>'
            f'<path d="M-48 -78Q0 -110 46 -72L54 12H-52Z" fill="{manto}"/><path d="M-52 2H54" stroke="{ORO}" stroke-width="9"/></g>')


def casa(x, y, w, h, color="#c9a06a", luz=True):
    v = ORO if luz else "#4a3524"
    return (f'<rect x="{x}" y="{y - h}" width="{w}" height="{h}" fill="{color}"/><rect x="{x - 6}" y="{y - h - 12}" width="{w + 12}" height="16" fill="{color}"/>'
            f'<rect x="{x + w * .15:.0f}" y="{y - h * .72:.0f}" width="{w * .2:.0f}" height="{h * .24:.0f}" rx="4" fill="{v}"/>'
            f'<path d="M{x + w * .58:.0f} {y}v-{h * .38:.0f}q{w * .13:.0f} -{h * .2:.0f} {w * .26:.0f} 0v{h * .38:.0f}Z" fill="#4a3524"/>')


def columna(x, y, h, color="#eadfc8"):
    return (f'<rect x="{x - 30}" y="{y - h}" width="60" height="{h}" fill="{color}"/><path d="M{x - 12} {y - h}V{y}M{x + 12} {y - h}V{y}" stroke="#c9b994" stroke-width="5"/>'
            f'<rect x="{x - 44}" y="{y - h - 18}" width="88" height="22" fill="{color}"/><rect x="{x - 44}" y="{y - 16}" width="88" height="22" fill="{color}"/>')


def llama(x, y, e):
    return (f'<g transform="translate({x} {y}) scale({e})"><path d="M0 0C-60 -20 -44 -84 -8 -130C-6 -96 14 -92 18 -112C52 -70 56 -16 0 0Z" fill="#e8542f"/>'
            f'<path d="M0 -4C-34 -18 -22 -58 2 -84C4 -60 30 -44 0 -4Z" fill="{ORO}"/></g>')


ROLLO = ('<rect x="390" y="150" width="420" height="300" fill="#f3e3bd"/><g fill="#b9833f"><rect x="350" y="120" width="56" height="360" rx="26"/><rect x="794" y="120" width="56" height="360" rx="26"/></g>'
         '<g fill="#7a4f22"><circle cx="378" cy="112" r="17"/><circle cx="378" cy="488" r="17"/><circle cx="822" cy="112" r="17"/><circle cx="822" cy="488" r="17"/></g>'
         '<path d="M440 205H760M440 250H730M440 295H760M440 340H700M440 385H745" stroke="#9c7a48" stroke-width="10" stroke-linecap="round"/>')


def espiga(x, y, giro):
    g = "".join(f'<ellipse cx="{s * 15}" cy="{-210 - i * 26}" rx="10" ry="20" transform="rotate({s * 28} {s * 15} {-210 - i * 26})"/>' for i in range(6) for s in (-1, 1))
    return f'<g transform="translate({x} {y}) rotate({giro})"><path d="M0 0V-360" stroke="#b8862b" stroke-width="8"/><g fill="{ORO}">{g}<ellipse cy="-372" rx="10" ry="22"/></g></g>'


def arpa():
    c = "".join(f'<path d="M{520 + i * 26} {190 + abs(i - 3) * 5}V{428 - i * 26}" stroke="#fff3cf" stroke-width="4"/>' for i in range(8))
    return (f'{c}<path d="M490 450V190Q490 130 560 160Q660 215 750 140" stroke="{ORO}" stroke-width="30" fill="none" stroke-linecap="round"/>'
            f'<path d="M490 450L750 140" stroke="#c98f2e" stroke-width="38" stroke-linecap="round"/><circle cx="756" cy="134" r="26" fill="{ORO}"/><rect x="440" y="444" width="110" height="28" rx="12" fill="#c98f2e"/>')


def cuervo(x, y, e, espejo=1):
    return (f'<g transform="translate({x} {y}) scale({e * espejo} {e})"><path d="M-150 34Q-70 -10 -30 -42Q10 -80 62 -62Q92 -54 88 -30Q80 30 0 44Q-60 52 -150 34Z" fill="#15151f"/>'
            '<path d="M82 -50L136 -34L86 -26Z" fill="#3a3a44"/><path d="M-96 14Q-30 -34 30 -10Q0 34 -96 30Z" fill="#2c2c3d"/><circle cx="66" cy="-44" r="6" fill="#fff"/><path d="M-6 44V78M18 42V78" stroke="#3a3a44" stroke-width="7"/></g>')


def tunica():
    cols = ["#c8373f", ORO, "#2f8f6b", "#3566b0", "#8a4fa3", "#e07b39"]
    f = "".join(f'<rect x="{440 + i * 54}" y="90" width="54" height="430" fill="{cols[i]}"/>' for i in range(6))
    return f'<clipPath id="t"><path d="M540 110Q600 160 660 110L790 190L740 290L690 262L716 500H484L510 262L460 290L410 190Z"/></clipPath><g clip-path="url(#t)"><rect x="380" y="90" width="440" height="430" fill="#c8373f"/>{f}</g><path d="M500 372H702" stroke="#fff3cf" stroke-width="16"/>'


def arbol():
    return ('<path d="M570 520Q592 400 560 300L610 340L670 270Q634 400 660 520Z" fill="#6b4423"/><path d="M584 380Q500 340 450 300M640 370Q720 340 760 290" stroke="#6b4423" stroke-width="24" fill="none" stroke-linecap="round"/>'
            '<g fill="#2f7d4f"><circle cx="460" cy="240" r="90"/><circle cx="750" cy="240" r="92"/><circle cx="600" cy="170" r="122"/></g><g fill="#3f9d63"><circle cx="520" cy="190" r="70"/><circle cx="690" cy="180" r="72"/><circle cx="600" cy="120" r="66"/></g>'
            '<g fill="#b5533c"><circle cx="470" cy="270" r="11"/><circle cx="560" cy="210" r="11"/><circle cx="660" cy="240" r="11"/><circle cx="760" cy="260" r="11"/><circle cx="620" cy="130" r="11"/></g>')


ANGEL = (f'<circle cx="600" cy="270" r="230" fill="{ORO}" opacity=".2"/><circle cx="600" cy="270" r="160" fill="{ORO}" opacity=".25"/>'
         '<path d="M570 250Q440 60 330 130Q330 300 560 360ZM630 250Q760 60 870 130Q870 300 640 360Z" fill="#fff"/><path d="M400 170Q430 270 550 320M800 170Q770 270 650 320" stroke="#d8e3ee" stroke-width="9" fill="none"/>'
         f'<path d="M562 215H638L700 500H500Z" fill="#fdf8ea"/><path d="M572 300H628" stroke="{ORO}" stroke-width="14"/><circle cx="600" cy="172" r="42" fill="{PIEL}"/><path d="M556 172Q556 118 600 118T644 172Q620 144 600 146T556 172Z" fill="#7a4a22"/><ellipse cx="600" cy="98" rx="50" ry="13" fill="none" stroke="{ORO}" stroke-width="9"/>')

BURRO = ('<g transform="translate(700 420)"><path d="M-70 10V84M-46 10V84M44 10V84M66 10V84" stroke="#6f6258" stroke-width="15"/><ellipse rx="100" ry="46" fill="#85776b"/><path d="M70 -14L128 -84" stroke="#85776b" stroke-width="40" stroke-linecap="round"/><ellipse cx="150" cy="-84" rx="42" ry="20" transform="rotate(24 150 -84)" fill="#85776b"/><path d="M116 -100L104 -150M134 -104L134 -152" stroke="#6f6258" stroke-width="14" stroke-linecap="round"/><circle cx="146" cy="-94" r="4" fill="#111"/></g>')

PESEBRE = (f'<circle cx="600" cy="300" r="210" fill="{ORO}" opacity=".2"/><path d="M400 330H800L740 440H460Z" fill="#8a5a2b"/><path d="M470 430L420 520M730 430L780 520M420 520L500 440M780 520L700 440" stroke="#6b4423" stroke-width="20" stroke-linecap="round"/>'
           f'<path d="M390 335Q430 280 480 318Q520 270 570 312Q620 268 670 312Q730 270 810 335Z" fill="{ORO}"/><ellipse cx="625" cy="292" rx="112" ry="40" fill="#fdf8ea"/><path d="M560 262L640 330M610 254L690 322" stroke="#d8cfb8" stroke-width="7"/><circle cx="510" cy="276" r="36" fill="{PIEL}"/><path d="M496 276q6 6 12 0M516 276q6 6 12 0" stroke="#5a3a1c" stroke-width="4" fill="none"/>')


def cofre(x, color):
    return f'<rect x="{x}" y="330" width="210" height="140" rx="10" fill="{color}"/><path d="M{x} 335Q{x} 240 {x + 105} 240T{x + 210} 335Z" fill="{color}"/><path d="M{x} 335H{x + 210}M{x + 50} 258V470M{x + 160} 258V470" stroke="{ORO}" stroke-width="12"/><rect x="{x + 84}" y="318" width="42" height="50" rx="8" fill="{ORO}"/><circle cx="{x + 105}" cy="340" r="7" fill="#4a3524"/>'


def langosta():
    return ('<g transform="translate(600 320)"><path d="M-60 0L-130 -110L-200 110M10 10L-10 100M70 10L90 100" stroke="#5f8f2d" stroke-width="18" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
            '<path d="M-230 30Q-60 -70 120 -44Q140 20 60 34Q-80 60 -230 30Z" fill="#86b83e"/><path d="M-250 16Q-80 -80 70 -50Q-40 10 -250 16Z" fill="#a9cf62"/><path d="M96 -52Q170 -84 188 -20Q190 34 130 30Q96 10 96 -52Z" fill="#86b83e"/>'
            '<circle cx="156" cy="-30" r="14" fill="#222"/><path d="M160 -60Q200 -140 270 -140M146 -64Q160 -150 220 -180" stroke="#5f8f2d" stroke-width="7" fill="none" stroke-linecap="round"/></g>')


r = random.Random(4)
PUEBLO = "".join(casa(x, 520, w, h, c) for x, w, h, c in [(120, 150, 150, "#a98354"), (255, 130, 210, "#c9a06a"), (390, 180, 160, "#b8905c"), (640, 150, 220, "#c9a06a"), (800, 170, 150, "#a98354"), (960, 140, 190, "#b8905c")])

ESCENAS = {
    "pueblo": noche(1) + PUEBLO,
    "angel": noche(2) + ANGEL,
    "viaje": noche(3, "#6f5a3a") + BURRO + persona(690, 330, "#3b6fb6", "#5d93d6", .72) + persona(440, 430, "#8a5a2b", "#b9833f", .95, True, "#4a2f18"),
    "ovejas": noche(4) + f'<circle cx="600" cy="20" r="330" fill="{ORO}" opacity=".13"/>' + oveja(270, 470, 1.2) + oveja(520, 440) + oveja(760, 490, 1.35) + oveja(980, 440, .95),
    "camellos": noche(5, "#b98a4a", 50) + camello(380, 400, 1.25) + camello(800, 420, 1.15, "#2f6f8f"),
    "cofres": plano("#4b1f3f", ORO) + cofre(240, "#8e2f4f") + cofre(495, "#2f6f8f") + cofre(750, "#2f7d5a"),
    "hombre": dia() + persona(600, 400, "#8a5a2b", "#b9833f", 1.5, True, "#4a2f18"),
    "pesebre": noche(6, "#4a3524", 40) + PESEBRE,
    "rollo": plano("#5a3a22", ORO) + ROLLO,
    "corona": plano("#5c1a2b", ORO) + f'<path d="M400 420L370 200L490 300L600 150L710 300L830 200L800 420Z" fill="{ORO}"/><rect x="395" y="410" width="410" height="54" rx="12" fill="#d99a2b"/><g fill="#c8373f"><circle cx="600" cy="436" r="16"/><circle cx="480" cy="436" r="13"/><circle cx="720" cy="436" r="13"/></g><g fill="#fff3cf"><circle cx="370" cy="192" r="17"/><circle cx="600" cy="142" r="19"/><circle cx="830" cy="192" r="17"/></g>',
    "mujer": dia("#caa06a", "tarde") + persona(600, 400, "#7a4f8f", "#a27ab8", 1.5),
    "templo": dia("#cbb58a") + "".join(columna(x, 480, 230) for x in (380, 490, 710, 820)) + '<path d="M310 232L600 110L890 232Z" fill="#f4ebd6"/><rect x="310" y="480" width="580" height="30" fill="#eadfc8"/><rect x="280" y="508" width="640" height="30" fill="#d8caa8"/><rect x="548" y="300" width="104" height="180" fill="#4a3524"/>',
    "lampara": plano("#2b2333", ORO) + llama(800, 290, 1.1) + '<path d="M360 330Q420 290 600 300Q740 300 820 280Q840 320 740 370Q700 440 600 440Q450 440 360 330Z" fill="#b9693a"/><path d="M400 330Q320 290 320 350T430 390" stroke="#b9693a" stroke-width="24" fill="none"/><ellipse cx="590" cy="312" rx="70" ry="14" fill="#7a3f1f"/><rect x="520" y="436" width="160" height="26" rx="10" fill="#8f4d28"/>',
    "casa": dia("#c99c5c", "tarde") + casa(400, 520, 400, 300, "#e0c08c", False) + '<path d="M300 520Q290 420 330 380Q370 420 350 520ZM860 520Q850 400 890 350Q940 400 920 520Z" fill="#3f7d4f"/>',
    "columnas": plano("#31506b") + "".join(columna(x, 500, 330) for x in (330, 600, 870)) + '<rect x="250" y="110" width="700" height="46" fill="#f4ebd6"/><rect x="250" y="506" width="700" height="34" fill="#d8caa8"/>',
    "libro": plano("#234a5c", ORO) + '<path d="M600 190Q470 130 320 170V450Q470 410 600 470Q730 410 880 450V170Q730 130 600 190Z" fill="#fbf1d8"/><path d="M600 190V470" stroke="#c9b994" stroke-width="8"/><path d="M370 225Q470 205 550 240M370 275Q470 255 550 290M370 325Q470 305 550 340M650 240Q730 205 830 225M650 290Q730 255 830 275M650 340Q730 305 830 325" stroke="#9c8a66" stroke-width="8" fill="none"/>',
    "mudo": plano("#31506b") + f'<circle cx="600" cy="300" r="180" fill="{PIEL}"/><circle cx="535" cy="250" r="18" fill="#3a2614"/><circle cx="665" cy="250" r="18" fill="#3a2614"/><path d="M505 205Q535 185 565 205M635 205Q665 185 695 205" stroke="#3a2614" stroke-width="12" fill="none" stroke-linecap="round"/><path d="M530 375H670" stroke="#3a2614" stroke-width="14" stroke-linecap="round"/><path d="M550 350V400M585 350V400M620 350V400M655 350V400" stroke="#3a2614" stroke-width="9"/>',
    "langosta": plano("#e2c27a") + langosta(),
    "cantaro": dia("#caa06a", "tarde") + '<path d="M540 170H660Q650 220 690 260Q770 350 690 470Q660 510 600 510T510 470Q430 350 510 260Q550 220 540 170Z" fill="#b9693a"/><ellipse cx="600" cy="170" rx="66" ry="17" fill="#7a3f1f"/><path d="M666 190Q780 190 722 300M534 190Q420 190 478 300" stroke="#b9693a" stroke-width="24" fill="none"/><path d="M468 340Q600 380 732 340M470 390Q600 430 730 390" stroke="#f3e3bd" stroke-width="10" fill="none"/>',
    "arpa": plano("#3c2a5c", ORO) + arpa(),
    "arbol": dia("#8fae5a") + arbol(),
    "cuervo": dia("#b79a6a", "tarde") + cuervo(400, 260, 1.2) + cuervo(800, 380, 1.5, -1),
    "tunica": plano("#2b3a55") + tunica(),
    "zarza": dia("#b98a4a", "tarde") + '<path d="M600 520Q590 420 480 330M600 520Q610 400 600 270M600 520Q620 420 730 330M545 400L450 400M655 400L750 410" stroke="#5a3a1c" stroke-width="16" fill="none" stroke-linecap="round"/>' + "".join(f'<ellipse cx="{600 + r.randint(-150, 150)}" cy="{340 + r.randint(-90, 80)}" rx="26" ry="14" fill="#3f7d4f" transform="rotate({r.randint(-40, 40)} 600 340)"/>' for _ in range(22)) + llama(480, 400, 1.3) + llama(600, 370, 1.9) + llama(720, 400, 1.35) + llama(545, 470, 1) + llama(660, 470, 1),
    "espigas": dia("#d9a760") + espiga(600, 540, 0) + espiga(590, 540, -14) + espiga(610, 540, 14) + espiga(580, 540, -27) + espiga(620, 540, 27) + '<rect x="556" y="452" width="88" height="26" rx="10" fill="#8a5a2b"/>',
    "pregunta": plano("#234a5c", ORO) + f'<path d="M500 220Q500 120 600 120T700 220Q700 280 640 310Q600 330 600 390" stroke="{ORO}" stroke-width="56" fill="none" stroke-linecap="round"/><circle cx="600" cy="475" r="34" fill="{ORO}"/>',
}

DEFS = ('<defs><linearGradient id="noche" x2="0" y2="1"><stop stop-color="#0b1b40"/><stop offset="1" stop-color="#3b4f8f"/></linearGradient>'
        '<linearGradient id="dia" x2="0" y2="1"><stop stop-color="#5fa8d8"/><stop offset="1" stop-color="#f7e3b5"/></linearGradient>'
        '<linearGradient id="tarde" x2="0" y2="1"><stop stop-color="#c96f4a"/><stop offset="1" stop-color="#f8dc9c"/></linearGradient></defs>')

SALIDA.mkdir(exist_ok=True)
for nombre, cuerpo in ESCENAS.items():
    (SALIDA / f"{nombre}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">{DEFS}{cuerpo}</svg>', "utf-8")
print(len(ESCENAS), "ilustraciones")
