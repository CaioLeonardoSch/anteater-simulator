extends Node
## Estado da partida: formigas comidas, pontos, habilidades compradas,
## atributos do tamanduá, recorde e o jogo salvo.
##
## Economia: cada formiga comida conta 1 e cada 10 formigas valem 1 ponto; a
## rainha vale 200 formigas (20 pontos). Cada ninho limpo dá mais NEST_BONUS
## pontos na hora. Cada habilidade tem o seu preço. Os pontos gastos podem ser
## devolvidos de graça ("Redistribuir pontos").

signal ants_eaten_changed(total: int, delta: int)
## Ganhou pontos sem comer (bônus de ninho limpo).
signal bonus_earned(points: int)
## Uma habilidade que ainda não dava para comprar agora cabe nos pontos.
signal upgrade_affordable(id: String)
signal upgrade_purchased(id: String)
## Chegou num marco da área (1 a 8): mais habilidades abrem na árvore.
signal marco_reached(index: int)
signal skills_reset
signal level_completed(time_sec: float)
signal frenzy_changed(active: bool)
signal run_reset
## Modo contra o relógio: chegou numa parcial (25%, 50%...). `diff` = diferença
## para a mesma parcial do recorde (INF se ainda não houver recorde).
signal split_reached(index: int, time_sec: float, diff: float)
## Conquista destravada (na demo só fica registrada; veja achievements.gd).
signal achievement_unlocked(id: String)
## Achou uma formiga colecionável (scripts/collectibles.gd) neste jogo.
signal collectible_found(id: String)

const Achievements := preload("res://scripts/achievements.gd")
const Collectibles := preload("res://scripts/collectibles.gd")

## Insetos da área ao todo (cada rainha conta como 200): o padrão é o da área 1
## (a clareira); World.build troca pelo da área (AreaConfig.total_insects).
var goal := 10000
## Formigas comidas para ganhar 1 ponto.
const ANTS_PER_POINT := 10
## Quanto dura o Frenesi (depois de comer uma tanajura ou um cogumelo), em segundos.
const FRENZY_TIME := 6.0
## Segundos a mais por tanajura ou cogumelo comido com o Frenesi já ligado.
const FRENZY_EXTRA := 3.0
const SafeFile := preload("res://scripts/autoload/safe_file.gd")
const RECORD_PATH := "user://save.cfg"
## Versões antigas tinham um jogo salvo só: ele vira o jogo 1.
const OLD_SAVE_PATH := "user://jogo_salvo.json"
## Quantos jogos salvos dá para ter.
const SLOTS := 3
## Versão do jogo salvo: saves de versões com outro mapa não são carregados.
## Versão 8: a área 1 ficou menor (8 formigueiros), então os saves antigos não abrem.
## Versão 9: 8 marcos e bônus por ninho limpo; a 8 abre e é convertida (from_save).
const SAVE_VERSION := 9
const SAVE_VERSIONS_OK := [8, 9]
## Modos de jogo. Contra o relógio é o speedrun: cronômetro na tela, tempos
## parciais e um recorde só dele. O tempo só corre com o jogo rodando (pausa,
## mapa e habilidades param o relógio), então dá para comparar jogos.
const MODE_NORMAL := "normal"
const MODE_CLOCK := "relogio"
## Parciais do modo contra o relógio (parte dos insetos comidos).
const SPLITS := [0.25, 0.5, 0.75, 1.0]

## Os 5 ramos. "lines" = nomes das linhas (quando o ramo se divide).
## "region" = só pode ser comprada ao chegar nessa região.
const BRANCHES := [
	{"id": "lingua", "name": "Língua", "color": Color(0.96, 0.45, 0.55), "lines": ["Bocado", "Destreza", "Comprimento", "Mira", "Olheiro"]},
	{"id": "garras", "name": "Garras", "color": Color(0.95, 0.70, 0.30), "lines": ["Força", "Tremor", "Rapidez", "Cavar fundo"]},
	{"id": "patas", "name": "Patas", "color": Color(0.45, 0.75, 0.55), "lines": ["Corrida", "Respiro", "Passada", "Fôlego"]},
	{"id": "faro", "name": "Faro", "color": Color(0.55, 0.70, 0.98), "lines": ["Rastro", "Família"]},
	{"id": "escalada", "name": "Escalada", "color": Color(0.80, 0.62, 0.42), "lines": [], "region": "Área 2"},
]

## Marcos da área 1 (no lugar das travas por insetos). Cada habilidade diz
## quando abre ("unlock"): sem a chave, desde o começo; 1 a 8, no marco;
## AREA2, só na área 2 (não abre na demo). Ver docs/pesquisa-habilidades.md,
## seção 14.
## Os marcos de quantidade (insetos comidos) abrem a potência e chegam sempre,
## na mesma ordem. Os de façanha (câmara, ninho, rainha) dão chaves de
## presente e podem atrasar sem travar a linha principal.
##   1: comer 200 insetos (o Farejar vem de presente).
##   2: abrir a primeira câmara.
##   3: comer 1 000 insetos.
##   4: limpar o primeiro ninho (Cavar fundo nível 1 vem de presente).
##   5: comer 3 500 insetos.
##   6: comer 6 000 insetos.
##   7: comer 8 000 insetos.
##   8: só falta o buraco da rainha (Cavar fundo nível 2 vem de presente).
## "skill" é a habilidade que o cartão de objetivo anuncia antes ("Tremor
## nível 1 · faltam 380 insetos").
const MARCOS := [
	{"index": 1, "title": "O faro despertou", "short": "200", "insects": 200, "skill": "faro_farejar"},
	{"index": 2, "title": "Primeira câmara", "short": "Câmara"},
	{"index": 3, "title": "Petisco", "short": "1 000", "insects": 1000, "skill": "lingua_bocado_2"},
	{"index": 4, "title": "Ninho limpo", "short": "Ninho"},
	{"index": 5, "title": "Chão tremendo", "short": "3 500", "insects": 3500, "skill": "garras_tremor_1"},
	{"index": 6, "title": "Faro apurado", "short": "6 000", "insects": 6000, "skill": "patas_corrida_2"},
	{"index": 7, "title": "Faxina", "short": "8 000", "insects": 8000, "skill": "faro_familia_3"},
	{"index": 8, "title": "Só falta a rainha", "short": "Rainha"},
]
## Os marcos de façanha, pelo nome.
const MARCO_CAMARA := 2
const MARCO_NINHO := 4
const MARCO_RAINHA := 8
const AREA2 := 9
## Habilidades que um marco dá de presente (não gastam pontos e ficam ao
## redistribuir). Cavar fundo nível 1 vem no primeiro ninho limpo ou, se ele
## demorar, aos 3 500 insetos (o que chegar primeiro): quem não limpa ninhos
## não fica sem as câmaras grandes.
const MARCO_GIFTS := {1: ["faro_farejar"], 4: ["garras_fundura_1"], 5: ["garras_fundura_1"],
	8: ["garras_fundura_2"]}
## Pontos que cada ninho limpo dá na hora (8 ninhos: 160 pontos na área 1).
const NEST_BONUS := 20

