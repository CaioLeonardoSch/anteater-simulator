# Confere e desenha as plantas do modo Cupinzeiro.
# Uso, na pasta do projeto (só precisa do Python):
#   python3 tools/planta_cupinzeiro.py
# Lê data/cupinzeiro_mapa.json e data/cupinzeiro_torre.json, para com um erro se
# algo não fecha (soma dos insetos, ninho fora do lugar, sala apertada...) e
# escreve docs/plantas/mapa.svg e docs/plantas/torre.svg.
"""Plantas do modo Cupinzeiro: conferência e desenho em SVG."""
import json
import math
import os
import random

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLHOS = 0.72      # altura dos olhos do tamanduá (m)
ANDAR = 2.8       # velocidade andando (m/s)
TIPOS = {
    "sauva": ("Formigueiro de saúva", "#C2542D"),
    "tronco": ("Tronco caído", "#8A5A34"),
    "oca": ("Árvore oca", "#2F7D4F"),
    "papelao": ("Ninho de papelão", "#6B4E9B"),
    "murundu": ("Murundu", "#D08A2E"),
}
FONTE = "font-family='Alegreya Sans, Segoe UI, Helvetica, Arial, sans-serif'"


def milhar(n):
    return f"{n:,}".replace(",", " ")


def ler(nome):
    with open(os.path.join(RAIZ, "data", nome), encoding="utf-8") as f:
        return json.load(f)


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def dist_linha(p, pts):
    """Distância de um ponto a uma linha quebrada."""
    melhor = 1e9
    for a, b in zip(pts, pts[1:]):
        dx, dz = b[0] - a[0], b[1] - a[1]
        t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / (dx * dx + dz * dz)))
        melhor = min(melhor, dist(p, (a[0] + t * dx, a[1] + t * dz)))
    return melhor


def dentro(p, pol):
    d = False
    for (x1, z1), (x2, z2) in zip(pol, pol[1:] + pol[:1]):
        if (z1 > p[1]) != (z2 > p[1]) and p[0] < (x2 - x1) * (p[1] - z1) / (z2 - z1) + x1:
            d = not d
    return d


def pol_mata(m):
    return m["limite_campo_mata"] + m["limite_mata_campo"][::-1]


def zona(p, m):
    if dentro(p, pol_mata(m)):
        return 2
    return 1 if dist(p, m["caverna"]["pos"]) < dist(p, m["torre"]["pos"]) else 3


def medidas(a, t):
    """Raios (m) de um andar: galeria por fora e por dentro, salas por fora e por dentro."""
    gal_fora = a["raio"] - a["parede"]
    gal_dentro = gal_fora - a["galeria"]
    sala_fora = gal_dentro - 0.7
    sala_dentro = a["chamine"] + 0.6 if len(a["salas"]) > 1 else 0.0
    return gal_fora, gal_dentro, sala_fora, sala_dentro


