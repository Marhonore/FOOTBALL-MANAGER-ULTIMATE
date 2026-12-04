class_name Attributes
extends RefCounted

## Définition centralisée des attributs (échelle 1-100) et des postes.
## Source de vérité unique utilisée par la génération, le calcul de note
## générale, le moteur de match et l'interface.

const ATTRIBUTE_GROUPS := {
	"physique": [
		"vitesse", "acceleration", "endurance", "force", "detente", "agilite",
	],
	"technique": [
		"controle", "dribble", "passe_courte", "passe_longue", "centres",
		"finition", "puissance_tir", "technique", "tacles", "marquage", "jeu_aerien",
	],
	"mental": [
		"vision", "placement", "decisions", "concentration", "anticipation",
		"leadership", "sang_froid", "collectif", "activite",
	],
	"gardien": [
		"reflexes", "plongeon", "prise_balle", "placement_gk", "jeu_pied", "sorties",
	],
}

const ALL_ATTRIBUTES := [
	"vitesse", "acceleration", "endurance", "force", "detente", "agilite",
	"controle", "dribble", "passe_courte", "passe_longue", "centres",
	"finition", "puissance_tir", "technique", "tacles", "marquage", "jeu_aerien",
	"vision", "placement", "decisions", "concentration", "anticipation",
	"leadership", "sang_froid", "collectif", "activite",
	"reflexes", "plongeon", "prise_balle", "placement_gk", "jeu_pied", "sorties",
]

const POSITIONS := ["G", "DC", "DG", "DR", "MDC", "MC", "MOC", "AG", "AD", "BU"]

const POSITION_LABELS := {
	"G": "Gardien", "DC": "Défenseur central", "DG": "Latéral gauche",
	"DR": "Latéral droit", "MDC": "Milieu défensif", "MC": "Milieu central",
	"MOC": "Milieu offensif", "AG": "Ailier gauche", "AD": "Ailier droit",
	"BU": "Buteur",
}

## Postes naturels de reconversion (familiarité 0.85).
const POSITION_AFFINITY := {
	"G": [],
	"DC": ["DG", "DR", "MDC"],
	"DG": ["DC", "AG", "MC"],
	"DR": ["DC", "AD", "MC"],
	"MDC": ["DC", "MC"],
	"MC": ["MDC", "MOC", "DG", "DR"],
	"MOC": ["MC", "AG", "AD", "BU"],
	"AG": ["AD", "BU", "MOC", "DG"],
	"AD": ["AG", "BU", "MOC", "DR"],
	"BU": ["AG", "AD", "MOC"],
}