## Cada habilidade (nó): ramo, posição na árvore (col -1 = topo do ramo,
## centralizado; 0..3 = linhas da esquerda para a direita), o preço de cada
## clique ("costs": 1 a 3 cliques; cada clique é uma melhora pequena), quando
## abre ("unlock", veja MARCOS) e o que precisa estar completo antes. O nó
## seguinte da linha só abre com o anterior completo.
const UPGRADES := [
	# Língua: Lambida Contínua abre as linhas de Bocado (quantos por lambida),
	# Destreza (lambidas por segundo), Comprimento (alcance) e Mira (a língua ir
	# atrás do inseto).
	{"id": "lingua_segurar", "branch": 0, "col": -1, "row": 0, "costs": [5], "requires": [],
		"name": "Lambida Rápida",
		"desc": "Segure o botão para lamber sem parar"},
	{"id": "lingua_bocado_1", "branch": 0, "col": 0, "row": 1, "costs": [8, 14, 22], "requires": ["lingua_segurar"],
		"name": "Bocado nível 1",
		"desc": "Cada lambida pega mais insetos perto da ponta da língua"},
	{"id": "lingua_bocado_2", "branch": 0, "col": 0, "row": 2, "costs": [30, 40, 50], "unlock": 3, "requires": ["lingua_bocado_1"],
		"name": "Bocado nível 2",
		"desc": "Mais insetos por lambida, e a ponta gruda num raio um pouco maior"},
	{"id": "lingua_bocado_3", "branch": 0, "col": 0, "row": 3, "costs": [70, 90], "unlock": AREA2, "requires": ["lingua_bocado_2"],
		"name": "Bocado nível 3",
		"desc": "Ainda mais insetos por lambida, e a ponta gruda num raio ainda maior"},
	{"id": "lingua_bocado_4", "branch": 0, "col": 0, "row": 4, "costs": [160, 200], "unlock": AREA2, "requires": ["lingua_bocado_3"],
		"name": "Bocado nível 4",
		"desc": "Bastante insetos por lambida, e a ponta gruda num raio bem maior"},
	{"id": "lingua_destreza_1", "branch": 0, "col": 1, "row": 1, "costs": [10, 14, 18], "unlock": 1, "requires": ["lingua_segurar"],
		"name": "Destreza nível 1",
		"desc": "Lambidas um pouco mais rápidas"},
	{"id": "lingua_destreza_2", "branch": 0, "col": 1, "row": 2, "costs": [35, 45, 55], "unlock": 5, "requires": ["lingua_destreza_1"],
		"name": "Destreza nível 2",
		"desc": "Lambidas mais rápidas"},
	{"id": "lingua_destreza_3", "branch": 0, "col": 1, "row": 3, "costs": [260], "unlock": AREA2, "requires": ["lingua_destreza_2"],
		"name": "Destreza nível 3",
		"desc": "Lambidas muito mais rápidas"},
	{"id": "lingua_comprimento_1", "branch": 0, "col": 2, "row": 1, "costs": [16, 20, 24], "unlock": 2, "requires": ["lingua_segurar"],
		"name": "Comprimento nível 1",
		"desc": "A língua alcança um pouco mais longe"},
	{"id": "lingua_comprimento_2", "branch": 0, "col": 2, "row": 2, "costs": [60, 80], "unlock": AREA2, "requires": ["lingua_comprimento_1"],
		"name": "Comprimento nível 2",
		"desc": "A língua alcança mais longe"},
	{"id": "lingua_mira_1", "branch": 0, "col": 3, "row": 1, "costs": [12], "requires": ["lingua_segurar"],
		"name": "Mira nível 1",
		"desc": "A língua segue levemente o alvo"},
	{"id": "lingua_mira_2", "branch": 0, "col": 3, "row": 2, "costs": [25, 30, 35], "unlock": 3, "requires": ["lingua_mira_1"],
		"name": "Mira nível 2",
		"desc": "A procura da mira é aumentada"},
	{"id": "lingua_mira_3", "branch": 0, "col": 3, "row": 3, "costs": [110], "unlock": AREA2, "requires": ["lingua_mira_2"],
		"name": "Mira nível 3",
		"desc": "A área de procura da mira é ainda maior"},
	{"id": "lingua_olheiro_1", "branch": 0, "col": 4, "row": 1, "costs": [20], "unlock": 2, "requires": ["lingua_segurar"],
		"name": "Olheiro nível 1",
		"desc": "Enfie a língua no buraco e coma alguns insetos."},
	{"id": "lingua_olheiro_2", "branch": 0, "col": 4, "row": 2, "costs": [20, 30, 40], "unlock": 4, "requires": ["lingua_olheiro_1"],
		"name": "Olheiro nível 2",
		"desc": "Mais formigas são comidas e o tempo de recarga é menor"},
	{"id": "lingua_olheiro_3", "branch": 0, "col": 4, "row": 3, "costs": [120], "unlock": AREA2, "requires": ["lingua_olheiro_2"],
		"name": "Olheiro nível 3",
		"desc": "Ainda mais formigas e carregamento rápido"},
	# Garras: Cavar abre as linhas de Força (moradoras tontas), de Rapidez (o
	# descanso entre usos) e de Fundura (buracos maiores: câmaras grandes e o
	# monte da rainha). A linha do Tremor sai de Força nível 1.
	{"id": "garras_cavar", "branch": 1, "col": -1, "row": 0, "costs": [20], "requires": [],
		"name": "Cavar",
		"desc": "Cave numa câmara pequena fechada"},
	{"id": "garras_forca_1", "branch": 1, "col": 0, "row": 1, "costs": [25, 35], "unlock": 2, "requires": ["garras_cavar"],
		"name": "Força nível 1",
		"desc": "Ao cavar, as formigas ali dentro ficam atordoadas"},
	{"id": "garras_forca_2", "branch": 1, "col": 0, "row": 2, "costs": [40, 50], "unlock": 5, "requires": ["garras_forca_1"],
		"name": "Força nível 2",
		"desc": "Aumenta a duração do atordoamento"},
	{"id": "garras_tremor_1", "branch": 1, "col": 1, "row": 2, "costs": [70], "unlock": 5, "requires": ["garras_forca_1"],
		"name": "Tremor nível 1",
		"desc": "Pule e caia com força. Os insetos próximos ficam atordoados por alguns segundos"},
	{"id": "garras_tremor_2", "branch": 1, "col": 1, "row": 3, "costs": [45, 55, 65], "unlock": AREA2, "requires": ["garras_tremor_1"],
		"name": "Tremor nível 2",
		"desc": "Diminui o tempo de recarga do Tremor"},
	{"id": "garras_tremor_3", "branch": 1, "col": 1, "row": 4, "costs": [300], "unlock": AREA2, "requires": ["garras_tremor_2"],
		"name": "Tremor nível 3",
		"desc": "Aumenta o alcance do Tremor, reduz o tempo de recarga e atrai os insetos para um ponto à sua frente"},
	{"id": "garras_rapidez_1", "branch": 1, "col": 2, "row": 1, "costs": [12, 16, 20], "unlock": 2, "requires": ["garras_cavar"],
		"name": "Rapidez nível 1",
		"desc": "Reduz o tempo de recarga de Cavar"},
	{"id": "garras_rapidez_2", "branch": 1, "col": 2, "row": 2, "costs": [40, 50, 60], "unlock": AREA2, "requires": ["garras_rapidez_1"],
		"name": "Rapidez nível 2",
		"desc": "Reduz ainda mais o tempo de recarga de Cavar e o último nível acelera a velocidade"},
	{"id": "garras_fundura_1", "branch": 1, "col": 3, "row": 1, "costs": [60], "unlock": 4, "requires": ["garras_cavar"],
		"name": "Cavar fundo nível 1",
		"desc": "Cave câmaras grandes fechadas"},
	{"id": "garras_fundura_2", "branch": 1, "col": 3, "row": 2, "costs": [120], "unlock": 8, "requires": ["garras_fundura_1"],
		"name": "Cavar fundo nível 2",
		"desc": "Desmancha um ninho inteiro e revela a rainha"},
	# Patas: correr existe desde o começo, gastando estamina. Fôlego abre as
	# linhas de Corrida (velocidade e o que dá para fazer correndo), Respiro
	# (recuperar mais rápido), Passada (gastar menos correndo) e Fôlego
	# (estamina máxima).
	{"id": "patas_folego", "branch": 2, "col": -1, "row": 0, "costs": [10], "requires": [],
		"name": "Fôlego",
		"desc": "Aumenta a estamina em 50%"},
	{"id": "patas_folego_1", "branch": 2, "col": 3, "row": 1, "costs": [12, 16, 20], "unlock": 3, "requires": ["patas_folego"],
		"name": "Fôlego nível 1",
		"desc": "Aumenta a estamina em até 200%"},
	{"id": "patas_folego_2", "branch": 2, "col": 3, "row": 2, "costs": [50, 60], "unlock": AREA2, "requires": ["patas_folego_1"],
		"name": "Fôlego nível 2",
		"desc": "Aumenta a estamina em até 300%"},
	{"id": "patas_passada_1", "branch": 2, "col": 2, "row": 1, "costs": [8, 12, 16], "unlock": 3, "requires": ["patas_folego"],
		"name": "Passada nível 1",
		"desc": "Aumenta a eficiência da estamina"},
	{"id": "patas_passada_2", "branch": 2, "col": 2, "row": 2, "costs": [25, 35], "unlock": 5, "requires": ["patas_passada_1"],
		"name": "Passada nível 2",
		"desc": "A estamina é consumida numa velocidade muito menor"},
	{"id": "patas_respiro_1", "branch": 2, "col": 1, "row": 1, "costs": [8, 12], "unlock": 3, "requires": ["patas_folego"],
		"name": "Respiro nível 1",
		"desc": "A recuperação de estamina é um pouco mais eficaz"},
	{"id": "patas_respiro_2", "branch": 2, "col": 1, "row": 2, "costs": [20, 30], "unlock": 5, "requires": ["patas_respiro_1"],
		"name": "Respiro nível 2",
		"desc": "A recuperação de estamina é muito eficaz"},
	{"id": "patas_corrida_1", "branch": 2, "col": 0, "row": 1, "costs": [25, 35], "requires": ["patas_folego"],
		"name": "Corrida nível 1",
		"desc": "Corre mais rápido e menos insetos fogem"},
	{"id": "patas_corrida_2", "branch": 2, "col": 0, "row": 2, "costs": [70], "unlock": 6, "requires": ["patas_corrida_1"],
		"name": "Corrida nível 2",
		"desc": "Dá para lamber enquanto corre e menos insetos fogem"},
	{"id": "patas_corrida_3", "branch": 2, "col": 0, "row": 3, "costs": [250], "unlock": AREA2, "requires": ["patas_corrida_2"],
		"name": "Corrida nível 3",
		"desc": "Os insetos não fogem mais"},
	# Faro: Farejar (as formigas do formigueiro mais perto) abre as linhas de
	# Rastro (achar câmaras e formigueiros) e de Família (ver as formigas dele).
	{"id": "faro_farejar", "branch": 3, "col": -1, "row": 0, "costs": [25], "unlock": 1, "requires": [],
		"name": "Farejar",
		"desc": "[{sniff}] Fareje alguns insetos da câmara mais próxima"},
	{"id": "faro_rastro_1", "branch": 3, "col": 0, "row": 1, "costs": [20], "unlock": 1, "requires": ["faro_farejar"],
		"name": "Rastro nível 1",
		"desc": "Fareje as câmaras do ninho mais próximo"},
	{"id": "faro_rastro_2", "branch": 3, "col": 0, "row": 2, "costs": [30, 40], "unlock": 6, "requires": ["faro_rastro_1"],
		"name": "Rastro nível 2",
		"desc": "Fareje todas as câmaras ao seu redor"},
	{"id": "faro_familia_1", "branch": 3, "col": 1, "row": 1, "costs": [30], "unlock": 3, "requires": ["faro_farejar"],
		"name": "Família nível 1",
		"desc": "Fareje a localização aproximada dos insetos próximos"},
	{"id": "faro_familia_2", "branch": 3, "col": 1, "row": 2, "costs": [35, 45], "unlock": 6, "requires": ["faro_familia_1"],
		"name": "Família nível 2",
		"desc": "Aumenta o alcance e a duração do farejar"},
	{"id": "faro_familia_3", "branch": 3, "col": 1, "row": 3, "costs": [100], "unlock": 7, "requires": ["faro_familia_2"],
		"name": "Família nível 3",
		"desc": "Todos os insetos do ninho são realçados, independente da distância"},
	# Escalada + Cauda (ainda não feita: aparece com cadeado)
	{"id": "escalada_1", "branch": 4, "col": 0, "row": 0, "costs": [300], "requires": [],
		"name": "Escalada",
		"desc": "Permite subir em árvores para alcançar novos ninhos"},
]