# ---------------------------------------------------------------- conferência
def conferir(m, t):
    n = m["ninhos"]
    soma_n = sum(x["insetos"] for x in n)
    soma_t = 0
    for a in t["andares"]:
        s = sum(x["insetos"] for x in a["salas"])
        assert s == a["insetos"], f"andar {a['andar']}: salas somam {s}"
        soma_t += s
    assert soma_n + soma_t == m["insetos"], f"total {soma_n + soma_t}"
    assert len({x["id"] for x in n}) == len(n)
    certa = {"sauva": 1, "tronco": 2, "oca": 2, "papelao": 2, "murundu": 3}
    perto = 1e9
    for i, x in enumerate(n):
        p = x["pos"]
        assert math.hypot(*p) < m["raio"] - 9, f"{x['id']} perto demais do paredão"
        assert zona(p, m) == certa[x["tipo"]], f"{x['id']} na zona errada"
        assert dist_linha(p, m["corrego"]["pontos"]) > 4, f"{x['id']} no córrego"
        assert dist(p, m["lagoa"]["pos"]) > m["lagoa"]["raio"] + 2, f"{x['id']} na lagoa"
        assert dist(p, m["torre"]["pos"]) > m["torre"]["raio"] + 6 , f"{x['id']} no cupinzeiro"
        assert dist_linha(p, m["trilha"]) > 4, f"{x['id']} em cima da trilha"
        for y in n[i + 1:]:
            perto = min(perto, dist(p, y["pos"]))
    assert perto > 9, f"ninhos a {perto:.1f} m"
    for a in m["arbustos"]:
        assert dist_linha(a, m["trilha"]) > 3, f"arbusto {a} em cima da trilha"
    # Áreas das zonas, contando quadradinhos de 1 m.
    r = m["raio"]
    area = {1: 0, 2: 0, 3: 0}
    for x in range(-r, r):
        for z in range(-r, r):
            p = (x + 0.5, z + 0.5)
            if math.hypot(*p) < r and dist(p, m["torre"]["pos"]) > m["torre"]["raio"]:
                area[zona(p, m)] += 1
    print("Zona  área (m²)  ninhos  insetos")
    for z in (1, 2, 3):
        do = [x for x in n if certa[x["tipo"]] == z]
        extra = soma_t if z == 3 else 0
        print(f"{z}     {area[z]:7d}   {len(do):4d}   {milhar(sum(x['insetos'] for x in do) + extra)}")
    for k, (nome, _) in TIPOS.items():
        q = [x["insetos"] for x in n if x["tipo"] == k]
        print(f"  {nome}: {len(q)}, de {min(q)} a {max(q)}, {milhar(sum(q))} ao todo")
    esp = math.sqrt(area[2] / m["mata"]["arvores"])
    print(f"Mata: uma árvore a cada {area[2] / m['mata']['arvores']:.0f} m² (uns {esp:.1f} m entre elas)")
    # O cupinzeiro aparece por cima da mata, visto da caverna?
    c, alvo = m["caverna"]["pos"], m["torre"]["pos"]
    total = dist(c, alvo)
    pior = 0
    for d in range(1, int(total)):
        p = [c[i] + (alvo[i] - c[i]) * d / total for i in (0, 1)]
        if dentro(p, pol_mata(m)):
            beira = dist_linha(p, m["limite_campo_mata"])
            alt = m["mata"]["altura_beira"][1] if beira < 15 else m["mata"]["altura_dentro"][1]
            pior = max(pior, (alt - OLHOS) / d)
    corte = OLHOS + pior * total
    assert corte < m["torre"]["altura"] * 0.7, "a mata tapa o cupinzeiro"
    print(f"Da caverna ({total:.0f} m), as copas tapam os primeiros {corte:.0f} m do cupinzeiro; "
          f"aparecem {m['torre']['altura'] - corte:.0f} dos {m['torre']['altura']} m")
    cam = sum(dist(a, b) for a, b in zip(m["trilha"], m["trilha"][1:]))
    print(f"Trilha da caverna ao cupinzeiro: {cam:.0f} m ({cam / ANDAR / 60:.1f} min andando)")
    # Torre
    subida = 0
    print("Andar  raio  salas  insetos  sala (larg. x fundo)  galeria  rampa")
    for i, a in enumerate(t["andares"]):
        gf, gd, sf, sd = medidas(a, t)
        ns = len(a["salas"])
        larg = 2 * math.pi * (sf + sd) / 2 / ns - t["espessura_entre_salas"] if ns > 1 else 2 * sf
        fundo = sf - sd if ns > 1 else 2 * sf
        assert larg > 5 and fundo > 4.5, f"andar {i + 1}: sala {larg:.1f} x {fundo:.1f}"
        assert a["galeria"] > 2.3
        ram = "—"
        if "rampa" in a:
            meio = (gf + gd) / 2
            arco = math.radians(a["rampa"]["arco"]) * meio
            inc = math.degrees(math.atan(t["altura_andar"] / arco))
            assert inc < 25, f"andar {i + 1}: rampa de {inc:.0f}°"
            subida += 2 * math.pi * meio
            ram = f"{inc:.0f}°"
        print(f"{a['andar']:5d} {a['raio']:5.1f} {ns:6d} {milhar(a['insetos']):>8}  {larg:5.1f} x {fundo:4.1f} m"
              f"          {a['galeria']:.1f} m   {ram}")
        if i:
            assert a["raio"] < t["andares"][i - 1]["raio"]
    print(f"Salas: {sum(len(a['salas']) for a in t['andares'])}. Do chão ao topo, passando por todas as portas: "
          f"{subida:.0f} m ({subida / ANDAR / 60:.0f} min andando)")
    print(f"Total: {milhar(soma_n + soma_t)} insetos")