## Pondérations par poste pour le calcul de la note générale.
## Les attributs absents d'un poste comptent pour 0.
const POSITION_WEIGHTS := {
	"G": {
		"reflexes": 5.0, "plongeon": 4.0, "prise_balle": 4.0, "placement_gk": 3.5,
		"sorties": 2.5, "jeu_pied": 2.0, "concentration": 1.5, "sang_froid": 1.0,
		"anticipation": 1.0, "decisions": 0.5,
	},
	"DC": {
		"marquage": 4.0, "tacles": 3.5, "placement": 3.5, "jeu_aerien": 2.5,
		"force": 2.0, "anticipation": 2.0, "concentration": 2.0, "agressivite_placeholder": 0.0,
		"passe_courte": 1.0, "vitesse": 1.5, "activite": 1.0, "decisions": 1.5,
		"leadership": 0.5, "sang_froid": 0.5, "endurance": 1.0, "detente": 1.5,
	},
	"DG": {
		"marquage": 3.0, "tacles": 2.5, "endurance": 3.0, "vitesse": 3.0,
		"acceleration": 2.5, "centres": 2.5, "passe_courte": 1.5, "placement": 2.0,
		"activite": 2.0, "dribble": 1.0, "decisions": 1.0, "controle": 1.0,
		"agilite": 1.0, "anticipation": 1.0,
	},
	"DR": {
		"marquage": 3.0, "tacles": 2.5, "endurance": 3.0, "vitesse": 3.0,
		"acceleration": 2.5, "centres": 2.5, "passe_courte": 1.5, "placement": 2.0,
		"activite": 2.0, "dribble": 1.0, "decisions": 1.0, "controle": 1.0,
		"agilite": 1.0, "anticipation": 1.0,
	},
	"MDC": {
		"passe_courte": 3.0, "tacles": 3.0, "placement": 3.0, "endurance": 2.5,
		"decisions": 2.5, "anticipation": 2.0, "marquage": 1.5, "force": 1.5,
		"vision": 1.5, "passe_longue": 1.0, "concentration": 1.5, "activite": 1.5,
		"collectif": 1.0, "technique": 1.0,
	},
	"MC": {
		"passe_courte": 3.5, "vision": 2.5, "endurance": 2.5, "technique": 2.0,
		"passe_longue": 2.0, "decisions": 2.0, "dribble": 1.5, "activite": 1.5,
		"tacles": 1.0, "collectif": 1.5, "concentration": 1.0, "placement": 1.0,
		"vitesse": 0.5, "finition": 0.5,
	},
	"MOC": {
		"vision": 3.5, "passe_courte": 3.0, "dribble": 2.5, "technique": 2.5,
		"decisions": 2.5, "finition": 2.0, "agilite": 1.5, "acceleration": 1.5,
		"sang_froid": 1.5, "controle": 2.0, "collectif": 1.0, "centres": 1.0,
		"puissance_tir": 1.0, "anticipation": 1.0,
	},
	"AG": {
		"vitesse": 3.5, "acceleration": 3.0, "dribble": 3.5, "finition": 2.5,
		"centres": 2.0, "agilite": 2.0, "controle": 2.0, "technique": 2.0,
		"passe_courte": 1.5, "sang_froid": 1.0, "decisions": 1.0, "puissance_tir": 1.0,
		"activite": 1.0, "anticipation": 1.0,
	},
	"AD": {
		"vitesse": 3.5, "acceleration": 3.0, "dribble": 3.5, "finition": 2.5,
		"centres": 2.0, "agilite": 2.0, "controle": 2.0, "technique": 2.0,
		"passe_courte": 1.5, "sang_froid": 1.0, "decisions": 1.0, "puissance_tir": 1.0,
		"activite": 1.0, "anticipation": 1.0,
	},
	"BU": {
		"finition": 4.5, "puissance_tir": 3.0, "jeu_aerien": 2.0, "vitesse": 2.0,
		"controle": 2.0, "sang_froid": 2.5, "acceleration": 2.0, "detente": 1.5,
		"dribble": 1.5, "decisions": 1.5, "force": 1.0, "anticipation": 1.5,
		"technique": 1.0, "activite": 0.5,
	},
}

const PERSONALITIES := [
	"Professionnel", "Déterminé", "Équilibré", "Ambitieux", "Loyal",
	"Tempérament chaud", "Nonchalant", "Meneur",
]


static func familiarity(main_position: String, played_position: String) -> float:
	if main_position == played_position:
		return 1.0
	if played_position in POSITION_AFFINITY.get(main_position, []):
		return 0.85
	return 0.65


static func overall_for(attributes: Dictionary, position: String) -> int:
	var weights: Dictionary = POSITION_WEIGHTS[position]
	var total := 0.0
	var weight_sum := 0.0
	for attr in weights:
		var w: float = weights[attr]
		weight_sum += w
		total += w * float(attributes.get(attr, 0))
	if weight_sum <= 0.0:
		return 0
	return int(round(total / weight_sum))


static func best_position(attributes: Dictionary) -> String:
	var best := "MC"
	var best_score := -1
	for pos in POSITIONS:
		var score := overall_for(attributes, pos)
		if score > best_score:
			best_score = score
			best = pos
	return best


static func secondary_positions(main_position: String) -> Array:
	return POSITION_AFFINITY.get(main_position, []).duplicate()


static func is_goalkeeper_position(position: String) -> bool:
	return position == "G"