## Regiões que o jogador já alcançou (o Cerrado é o começo).
var regions_reached: Array[String] = ["Cerrado"]

var ants_eaten: int = 0
var points_spent: int = 0
## id -> habilidade (a tabela não muda): get_upgrade é chamada milhares de vezes
## por mordida.
var _upgrade_by_id: Dictionary = _index_upgrades()
## Pontos ganhos sem comer (NEST_BONUS por ninho limpo).
var bonus_points: int = 0
## Habilidades compradas: id -> quantos cliques (1 até max_rank).
var purchased: Dictionary = {}
## Marcos já alcançados neste jogo (1 a 8) e as habilidades ganhas de
## presente neles.
var marcos: Array[int] = []
## Objetivo guiado atual (índice em objectives.gd, STEPS).
var objective := 0
var gifted: Array[String] = []
## Os presentes que o último marco deu de verdade (o HUD só avisa desses).
var last_gifts: Array[String] = []
## O jogo salvo aberto era de antes dos nós com cliques: os pontos voltaram
## (o HUD avisa uma vez e desliga).
var skills_refunded := false
var elapsed: float = 0.0
var playing: bool = false
var completed: bool = false
var combo: int = 0
var best_combo: int = 0
var combo_timer: float = 0.0
var frenzy_time: float = 0.0
## Duração cheia do Frenesi atual (para a barra do card), com os acréscimos.
var frenzy_full: float = FRENZY_TIME
var best_time: float = 0.0
var tanajuras_eaten: int = 0
## O jogo salvo em uso (1 a SLOTS).
var slot: int = 1
## Marcador que o jogador pôs no mapa (mundo, plano xz); INF = nenhum.
var marker := Vector2.INF
var queens_eaten: int = 0
## Modo deste jogo e o do próximo jogo novo (escolhido ao começar).
var mode := MODE_NORMAL
## Tempos parciais deste jogo e os do recorde contra o relógio.
var splits: Array = []
var best_splits: Array = []
var best_time_clock: float = 0.0
## Números deste jogo para a tela de estatísticas (distância, lambidas...).
var stats: Dictionary = {}
## Número aleatório desta partida (vai junto com as estatísticas da versão de teste).
var run_id: String = ""
## Somas de todos os jogos e conquistas destravadas (ficam em save.cfg).
var lifetime: Dictionary = {}
var achievements: Dictionary = {}
## Formigas colecionáveis achadas neste jogo (id -> quando): vão no jogo salvo.
var collection: Dictionary = {}
## As que já foram achadas alguma vez, em qualquer jogo (save.cfg): é o que
## conta para as conquistas.
var collection_ever: Dictionary = {}
var _facts_dirty := false
var _facts_timer := 0.0
## Habilidades que já cabiam nos pontos (para avisar só das novas).
var _affordable: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_load_record()
	_migrate_old_save()