# -------------------------------------------------------------------- desenho
def texto(x, y, s, tam=15, cor="#3A2A1C", peso=400, anc="start", halo=False):
    h = " stroke='#FFF8E8' stroke-width='4' paint-order='stroke' stroke-linejoin='round'" if halo else ""
    return (f"<text x='{x:.1f}' y='{y:.1f}' font-size='{tam}' fill='{cor}' font-weight='{peso}' "
            f"text-anchor='{anc}' {FONTE}{h}>{s}</text>")


def linha(pts, cor, larg, extra=""):
    d = " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
    return (f"<polyline points='{d}' fill='none' stroke='{cor}' stroke-width='{larg}' "
            f"stroke-linecap='round' stroke-linejoin='round' {extra}/>")


def simbolo(tipo, x, y, r):
    cor = TIPOS[tipo][1]
    b = f"fill='{cor}' stroke='#FFF8E8' stroke-width='2'"
    if tipo == "tronco":
        return f"<rect x='{x - r * 1.35:.1f}' y='{y - r * .6:.1f}' width='{r * 2.7:.1f}' height='{r * 1.2:.1f}' rx='{r * .5:.1f}' {b}/>"
    if tipo == "papelao":
        return f"<path d='M{x:.1f} {y - r * 1.2:.1f} L{x + r * 1.2:.1f} {y:.1f} L{x:.1f} {y + r * 1.2:.1f} L{x - r * 1.2:.1f} {y:.1f} Z' {b}/>"
    if tipo == "murundu":
        return f"<path d='M{x:.1f} {y - r * 1.2:.1f} L{x + r * 1.2:.1f} {y + r:.1f} L{x - r * 1.2:.1f} {y + r:.1f} Z' {b}/>"
    s = f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r:.1f}' {b}/>"
    if tipo == "oca":
        s += f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r * .4:.1f}' fill='#FFF8E8'/>"
    return s