func reset_run() -> void:
	ants_eaten = 0
	points_spent = 0
	bonus_points = 0
	purchased.clear()
	marcos.clear()
	gifted.clear()
	objective = 0
	elapsed = 0.0
	completed = false
	combo = 0
	best_combo = 0
	combo_timer = 0.0
	frenzy_time = 0.0
	tanajuras_eaten = 0
	queens_eaten = 0
	marker = Vector2.INF
	splits.clear()
	stats.clear()
	collection.clear()
	run_id = "%06x" % (randi() & 0xFFFFFF)
	_affordable.clear()
	run_reset.emit()
	ants_eaten_changed.emit(0, 0)


func _process(delta: float) -> void:
	if not playing or completed:
		return
	elapsed += delta
	lifetime["playtime"] = float(lifetime.get("playtime", 0.0)) + delta
	_facts_timer -= delta
	if _facts_dirty and _facts_timer <= 0.0:
		_facts_dirty = false
		_facts_timer = 0.5
		_check_achievements()
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
	if frenzy_time > 0.0:
		frenzy_time -= delta
		if frenzy_time <= 0.0:
			frenzy_time = 0.0
			frenzy_changed.emit(false)


## Liga o Frenesi (tanajura ou cogumelo). Se já está ligado, cada um que
## você come soma 3 s ao que falta; comendo vários de uma vez para ligar, o
## primeiro liga e os outros somam.
func start_frenzy(n: int = 1) -> void:
	if n <= 0:
		return
	var was_active := frenzy_time > 0.0
	if was_active:
		frenzy_time += FRENZY_EXTRA * n
	else:
		frenzy_time = FRENZY_TIME + FRENZY_EXTRA * (n - 1)
	frenzy_full = maxf(frenzy_time, FRENZY_TIME)
	if not was_active:
		frenzy_changed.emit(true)


## Comeu um grupinho de cogumelos: Frenesi, como a tanajura.
func eat_mushroom() -> void:
	if completed:
		return
	count("mushrooms")
	start_frenzy()


## Soma formigas comidas. `count` já vem com o valor da rainha (200) incluído.
func add_eaten(count: int, tanajuras: int = 0, queens: int = 0) -> void:
	if count <= 0 or completed:
		return
	count = mini(count, goal - ants_eaten)
	var before := ants_eaten
	ants_eaten += count
	lifetime["eaten"] = int(lifetime.get("eaten", 0)) + count
	_check_splits(before)
	for m in MARCOS:
		if (m.has("share") or m.has("insects")) and ants_eaten >= marco_insects(m.index):
			reach_marco(m.index)
	_facts_dirty = true
	combo += count
	combo_timer = 2.5
	best_combo = maxi(best_combo, combo)
	queens_eaten += queens
	if tanajuras > 0:
		tanajuras_eaten += tanajuras
		start_frenzy(tanajuras)
	ants_eaten_changed.emit(ants_eaten, count)
	_check_affordable(true)
	if ants_eaten >= goal:
		completed = true
		lifetime["cleared"] = int(lifetime.get("cleared", 0)) + 1
		if not DevTools.autoplay:
			if mode == MODE_CLOCK:
				if best_time_clock <= 0.0 or elapsed < best_time_clock:
					best_time_clock = elapsed
					best_splits = splits.duplicate()
			elif best_time <= 0.0 or elapsed < best_time:
				best_time = elapsed
		_check_achievements()
		_save_record()
		level_completed.emit(elapsed)


## Já achou essa formiga colecionável neste jogo.
func has_collectible(id: String) -> bool:
	return collection.has(id)


## Achou uma formiga colecionável: entra na coleção deste jogo. A primeira vez
## que ela é achada, em qualquer jogo, fica também em save.cfg e conta para as
## conquistas. Devolve false se ela já estava na coleção deste jogo.
func collect(id: String) -> bool:
	if collection.has(id):
		return false
	var now := Time.get_unix_time_from_system()
	collection[id] = now
	if not collection_ever.has(id) and not DevTools.autoplay:
		collection_ever[id] = now
		_save_record()
		_check_achievements()
	collectible_found.emit(id)
	return true


## Quantas colecionáveis da área já foram achadas alguma vez (em qualquer jogo).
func collected_ever_in(area: int) -> int:
	var n := 0
	for c in Collectibles.of_area(area):
		if collection_ever.has(String(c.id)):
			n += 1
	return n


## O recorde do modo deste jogo.
func mode_best_time() -> float:
	return best_time_clock if mode == MODE_CLOCK else best_time


## Marca as parciais que esse tanto de insetos passou.
func _check_splits(before: int) -> void:
	for i in SPLITS.size():
		var at := int(round(goal * SPLITS[i]))
		if before < at and ants_eaten >= at and splits.size() == i:
			splits.append(elapsed)
			var diff := INF
			if i < best_splits.size():
				diff = elapsed - float(best_splits[i])
			split_reached.emit(i, elapsed, diff)


## Soma um número do jogo (lambidas, distância, câmaras abertas...).
func count(id: String, amount: float = 1.0) -> void:
	if not playing:
		return
	stats[id] = float(stats.get(id, 0.0)) + amount
	_facts_dirty = true
	if completed and id != "distance" and id != "run_time":
		# Com a clareira limpa o relógio parou: confere na hora.
		_check_achievements()


func stat(id: String) -> float:
	return float(stats.get(id, 0.0))


## Os números que as conquistas olham (achievements.gd).
func achievement_facts() -> Dictionary:
	var all_skills := true
	for u in UPGRADES:
		if region_required(u.id).is_empty() and not complete(u.id):
			all_skills = false
	return {
		"eaten": ants_eaten, "eaten_total": int(lifetime.get("eaten", 0)),
		"nests_cleaned": stat("nests_cleaned"), "chambers_opened": stat("chambers_opened"),
		"queens": queens_eaten, "tanajuras": tanajuras_eaten, "best_combo": best_combo,
		"skills": purchased.size(), "skills_all": 1 if all_skills else 0,
		"sniffs": stat("sniffs"), "distance": stat("distance"), "exit_broken": stat("exit_broken"),
		"clock_done": 1 if completed and mode == MODE_CLOCK else 0,
		"clock_fast": 1 if completed and elapsed < Achievements.FAST_TIME else 0,
		"costumes": collection_ever.size(), "costumes_area1": collected_ever_in(1),
	}


func _check_achievements() -> void:
	if DevTools.autoplay:
		return
	var new := Achievements.newly_unlocked(achievement_facts(), achievements)
	if new.is_empty():
		return
	for id in new:
		achievements[id] = Time.get_unix_time_from_system()
		print("[conquista] %s" % Achievements.get_def(id).name)
		achievement_unlocked.emit(id)
	_save_record()


## Pontos para gastar: 1 a cada 10 formigas comidas, mais os bônus, menos o
## que já foi gasto.
func points_available() -> int:
	return points_earned() - points_spent


## Todos os pontos ganhos neste jogo (insetos e bônus).
func points_earned() -> int:
	return ants_eaten / ANTS_PER_POINT + bonus_points


## Ninho limpo: NEST_BONUS pontos na hora (o HUD mostra um "+20" ao lado dos
## pontos).
func add_bonus(points: int) -> void:
	if points <= 0:
		return
	bonus_points += points
	_check_affordable(true)
	bonus_earned.emit(points)


## Quantas formigas ainda faltam comer para ter `points` pontos para gastar.
func ants_needed(points: int) -> int:
	var missing := points - points_available()
	if missing <= 0:
		return 0
	return (ants_eaten / ANTS_PER_POINT + missing) * ANTS_PER_POINT - ants_eaten


## Tem pelo menos um clique nesta habilidade.
func has(id: String) -> bool:
	return rank(id) > 0


## Quantos cliques já foram comprados nesta habilidade.
func rank(id: String) -> int:
	return int(purchased.get(id, 0))


## Quantos cliques a habilidade tem (1 a 3).
func max_rank(id: String) -> int:
	return (get_upgrade(id).get("costs", []) as Array).size()


## Todos os cliques comprados.
func complete(id: String) -> bool:
	var m := max_rank(id)
	return m > 0 and rank(id) >= m


## Soma dos cliques comprados em várias habilidades (uma linha da árvore).
func clicks(ids: Array) -> int:
	var n := 0
	for id in ids:
		n += rank(String(id))
	return n


## Cliques comprados na árvore toda.
func clicks_total() -> int:
	var n := 0
	for id in purchased:
		n += int(purchased[id])
	return n


func get_upgrade(id: String) -> Dictionary:
	return _upgrade_by_id.get(id, {})


func _index_upgrades() -> Dictionary:
	var by_id := {}
	for u in UPGRADES:
		by_id[u.id] = u
	return by_id


## Preço do próximo clique (o do último, se a habilidade estiver completa).
func cost_of(id: String) -> int:
	var costs: Array = get_upgrade(id).get("costs", [])
	if costs.is_empty():
		return 0
	return int(costs[mini(rank(id), costs.size() - 1)])


## Preço de todos os cliques da habilidade.
func total_cost(id: String) -> int:
	var t := 0
	for c in get_upgrade(id).get("costs", []):
		t += int(c)
	return t


## Pontos gastos nos cliques comprados (cada clique tem o seu preço).
func _spent_on(ranks: Dictionary) -> int:
	var t := 0
	for id in ranks:
		if gifted.has(String(id)):
			continue
		var costs: Array = get_upgrade(String(id)).get("costs", [])
		for k in mini(int(ranks[id]), costs.size()):
			t += int(costs[k])
	return t


## Quantos insetos comidos o marco pede (0 para os de façanha).
func marco_insects(index: int) -> int:
	for m in MARCOS:
		if m.index == index and m.has("insects"):
			return int(m.insects)
		if m.index == index and m.has("share"):
			return int(round(goal * float(m.share)))
	return 0


func get_marco(index: int) -> Dictionary:
	for m in MARCOS:
		if m.index == index:
			return m
	return {}


## Chegou no marco: guarda, dá os presentes e avisa (uma vez só). Sem
## `announce`, só guarda e dá os presentes (ao abrir um jogo salvo).
func reach_marco(index: int, announce: bool = true) -> void:
	if marcos.has(index) or get_marco(index).is_empty():
		return
	marcos.append(index)
	last_gifts.clear()
	for id in MARCO_GIFTS.get(index, []):
		if gifted.has(id):
			# Já veio noutro marco (Cavar fundo nível 1: ninho ou 3 500).
			purchased[id] = max_rank(id)
			continue
		var had := complete(id)
		# Comprada antes de virar presente (jogo salvo antigo): os pontos voltam.
		points_spent = maxi(points_spent - _spent_on({id: rank(id)}), 0)
		gifted.append(id)
		purchased[id] = max_rank(id)
		if not had:
			last_gifts.append(id)
	_check_affordable(false)
	if not announce:
		return
	marco_reached.emit(index)
	for id in last_gifts:
		upgrade_purchased.emit(id)


## Marcos de quantidade que esse tanto de insetos já alcançou (jogo salvo).
func _sync_insect_marcos() -> void:
	for m in MARCOS:
		if m.has("insects") and ants_eaten >= int(m.insects):
			reach_marco(m.index, false)


## O próximo marco de quantidade que falta ({} se todos chegaram).
func next_insect_marco() -> Dictionary:
	for m in MARCOS:
		if m.has("insects") and not marcos.has(m.index):
			return m
	return {}


## Insetos do marco de quantidade anterior a `index` (0 se é o primeiro).
func prev_insect_marco(index: int) -> int:
	var at := 0
	for m in MARCOS:
		if m.has("insects") and m.index < index:
			at = maxi(at, int(m.insects))
	return at


## Habilidades que o marco `index` abre na árvore.
func marco_unlocks(index: int) -> Array[String]:
	var ids: Array[String] = []
	for u in UPGRADES:
		if unlock_of(u.id) == index:
			ids.append(u.id)
	return ids


## Quando a habilidade abre: 0 = desde o começo, 1..8 = marco, AREA2.
func unlock_of(id: String) -> int:
	return int(get_upgrade(id).get("unlock", 0))


## Ganha de presente num marco (não custa pontos).
func is_gift(id: String) -> bool:
	for k in MARCO_GIFTS:
		if (MARCO_GIFTS[k] as Array).has(id):
			return true
	return false


## Região necessária para comprar (vazio = disponível em qualquer lugar).
func region_required(id: String) -> String:
	var u := get_upgrade(id)
	if u.is_empty():
		return ""
	if int(u.get("unlock", 0)) == AREA2 and not regions_reached.has("Área 2"):
		return "Área 2"
	var region: String = BRANCHES[u.branch].get("region", "")
	if region.is_empty() or regions_reached.has(region):
		return ""
	return region


## Habilidades que faltam aprender antes desta.
func missing_requirements(id: String) -> Array[String]:
	var missing: Array[String] = []
	for r in get_upgrade(id).get("requires", []):
		if not complete(String(r)):
			missing.append(String(r))
	return missing


## 0 = falta completar outra antes, 1 = disponível (dá para dar mais um clique),
## 2 = completa, 3 = de outra área (Área 2), 4 = espera um marco desta área
func upgrade_state(id: String) -> int:
	if complete(id):
		return 2
	var u := get_upgrade(id)
	if u.is_empty():
		return 0
	if not region_required(id).is_empty():
		return 3
	var m := unlock_of(id)
	if m > 0 and not marcos.has(m):
		return 4
	if not missing_requirements(id).is_empty():
		return 0
	return 1