def desenhar_mapa(m, t):
    E, C, LARG, ALT = 4.4, 590, 1600, 1180
    X = lambda p: (C + p[0] * E, C + p[1] * E)
    o = [f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {LARG} {ALT}' width='{LARG}' height='{ALT}'>",
         f"<rect width='{LARG}' height='{ALT}' fill='#FFF8E8'/>",
         f"<defs><clipPath id='c'><circle cx='{C}' cy='{C}' r='{m['raio'] * E}'/></clipPath></defs>",
         f"<circle cx='{C}' cy='{C}' r='{m['raio'] * E + 9}' fill='#C98A5C'/>",
         "<g clip-path='url(#c)'>",
         f"<rect width='{LARG}' height='{ALT}' fill='#EBCF86'/>"]
    pol = pol_mata(m)
    o.append("<polygon points='" + " ".join("%.1f,%.1f" % X(p) for p in pol) + "' fill='#A9BE8A'/>")
    # Árvores de enfeite: só para dar a ideia da mata (o jogo sorteia as dele).
    sorte, postas, livres = random.Random(7), 0, m["ninhos"]
    for _ in range(40000):
        if postas == m["mata"]["arvores"]:
            break
        p = (sorte.uniform(-125, 125), sorte.uniform(-125, 125))
        if (math.hypot(*p) > 122 or not dentro(p, pol) or dist_linha(p, m["corrego"]["pontos"]) < 3
                or dist_linha(p, m["trilha"]) < 3 or dist(p, m["lagoa"]["pos"]) < m["lagoa"]["raio"] + 1
                or any(dist(p, x["pos"]) < 3.5 for x in livres)):
            continue
        x, y = X(p)
        o.append(f"<circle cx='{x:.0f}' cy='{y:.0f}' r='{sorte.uniform(5, 8):.1f}' fill='#6F9160' opacity='.45'/>")
        postas += 1
    o.append(linha([X(p) for p in m["corrego"]["pontos"]], "#5FA3B8", m["corrego"]["largura"] * E))
    x, y = X(m["lagoa"]["pos"])
    o.append(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{m['lagoa']['raio'] * E}' fill='#5FA3B8'/>")
    por_id = {n["id"]: n for n in m["ninhos"]}
    for nid, a in m["trilhas_formigas"]:
        o.append(linha([X(por_id[nid]["pos"]), X(m["arbustos"][a])], "#A8522F", 1.6, "stroke-dasharray='2 5'"))
    for a in m["arbustos"]:
        x, y = X(a)
        o.append(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='6' fill='#7F9A4A'/>")
    o.append(linha([X(p) for p in m["trilha"]], "#FFF3D6", 7, "opacity='.9'"))
    x, y = X(m["torre"]["pos"])
    for i, a in enumerate(t["andares"]):
        o.append(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{a['raio'] * E:.1f}' fill='{'#B5603A' if i % 2 == 0 else '#C06E45'}'/>")
    o.append("</g>")
    for n in m["ninhos"]:
        x, y = X(n["pos"])
        o.append(simbolo(n["tipo"], x, y, 5 + n["insetos"] / 620))
    o.append(texto(x := X(m["torre"]["pos"])[0], X(m["torre"]["pos"])[1] - 2, "Cupinzeiro", 19, "#FFF8E8", 700, "middle"))
    o.append(texto(x, X(m["torre"]["pos"])[1] + 18, "192 mil", 17, "#FFF8E8", 400, "middle"))
    cx, cy = X(m["caverna"]["pos"])
    o.append(f"<circle cx='{cx:.1f}' cy='{cy:.1f}' r='15' fill='#3A2A1C' stroke='#FFF8E8' stroke-width='3'/>")
    o.append(texto(cx - 24, cy + 32, "Caverna (começo)", 17, "#3A2A1C", 700, "middle", True))
    for p, s in (((-8, 103), "1 · Cerrado aberto"), ((76, 52), "2 · Mata de galeria"), ((86, -8), "3 · Campo de murundus")):
        x, y = X(p)
        o.append(texto(x, y, s, 21, "#3A2A1C", 700, "middle", True))
    x, y = X(m["lagoa"]["pos"])
    o.append(texto(x, y + 5, "Lagoa", 15, "#FFF8E8", 700, "middle"))
    # Escala, norte e sol
    o.append(linha([(60, 1140), (60 + 50 * E, 1140)], "#3A2A1C", 3))
    o.append(texto(60, 1130, "50 m", 15))
    o.append(linha([(60, 110), (60, 60)], "#3A2A1C", 3) + "<path d='M60 48 L52 66 L68 66 Z' fill='#3A2A1C'/>")
    o.append(texto(60, 130, "Norte", 15, anc="middle"))
    s = (C - .88 * 560, C - .47 * 560)
    o.append(f"<circle cx='{s[0]:.0f}' cy='{s[1] - 40:.0f}' r='14' fill='#F0A830'/>" + texto(s[0], s[1] - 62, "Sol", 15, anc="middle"))
    # Legenda
    lx, ly = 1215, 90
    o.append(texto(lx, ly, "O mapa do Cupinzeiro", 28, peso=700))
    o.append(texto(lx, ly + 26, "300 mil insetos, 250 m de ponta a ponta", 16))
    ly += 78
    for k, (nome, _) in TIPOS.items():
        q = [n["insetos"] for n in m["ninhos"] if n["tipo"] == k]
        o.append(simbolo(k, lx + 14, ly - 5, 10))
        o.append(texto(lx + 42, ly, f"{nome}: {len(q)}", 18, peso=700))
        o.append(texto(lx + 42, ly + 21, f"de {milhar(min(q))} a {milhar(max(q))} em cada um", 15))
        ly += 60
    o.append(texto(lx, ly, "Quanto maior o símbolo, mais insetos.", 15))
    ly += 48
    for cor, s, larg in (("#E3C98F", "Trilha: o caminho sugerido", 7), ("#5FA3B8", "Córrego raso, dá para atravessar", 9)):
        o.append(linha([(lx, ly - 5), (lx + 30, ly - 5)], cor, larg) + texto(lx + 42, ly, s, 16))
        ly += 30
    o.append(linha([(lx, ly - 5), (lx + 30, ly - 5)], "#A8522F", 2, "stroke-dasharray='2 5'") + texto(lx + 42, ly, "Fila de formigas até o arbusto", 16))
    ly += 30
    o.append(f"<circle cx='{lx + 15}' cy='{ly - 5}' r='8' fill='#6F9160' opacity='.6'/>" + texto(lx + 42, ly, "Árvore de enfeite (1 000)", 16))
    ly += 54
    zs = {1: ["sauva"], 2: ["tronco", "oca", "papelao"], 3: ["murundu"]}
    o.append(texto(lx, ly, "Insetos por zona", 18, peso=700))
    for z, nome in ((1, "Cerrado aberto"), (2, "Mata de galeria"), (3, "Murundus")):
        ly += 27
        o.append(texto(lx, ly, nome, 16) + texto(lx + 300, ly, milhar(sum(n["insetos"] for n in m["ninhos"] if n["tipo"] in zs[z])), 16, anc="end"))
    ly += 27
    o.append(texto(lx, ly, "Cupinzeiro gigante", 16) + texto(lx + 300, ly, milhar(sum(a["insetos"] for a in t["andares"])), 16, anc="end"))
    o.append("</svg>")
    return "\n".join(o)


def setor(cx, cy, r1, r2, a1, a2, cor, extra=""):
    """Pedaço de anel; ângulos em graus, 0 = norte, no sentido do relógio."""
    P = lambda r, a: (cx + r * math.sin(math.radians(a)), cy - r * math.cos(math.radians(a)))
    g = 1 if a2 - a1 > 180 else 0
    p = [P(r2, a1), P(r2, a2), P(r1, a2), P(r1, a1)]
    return (f"<path d='M{p[0][0]:.1f} {p[0][1]:.1f} A{r2:.1f} {r2:.1f} 0 {g} 1 {p[1][0]:.1f} {p[1][1]:.1f} "
            f"L{p[2][0]:.1f} {p[2][1]:.1f} A{r1:.1f} {r1:.1f} 0 {g} 0 {p[3][0]:.1f} {p[3][1]:.1f} Z' fill='{cor}' {extra}/>")


def desenhar_andar(o, t, i, cx, cy, E):
    a = t["andares"][i]
    gf, gd, sf, sd = medidas(a, t)
    P = lambda r, g: (cx + r * E * math.sin(math.radians(g)), cy - r * E * math.cos(math.radians(g)))
    o.append(f"<circle cx='{cx}' cy='{cy}' r='{a['raio'] * E:.1f}' fill='#8A4A2E'/>")
    o.append(f"<circle cx='{cx}' cy='{cy}' r='{gf * E:.1f}' fill='#F0D9A8'/>")
    o.append(f"<circle cx='{cx}' cy='{cy}' r='{gd * E:.1f}' fill='#8A4A2E'/>")
    ns = len(a["salas"])
    # Paredes entre a galeria e o mundo: janelas e entrada.
    for w in a["janelas"]:
        o.append(setor(cx, cy, gf * E - 1, a["raio"] * E + 1, w - 60 / a["raio"], w + 60 / a["raio"], "#9CCBE0"))
    if i == 0:
        e = t["entrada"]
        o.append(setor(cx, cy, gf * E - 1, a["raio"] * E + 1, e - 5, e + 5, "#FFF8E8"))
        x, y = P(a["raio"] + 2.0, e)
        o.append(texto(x, y + 8, "Entrada", 15, peso=700, anc="end"))
    rampa = a.get("rampa")
    if rampa:
        o.append(setor(cx, cy, gd * E, gf * E, rampa["comeco"], rampa["comeco"] + rampa["arco"], "#D08A2E"))
        for k in range(1, 9):
            g = rampa["comeco"] + rampa["arco"] * k / 9
            o.append(linha([P(gd, g), P(gf, g)], "#8A4A2E", 1.2))
    if ns == 1:
        o.append(f"<circle cx='{cx}' cy='{cy}' r='{sf * E:.1f}' fill='#F3B7A0'/>")
        o.append(texto(cx, cy - 4, "Rainha-mãe", 17, peso=700, anc="middle") + texto(cx, cy + 16, milhar(a["insetos"]), 15, anc="middle"))
        o.append(setor(cx, cy, sf * E - 1, gd * E + 1, 235, 255, "#5B2E1E"))
        return
    passo = 360 / ns
    for k, s in enumerate(a["salas"]):
        c = t["primeira_sala"] + passo * k
        f = math.degrees(t["espessura_entre_salas"] / 2 / ((sf + sd) / 2))
        o.append(setor(cx, cy, sd * E, sf * E, c - passo / 2 + f, c + passo / 2 - f, "#F3B7A0" if s["salao"] else "#F7E6C4"))
        porta = 40 / sf
        atras = rampa and all(rampa["comeco"] - 4 < (c + d) % 360 < rampa["comeco"] + rampa["arco"] + 4 for d in (-porta, porta))
        if atras:   # atrás da rampa: a passagem é pela sala vizinha
            g = c + passo / 2 if (c % 360) > rampa["comeco"] + rampa["arco"] / 2 else c - passo / 2
            r = (sf * 2 + sd) / 3
            o.append(linha([P(r - .9, g), P(r + .9, g)], "#5B2E1E", t["espessura_entre_salas"] * E * 1.6))
        else:
            o.append(setor(cx, cy, sf * E - 1, gd * E + 1, c - porta, c + porta, "#5B2E1E"))
        if s["salao"]:
            o.append(setor(cx, cy, a["chamine"] * E - 1, sd * E + 1, c - 22, c + 22, "#F3B7A0"))
        x, y = P((sf * 1.15 + sd) / 2.15, c)
        o.append(texto(x, y + 5, milhar(s["insetos"]), 13 if ns > 6 else 15, anc="middle"))
    o.append(f"<circle cx='{cx}' cy='{cy}' r='{a['chamine'] * E:.1f}' fill='#3A2A1C'/>")


def desenhar_torre(t):
    LARG, ALT = 1600, 1220
    o = [f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {LARG} {ALT}' width='{LARG}' height='{ALT}'>",
         f"<rect width='{LARG}' height='{ALT}' fill='#FFF8E8'/>",
         texto(60, 62, "O cupinzeiro por dentro", 28, peso=700),
         texto(60, 88, "Cortado ao meio, de lado", 17)]
    E, cx, base = 11.2, 345, 1010
    maximo = max(a["insetos"] for a in t["andares"])
    fora = []
    for a in t["andares"]:
        fora += [(a["raio"], a["piso"]), (a["raio"], a["piso"] + 4.8)]
    fora.append((7.5, 60))
    fora.append((3.0, 65))
    pts = [(cx - r * E, base - h * E) for r, h in fora] + [(cx, base - 68 * E)] + [(cx + r * E, base - h * E) for r, h in fora[::-1]]
    o.append("<polygon points='" + " ".join(f"{x:.1f},{y:.1f}" for x, y in pts) + "' fill='#8A4A2E'/>")
    for i, a in enumerate(t["andares"]):
        gf, gd, sf, sd = medidas(a, t)
        y1, h = base - (a["piso"] + t["pe_direito"]) * E, t["pe_direito"] * E
        for lado in (-1, 1):
            def caixa(r1, r2, cor):
                x = cx + lado * r1 * E if lado > 0 else cx - r2 * E
                return f"<rect x='{x:.1f}' y='{y1:.1f}' width='{(r2 - r1) * E:.1f}' height='{h:.1f}' rx='9' fill='{cor}'/>"
            gal_fora = min(gf, a["raio"] - 1.0)
            o.append(caixa(gd, gal_fora, "#D08A2E" if lado > 0 and "rampa" in a else "#F0D9A8"))
            if len(a["salas"]) > 1:
                o.append(caixa(sd, sf, "#F7E6C4"))
        if len(a["salas"]) == 1:
            o.append(f"<rect x='{cx - sf * E:.1f}' y='{y1:.1f}' width='{2 * sf * E:.1f}' height='{h:.1f}' rx='12' fill='#F3B7A0'/>")
            o.append(texto(cx, y1 + h / 2 + 6, "Rainha-mãe", 16, peso=700, anc="middle"))
        x = cx + 25 * E + 22
        y = y1 + h / 2
        o.append(texto(x, y + 1, f"{a['andar']} · {a['tema']}", 16, peso=700))
        o.append(texto(x, y + 19, f"{milhar(a['insetos'])} · {len(a['salas'])} sala{'s' if len(a['salas']) > 1 else ''}", 14))
        o.append(f"<rect x='{x}' y='{y + 25:.1f}' width='{a['insetos'] / maximo * 150:.0f}' height='5' rx='2' fill='#B5603A'/>")
    ch = t["andares"][0]["chamine"]
    topo = t["andares"][8]
    o.append(f"<polygon points='{cx - ch * E:.1f},{base} {cx + ch * E:.1f},{base} {cx + topo['chamine'] * E:.1f},{base - 53 * E:.1f} {cx - topo['chamine'] * E:.1f},{base - 53 * E:.1f}' fill='#3A2A1C'/>")
    o.append(f"<text transform='translate({cx + 6} {base - 200}) rotate(-90)' font-size='17' fill='#FFF8E8' {FONTE}>Chaminé: pular para descer</text>")
    o.append(linha([(40, base), (650, base)], "#3A2A1C", 3))
    o.append(linha([(60, base + 40), (60 + 10 * E, base + 40)], "#3A2A1C", 3) + texto(60, base + 62, "10 m", 15))
    o.append(texto(cx + 60, base + 34, "Rampa sempre do lado leste (na sombra);", 15))
    o.append(texto(cx + 60, base + 54, "mais janelas do lado do sol, a oeste", 15))
    # Andares vistos de cima
    o.append(texto(880, 62, "Quatro andares vistos de cima", 28, peso=700))
    o.append(texto(880, 88, "Os números são os cupins de cada sala. O norte fica para cima.", 17))
    e2 = 6.7
    for i, x, y in ((0, 1055, 320), (4, 1415, 320), (8, 1055, 760), (9, 1415, 760)):
        desenhar_andar(o, t, i, x, y, e2 if i < 8 else 12)
        o.append(texto(x, y + 205, f"Andar {i + 1} · {t['andares'][i]['tema']}", 19, peso=700, anc="middle"))
        if i >= 8:
            o.append(texto(x, y + 226, "(desenhado maior)", 14, anc="middle"))
    ly = 1055
    for k, (cor, s) in enumerate((("#F7E6C4", "Sala"), ("#F3B7A0", "Salão do tema, ligado à chaminé"),
                                 ("#5B2E1E", "Porta de barro (Cavar fundo)"), ("#F0D9A8", "Galeria, o corredor em volta"),
                                 ("#D08A2E", "Rampa para o andar de cima"), ("#9CCBE0", "Janela"))):
        x, y = 880 + (k % 2) * 350, ly + (k // 2) * 34
        o.append(f"<rect x='{x}' y='{y - 15}' width='22' height='18' rx='4' fill='{cor}' stroke='#8A4A2E'/>" + texto(x + 32, y, s, 16))
    o.append(texto(880, ly + 112, "A sala que fica atrás da rampa não tem porta na galeria: a entrada é pela sala vizinha.", 16))
    o.append("</svg>")
    return "\n".join(o)


def main():
    m, t = ler("cupinzeiro_mapa.json"), ler("cupinzeiro_torre.json")
    conferir(m, t)
    pasta = os.path.join(RAIZ, "docs", "plantas")
    os.makedirs(pasta, exist_ok=True)
    for nome, svg in (("mapa.svg", desenhar_mapa(m, t)), ("torre.svg", desenhar_torre(t))):
        with open(os.path.join(pasta, nome), "w", encoding="utf-8", newline="\n") as f:
            f.write(svg + "\n")


if __name__ == "__main__":
    main()