func can_buy(id: String) -> bool:
	return upgrade_state(id) == 1 and points_available() >= cost_of(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	points_spent += cost_of(id)
	purchased[id] = rank(id) + 1
	_check_affordable(false)
	upgrade_purchased.emit(id)
	return true


## Testes (--buy): aprende sem gastar pontos (todos os cliques, ou `ranks`).
func grant(id: String, ranks: int = 0) -> void:
	if get_upgrade(id).is_empty() or complete(id):
		return
	purchased[id] = clampi(ranks, 1, max_rank(id)) if ranks > 0 else max_rank(id)
	_check_affordable(false)
	upgrade_purchased.emit(id)


## Devolve todos os pontos para distribuir de novo (de graça).
func respec() -> void:
	purchased.clear()
	for id in gifted:
		purchased[id] = max_rank(id)
	points_spent = 0
	_check_affordable(false)
	skills_reset.emit()


## Quantas habilidades dá para comprar agora.
func affordable_count() -> int:
	var n := 0
	for u in UPGRADES:
		if can_buy(u.id):
			n += 1
	return n


## A habilidade disponível mais barata que ainda não cabe nos pontos (ou {}).
func next_goal() -> Dictionary:
	var best := {}
	for u in UPGRADES:
		if upgrade_state(u.id) != 1 or can_buy(u.id):
			continue
		if best.is_empty() or cost_of(u.id) < cost_of(best.id):
			best = u
	return best


## Avisa (sinal) quando uma habilidade nova passa a caber nos pontos.
func _check_affordable(notify: bool) -> void:
	var now := {}
	for u in UPGRADES:
		if can_buy(u.id):
			now[u.id] = true
			if notify and not _affordable.has(u.id):
				upgrade_affordable.emit(u.id)
	_affordable = now


func frenzy_active() -> bool:
	return frenzy_time > 0.0


# ---------------------------------------------------------------- Atributos

## Sem a Lambida Contínua, cada clique é uma lambida.
func lick_hold() -> bool:
	return has("lingua_segurar")


const BOCADO := ["lingua_bocado_1", "lingua_bocado_2", "lingua_bocado_3", "lingua_bocado_4"]
const DESTREZA := ["lingua_destreza_1", "lingua_destreza_2", "lingua_destreza_3"]
const COMPRIMENTO := ["lingua_comprimento_1", "lingua_comprimento_2"]
## Os cliques que abrem a área da mira (Mira 3 aumenta a ponta, não a área).
const MIRA_AREA := ["lingua_mira_1", "lingua_mira_2"]
const OLHEIRO := ["lingua_olheiro_1", "lingua_olheiro_2", "lingua_olheiro_3"]
const RAPIDEZ := ["garras_rapidez_1", "garras_rapidez_2"]
const FORCA := ["garras_forca_1", "garras_forca_2"]
const FOLEGO := ["patas_folego", "patas_folego_1", "patas_folego_2"]
const RESPIRO := ["patas_respiro_1", "patas_respiro_2"]
const PASSADA := ["patas_passada_1", "patas_passada_2"]
const RASTRO := ["faro_rastro_1", "faro_rastro_2"]
const FAMILIA := ["faro_familia_1", "faro_familia_2"]
const CORRIDA := ["patas_corrida_1", "patas_corrida_2", "patas_corrida_3"]


## Valor da lista para a quantidade de cliques comprados numa linha.
func _by_clicks(values: Array, ids: Array) -> Variant:
	return values[mini(clicks(ids), values.size() - 1)]


## Quantos insetos uma lambida pega de uma vez (um valor por clique de Bocado).
func lick_capacity() -> int:
	return _by_clicks([1, 2, 3, 5, 8, 11, 15, 20, 25, 32, 40], BOCADO)


## Alcance da língua (linha de Comprimento).
func tongue_range() -> float:
	var r: float = _by_clicks([1.0, 1.5, 2.0, 2.5, 3.0, 3.5], COMPRIMENTO)
	if frenzy_active():
		r *= 1.25
	return r


## Mira nível 1: a língua vai atrás do inseto mais perto da mira.
func tongue_tracking() -> bool:
	return has("lingua_mira_1")


## Abertura (graus, do centro até a borda) da área da mira em que a língua
## procura insetos (Mira nível 3 abre para 30°).
func aim_cone_deg() -> float:
	var deg: float = _by_clicks([0.0, 6.0, 11.0, 16.0, 22.0], MIRA_AREA)
	if has("lingua_mira_3"):
		deg = 30.0
	return deg


## Raio em que a ponta da língua gruda: cresce com os nós de Bocado completos
## completos.
func capture_radius() -> float:
	var full := 0
	for id in BOCADO:
		if complete(id):
			full += 1
	return 0.34 * [1.0, 1.0, 1.15, 1.3, 1.45][full]


## Lambidas por segundo: começa devagar e acelera com a linha de Destreza.
func lick_rate() -> float:
	var r: float = _by_clicks([1.4, 1.6, 1.8, 2.0, 2.4, 2.8, 3.2, 4.4], DESTREZA)
	if frenzy_active():
		r *= 1.8
	return r


## Olheiro: a língua entra num buraco e puxa formigas lá de dentro.
func can_olheiro() -> bool:
	return has("lingua_olheiro_1")


## Quantas formigas a língua puxa de um buraco.
func olheiro_ants() -> int:
	return _by_clicks([0, 5, 8, 11, 15, 20], OLHEIRO)


## Recarga do Olheiro.
func olheiro_cooldown() -> float:
	return _by_clicks([5.0, 5.0, 4.0, 3.5, 3.0, 2.0], OLHEIRO)


func can_dig() -> bool:
	return has("garras_cavar")


## Até que tamanho de buraco as garras abrem: 0 nenhum, 1 câmaras pequenas,
## 2 também as grandes (Fundura 1), 3 também o monte da rainha (Fundura 2).
func dig_level() -> int:
	if not has("garras_cavar"):
		return 0
	if has("garras_fundura_2"):
		return 3
	return 2 if has("garras_fundura_1") else 1


## A habilidade que abre buracos deste tamanho (1, 2 ou 3).
func dig_skill_for(size_class: int) -> String:
	return ["garras_cavar", "garras_cavar", "garras_fundura_1", "garras_fundura_2"][clampi(size_class, 0, 3)]


## Quanto tempo segurando [E] para abrir uma câmara (o último clique de
## Rapidez corta pela metade).
func dig_time() -> float:
	return 0.6 if complete("garras_rapidez_2") else 1.2


## Descanso das garras depois de abrir uma câmara.
func dig_cooldown() -> float:
	return _by_clicks([25.0, 20.0, 16.0, 12.0, 9.0, 7.0, 5.0], RAPIDEZ)


## Quanto tempo as moradoras ficam tontas quando a câmara é aberta (0 = nada).
func dig_stun_time() -> float:
	return _by_clicks([0.0, 1.5, 2.5, 3.2, 4.0], FORCA)


func can_tremor() -> bool:
	return has("garras_tremor_1")


func tremor_radius() -> float:
	return 11.0 if has("garras_tremor_3") else 6.0


func tremor_pulls() -> bool:
	return has("garras_tremor_3")


func tremor_cooldown() -> float:
	if has("garras_tremor_3"):
		return 7.0
	return [21.0, 18.0, 15.0, 12.0][rank("garras_tremor_2")]


## Força do pulo do Tremor (o Terremoto pula mais alto).
func tremor_jump_speed() -> float:
	return 7.4 if has("garras_tremor_3") else 6.0


## Correr existe desde o começo; o limite é a estamina.
func can_run() -> bool:
	return true


## Estamina: correr gasta, e ela só volta sem correr (STAMINA_DELAY segundos
## depois de parar). Gastar e recuperar são por segundo.
const STAMINA_DELAY := 1.0
## Zerou: só volta a correr quando a estamina encher esta fração.
const STAMINA_RESUME := 0.15


## 50, e +25 a cada clique de Fôlego (até 200).
func stamina_max() -> float:
	return 50.0 + 25.0 * clicks(FOLEGO)


## Gasto correndo: 10 por segundo, -1 a cada clique de Passada.
func stamina_drain() -> float:
	return 10.0 - clicks(PASSADA)


## Recuperação: 3 por segundo, +1 a cada clique de Respiro.
func stamina_regen() -> float:
	return 3.0 + clicks(RESPIRO)


## Andar: 2,8 m/s (era 3,3; ficou 15% mais lento a pedido dos testes).
func walk_speed() -> float:
	return 2.8


## Correr: +25% sobre andar desde o começo; cada clique de Corrida nível 1
## deixa 10% mais rápido.
func run_speed() -> float:
	return walk_speed() * [1.25, 1.375, 1.5][rank("patas_corrida_1")]


func can_lick_running() -> bool:
	return has("patas_corrida_2")


## Chance de um inseto fugir quando você chega perto, andando / correndo:
## 35/70%, e cada clique da Corrida baixa: 25/50, 20/40, 15/30 e, com
## Corrida nível 3, eles não fogem mais.
func insects_calm() -> bool:
	return has("patas_corrida_3")


func flee_chance(running: bool) -> float:
	var walk: float = _by_clicks([0.35, 0.25, 0.20, 0.15, 0.0], CORRIDA)
	return walk * 2.0 if running else walk


func can_sniff() -> bool:
	return has("faro_farejar")


## Sem Família, o Farejar pega só as moradoras da câmara aberta mais perto.
func sniff_chamber_only() -> bool:
	return not has("faro_familia_1")


func sniff_radius() -> float:
	return 16.0 if has("faro_familia_1") else 12.0


## Família nível 2: o faro pega a família inteira, em qualquer lugar.
func sniff_whole_family() -> bool:
	return has("faro_familia_2")


func sniff_duration() -> float:
	return _by_clicks([4.0, 4.0, 6.0, 8.0], FAMILIA)


func sniff_cooldown() -> float:
	return 10.0


## 0 = brilho (só onde dá para ver), 1 = brilho sem foco através do capim,
## 2 = marcadas nítidas através do capim.
func sniff_precision() -> int:
	if has("faro_familia_3"):
		return 2
	if has("faro_familia_1"):
		return 1
	return 0


## Rastro: colunas de cheiro nas câmaras fechadas do formigueiro farejado.
func sniff_family_chambers() -> bool:
	return has("faro_rastro_1")


## Rastro nível 2: câmaras fechadas de qualquer formigueiro até essa distância (0 = não).
func sniff_chamber_reach() -> float:
	return _by_clicks([0.0, 0.0, 25.0, 40.0], RASTRO)


func sniff_shows_chambers() -> bool:
	return sniff_family_chambers()


func sniff_nest_counts() -> bool:
	return complete("faro_rastro_2")


## O que o próximo clique de uma habilidade muda em números:
## [{"label", "before", "after"}], para a árvore mostrar "10 → 13". Com a
## habilidade completa, mostra o que ela toda deu. "—" quando a habilidade é
## que libera o gesto.
func stat_changes(id: String) -> Array:
	var m := max_rank(id)
	if m == 0:
		return []
	var r := rank(id)
	return stat_changes_between(id, 0 if r >= m else r, mini(r + 1, m) if r < m else m)


## O que muda de `from` cliques para `to` cliques nesta habilidade.
func stat_changes_between(id: String, from: int, to: int) -> Array:
	# Conta como se as habilidades anteriores da linha já estivessem completas.
	var saved := purchased.duplicate()
	var fz := frenzy_time
	frenzy_time = 0.0
	var todo: Array = (get_upgrade(id).get("requires", []) as Array).duplicate()
	while not todo.is_empty():
		var req: String = todo.pop_back()
		if not complete(req):
			purchased[req] = max_rank(req)
			todo.append_array(get_upgrade(req).get("requires", []))
	if from <= 0:
		purchased.erase(id)
	else:
		purchased[id] = from
	var before := _stat_snapshot()
	purchased[id] = to
	var after := _stat_snapshot()
	purchased = saved
	frenzy_time = fz
	var out := []
	for k in after.size():
		if before[k][1] != after[k][1]:
			out.append({"label": after[k][0], "before": before[k][1] if before[k][1] != "" else "—",
				"after": after[k][1] if after[k][1] != "" else "—"})
	return out


func _stat_snapshot() -> Array:
	var run := can_run()
	var snf := can_sniff()
	var dig := can_dig()
	var trem := can_tremor()
	return [
		["Insetos por lambida", str(lick_capacity())],
		["Lambidas por segundo", _num(lick_rate(), 2)],
		["Alcance da língua", _num(tongue_range(), 1) + " m"],
		["Formigas por buraco", str(olheiro_ants()) if can_olheiro() else ""],
		["Recarga do Olheiro", _num(olheiro_cooldown(), 1) + " s" if can_olheiro() else ""],
		["Velocidade máxima", _num(run_speed() if run else walk_speed(), 1) + " m/s"],
		["Estamina máxima", _num(stamina_max(), 0)],
		["Fuga andando", "%d%%" % roundi(flee_chance(false) * 100.0)],
		["Fuga correndo", "%d%%" % roundi(flee_chance(true) * 100.0)],
		["Gasto correndo", _num(stamina_drain(), 1) + " por segundo"],
		["Recuperação", _num(stamina_regen(), 1) + " por segundo"],
		["Tempo para cavar", _num(dig_time(), 1) + " s" if dig else ""],
		["Descanso das garras", _num(dig_cooldown(), 0) + " s" if dig else ""],
		["Insetos atordoados", _num(dig_stun_time(), 1) + " s" if dig and dig_stun_time() > 0.0 else ""],
		["Raio do Tremor", _num(tremor_radius(), 0) + " m" if trem else ""],
		["Recarga do Tremor", _num(tremor_cooldown(), 0) + " s" if trem else ""],
		["Alcance do faro", ("família inteira" if sniff_whole_family() else _num(sniff_radius(), 0) + " m") if snf else ""],
		["Duração do faro", _num(sniff_duration(), 1) + " s" if snf else ""],
		["Recarga do faro", _num(sniff_cooldown(), 0) + " s" if snf else ""],
		["Câmaras farejadas", (("do ninho" if sniff_chamber_reach() <= 0.0 else "a até %d m" % int(sniff_chamber_reach())) if sniff_family_chambers() else "") if snf else ""],
	]


## Número com vírgula e sem zeros sobrando ("1,75", "3", "4,1").
static func _num(v: float, decimals: int) -> String:
	var t := String.num(v, decimals)
	if t.contains("."):
		t = t.rstrip("0").rstrip(".")
	return t.replace(".", ",")


# ---------------------------------------------------------------- Recorde e jogo salvo

func _load_record() -> void:
	var cfg := ConfigFile.new()
	if cfg.parse(SafeFile.read(RECORD_PATH, _record_ok)) == OK:
		# O recorde é por versão do mapa: tempos de 1000 formigas não contam.
		best_time = float(cfg.get_value("records", "best_time_%d" % goal, 0.0))
		best_time_clock = float(cfg.get_value("records", "best_clock_%d" % goal, 0.0))
		best_splits = cfg.get_value("records", "best_splits_%d" % goal, [])
		lifetime = cfg.get_value("lifetime", "totals", {})
		achievements = cfg.get_value("achievements", "unlocked", {})
		collection_ever = cfg.get_value("collection", "found", {})


func _save_record() -> void:
	# A área do teste de peso não mexe nos recordes nem nas conquistas.
	if DevTools.peso > 0:
		return
	var cfg := ConfigFile.new()
	cfg.parse(SafeFile.read(RECORD_PATH, _record_ok))
	cfg.set_value("records", "best_time_%d" % goal, best_time)
	cfg.set_value("records", "best_clock_%d" % goal, best_time_clock)
	cfg.set_value("records", "best_splits_%d" % goal, best_splits)
	cfg.set_value("lifetime", "totals", lifetime)
	cfg.set_value("achievements", "unlocked", achievements)
	cfg.set_value("collection", "found", collection_ever)
	SafeFile.write(RECORD_PATH, cfg.encode_to_text(), _record_ok)


static func _record_ok(text: String) -> bool:
	return ConfigFile.new().parse(text) == OK and text.strip_edges() != ""


func to_save() -> Dictionary:
	return {
		"ants_eaten": ants_eaten, "points_spent": points_spent, "bonus_points": bonus_points,
		"purchased": purchased.duplicate(), "elapsed": elapsed, "best_combo": best_combo,
		"tanajuras_eaten": tanajuras_eaten, "queens_eaten": queens_eaten,
		"regions_reached": regions_reached, "completed": completed,
		"marcos": marcos.duplicate(), "gifted": gifted.duplicate(), "objective": objective,
		"marker": [marker.x, marker.y] if marker != Vector2.INF else [],
		"mode": mode, "splits": splits.duplicate(), "stats": stats.duplicate(), "run_id": run_id,
		"collection": collection.duplicate(),
	}


## `version` é a do jogo salvo: a 8 tinha 4 marcos, com outros números, e
## não tinha o bônus de ninho limpo.
func from_save(d: Dictionary, version: int = SAVE_VERSION) -> void:
	ants_eaten = int(d.get("ants_eaten", 0))
	stats = Dictionary(d.get("stats", {}))
	# Jogos salvos de antes da coleção por jogo começam com ela vazia.
	collection = Dictionary(d.get("collection", {}))
	bonus_points = int(d.get("bonus_points", 0))
	purchased.clear()
	points_spent = 0
	skills_refunded = false
	gifted.clear()
	for g in d.get("gifted", []):
		gifted.append(String(g))
	objective = int(d.get("objective", 0))
	marcos.clear()
	if version >= 9:
		for m in d.get("marcos", []):
			marcos.append(int(m))
	else:
		# Versão 8: o marco 3 (200 insetos) virou o 1 e o 4 (só falta a
		# rainha) virou o 8, com os mesmos presentes; o 2 (metade) saiu. O 1
		# (ninho limpo) volta em main.gd, pela colônia, com o presente novo
		# (Cavar fundo nível 1). Os objetivos mudaram: o cartão recomeça e
		# pula o que já está feito. Os ninhos já limpos valem o bônus.
		for m in d.get("marcos", []):
			match int(m):
				3: marcos.append(1)
				4: marcos.append(MARCO_RAINHA)
		objective = 0
		bonus_points = NEST_BONUS * int(stat("nests_cleaned"))
	var saved = d.get("purchased", {})
	if saved is Dictionary:
		for id in saved:
			var key := String(id)
			if not get_upgrade(key).is_empty():
				purchased[key] = clampi(int(saved[id]), 0, max_rank(key))
				if purchased[key] == 0:
					purchased.erase(key)
		points_spent = _spent_on(purchased)
	elif not (saved as Array).is_empty():
		# Jogo salvo de antes dos nós com cliques: as habilidades eram outras.
		skills_refunded = true
	# Preços mudaram desde que o jogo foi salvo e não cabem mais: devolve os pontos.
	if points_spent > points_earned():
		purchased.clear()
		for id in gifted:
			purchased[id] = max_rank(id)
		points_spent = 0
		skills_refunded = true
	# Marcos que já dá para saber pelo que foi feito (sem avisar de novo).
	_sync_insect_marcos()
	if stat("chambers_opened") >= 1.0:
		reach_marco(MARCO_CAMARA, false)
	elapsed = float(d.get("elapsed", 0.0))
	best_combo = int(d.get("best_combo", 0))
	tanajuras_eaten = int(d.get("tanajuras_eaten", 0))
	queens_eaten = int(d.get("queens_eaten", 0))
	regions_reached.clear()
	for r in d.get("regions_reached", ["Cerrado"]):
		regions_reached.append(String(r))
	completed = bool(d.get("completed", false)) and ants_eaten >= goal
	var m: Array = d.get("marker", [])
	marker = Vector2(float(m[0]), float(m[1])) if m.size() == 2 else Vector2.INF
	# O modo contra o relógio saiu do jogo: jogos salvos nele seguem no normal.
	mode = MODE_NORMAL
	splits = Array(d.get("splits", []))
	run_id = String(d.get("run_id", run_id))
	combo = 0
	frenzy_time = 0.0
	_check_affordable(false)
	ants_eaten_changed.emit(ants_eaten, 0)


func save_path(s: int = -1) -> String:
	return "user://jogo_salvo_%d.json" % (slot if s < 0 else s)


func _migrate_old_save() -> void:
	if FileAccess.file_exists(OLD_SAVE_PATH) and not FileAccess.file_exists(save_path(1)):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(OLD_SAVE_PATH),
			ProjectSettings.globalize_path(save_path(1)))


## Só conta como jogo salvo se for da versão atual do mapa.
func has_saved_game(s: int = -1) -> bool:
	return not read_saved_game(s).is_empty()


func any_saved_game() -> bool:
	return latest_slot() > 0


## O jogo salvo mais recente (0 se não houver nenhum).
func latest_slot() -> int:
	var best := 0
	var best_at := -1.0
	for s in range(1, SLOTS + 1):
		var d := read_saved_game(s)
		if not d.is_empty() and float(d.get("saved_at", 0.0)) > best_at:
			best_at = float(d.get("saved_at", 0.0))
			best = s
	return best


## Resumo de um jogo salvo para a tela de escolha ({} se estiver vazio).
func slot_summary(s: int) -> Dictionary:
	var d := read_saved_game(s)
	if d.is_empty():
		return {}
	var st: Dictionary = d.get("state", {})
	return {"eaten": int(st.get("ants_eaten", 0)), "elapsed": float(st.get("elapsed", 0.0)),
		"saved_at": float(d.get("saved_at", 0.0)), "completed": bool(st.get("completed", false)),
		"mode": String(st.get("mode", MODE_NORMAL))}


## O arquivo existe, mas nem ele nem a cópia abrem. (Os de um mapa antigo não
## contam: esses são como um espaço vazio.)
func slot_broken(s: int) -> bool:
	if not SafeFile.exists(save_path(s)) or has_saved_game(s):
		return false
	var d := _parse_save(FileAccess.get_file_as_string(save_path(s)))
	return d.is_empty() or int(d.get("version", 0)) > SAVE_VERSION


func any_slot_used() -> bool:
	for s in range(1, SLOTS + 1):
		if has_saved_game(s) or slot_broken(s):
			return true
	return false


## Devolve false se não deu para salvar (disco cheio, pasta sem permissão).
func write_saved_game(data: Dictionary) -> bool:
	if (DevTools.autoplay and not DevTools.args.has("allow-save")) or DevTools.peso > 0:
		return true
	data["saved_at"] = Time.get_unix_time_from_system()
	_save_record()
	return SafeFile.write(save_path(), JSON.stringify(data, "\t"), _save_ok)


func read_saved_game(s: int = -1) -> Dictionary:
	return _parse_save(SafeFile.read(save_path(s), _save_ok))


static func _save_ok(text: String) -> bool:
	return SAVE_VERSIONS_OK.has(int(_parse_save(text).get("version", 0)))


## O jogo salvo do texto, ou {} se ele está cortado ou estragado.
static func _parse_save(text: String) -> Dictionary:
	var json := JSON.new()
	if text == "" or json.parse(text) != OK or not json.data is Dictionary:
		return {}
	return json.data


func delete_saved_game(s: int = -1) -> void:
	SafeFile.remove(save_path(s))


static func format_time(t: float) -> String:
	var total := int(t)
	if total >= 3600:
		return "%d:%02d:%02d" % [total / 3600, (total / 60) % 60, total % 60]
	return "%d:%02d" % [total / 60, total % 60]


## Cronômetro com décimos (modo contra o relógio): 12:34.5
static func format_clock(t: float) -> String:
	var tenths := int(floor(t * 10.0))
	var total := tenths / 10
	var head := "%d:%02d:%02d" % [total / 3600, (total / 60) % 60, total % 60] if total >= 3600 \
		else "%d:%02d" % [total / 60, total % 60]
	return "%s.%d" % [head, tenths % 10]


## Diferença para o recorde: −0:05.2 (mais rápido) ou +0:12.0.
static func format_diff(d: float) -> String:
	var sign := "−" if d < 0.0 else "+"
	return sign + format_clock(absf(d))
