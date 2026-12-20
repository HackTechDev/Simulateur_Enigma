# Fiches d'information par sous-ensemble, résumées en français d'après l'article de
# wooddragon48 « Simplified Enigma Replica » (Hackaday.io, 7 mars 2022).
# Les images sont des rendus Blender du modèle CAO, une par vue de l'article :
# tools/build_renders.sh les produit dans res://info/images/ (non versionné, comme le modèle 3D).
class_name InfoSheets
extends RefCounted

const SOURCE := "Textes d'après « Simplified Enigma Replica » de wooddragon48 (Hackaday.io, 2022). Images : rendus Blender de son modèle CAO."
const IMAGE_DIR := "res://info/images/"

## Ordre d'affichage dans le sommaire.
const ORDER := ["rotors", "reflector", "frame", "keyboard", "switch-board", "rocker",
	"lamp-board", "patch-panel", "lid", "case", "power-switch", "battery-box", "box"]

const SHEETS := {
	"rotors": {
		"title": "Rotors",
		"text": "Les rotors imitent ceux de la fin de la guerre, proches des rotors retrouvés dans les Enigma navales à 4 rotors. Tous les rotors étant compatibles entre générations, ce choix garde l'allure d'origine avec beaucoup moins de pièces que les premiers modèles.\n\nChaque rotor contient deux circuits imprimés. Le circuit d'entrée porte des pointes de contact à ressort (« pogo pins ») de forte intensité, de la taille des contacts d'origine ; elles sont reliées par des fils individuels qui reproduisent le câblage historique de chaque rotor. De plus petites pointes relient ce circuit à celui de sortie, dont les contacts sont des entretoises en laiton de 2,5 mm, poncées au ras de la plaque.\n\nDans le simulateur : rotors I à V, bagues et positions dans les réglages (F1), molette sur un rotor pour le tourner.",
		"images": [
			["10-rotors-assembled.png", "Les trois rotors assemblés"],
			["11-rotors-letter-ring.png", "La bague des lettres"],
			["12-rotors-exploded.png", "Rotor en vue éclatée"],
			["13-rotors-input-pcb-pogo-pins.png", "Couronne à cliquet et circuit d'entrée"],
			["14-rotors-pcb-pair-contacts.png", "Les deux circuits et leurs contacts"],
		],
	},
	"reflector": {
		"title": "Réflecteur D (UKW-D)",
		"text": "Le réflecteur choisi est le modèle « D », programmable. Il pouvait remplacer, sur les Enigma navales à 4 rotors, le quatrième rotor et le réflecteur mince ; son boîtier porte d'ailleurs un D, visible dans la fenêtre du quatrième rotor. Monté sur une machine à 3 rotors, il la rend pratiquement équivalente à la version à 4 rotors.\n\nUn circuit imprimé relie les pointes à ressort aux douilles bananes de 3 mm, ce qui supprime de nombreuses pièces du modèle d'origine.\n\nDans le simulateur : réflecteur B, C ou D ; pour le D, 12 paires au choix, la paire J–Y étant fixe (F1).",
		"images": [
			["15-reflector-d-housing.png", "Le boîtier du réflecteur D"],
			["16-reflector-d-exploded.png", "Réflecteur D en vue éclatée"],
		],
	},
	"frame": {
		"title": "Châssis, supports des rotors et axes",
		"text": "La base, les supports des rotors et le mécanisme de crantage ont été redessinés pour être plus faciles à imprimer en 3D et plus solides, tout en gardant le fonctionnement et l'allure de l'original. La boîte d'entrée des rotors reprend le circuit de sortie et les contacts des rotors.\n\nL'arbre principal et les axes des rotors, de la boîte d'entrée et du réflecteur sont faits de tubes de laiton emboîtés, soudés ensemble à l'aide de gabarits imprimés : plus besoin de tourner le laiton, et il en faut beaucoup moins.",
		"images": [
			["17-frame-base-rotor-supports.png", "Base et supports des rotors"],
			["18-frame-axle-brass-tubes.png", "Axes en tubes de laiton emboîtés"],
			["19-frame-rotor-bearing-plate.png", "Flasque porte-rotors"],
		],
	},
	"keyboard": {
		"title": "Clavier",
		"text": "Sur les machines d'origine, les contacts étaient à lames, et chaque rangée de touches avait son propre agencement de ressorts.\n\nIci, les tiges des touches sont en profilé hexagonal : cela supprime beaucoup de pièces anti-rotation et facilite le perçage des trous transversaux pour les butées de course et les déclencheurs des ressorts et des contacts. Les trous hexagonaux de la plaque de butée et du capot sont simplement imprimés en 3D.\n\nLes dessus de touches sont imprimés en résine noire, les lettres creusées étant remplies de mastic époxy blanc, comme sur beaucoup d'Enigma navales.",
		"images": [
			["02-keyboard-hex-keys.png", "Touches à tige hexagonale"],
			["03-keyboard-hex-switch-lever-detail.png", "Détail du levier de contact"],
			["04-keyboard-hex-key-stop-guide-detail.png", "Plaque de butée et de guidage"],
		],
	},
	"switch-board": {
		"title": "Contacts du clavier",
		"text": "Les contacts sont des micro-interrupteurs bon marché munis de leviers sur mesure. Cette disposition permet d'utiliser des tiges de touches identiques pour les trois rangées.\n\nLes dessus de touches en résine noire à lettres blanches ressemblent à ceux des Enigma navales et sont bien plus simples à fabriquer que les touches en laiton avec lettres rapportées et lentilles de verre.",
		"images": [
			["01-switch-board-micro-switches.png", "Micro-interrupteurs et leurs leviers"],
		],
	},
	"rocker": {
		"title": "Basculeur et cliquets",
		"text": "Le basculeur et les cliquets qui font avancer les rotors ont été redessinés pour l'impression 3D : plus solides, ils acceptent des ressorts de torsion du commerce. La zone où appuie la touche a été modifiée pour que les trois rangées aient la même course.",
		"images": [
			["20-rocker.png", "Le basculeur"],
		],
	},
	"lamp-board": {
		"title": "Tableau des lampes",
		"text": "Un circuit imprimé porte des douilles E10 pour les ampoules et simplifie toutes les connexions communes.\n\nLes ampoules sont des LED au culot E10 : assez lumineuses, plus froides, plus durables, et assez courtes pour remplacer les ampoules d'origine à sommet aplati.\n\nDans le simulateur : la lampe de la lettre chiffrée reste allumée tant que la touche est enfoncée ; couvercle fermé (F5), elle s'allume derrière sa lettre.",
		"images": [
			["05-lamp-board-e10-sockets.png", "Circuit des lampes et douilles E10"],
		],
	},
	"patch-panel": {
		"title": "Tableau de connexions",
		"text": "Le tableau de connexions est une autre grande simplification : après de longues recherches, l'auteur a trouvé des douilles et des fiches bananes de 2 et 4 mm qui conviennent.\n\nLa barrette de court-circuit, qui relie chaque lettre à elle-même quand aucune fiche n'est branchée, est un circuit imprimé avec un bloc de guidage et des vis en nylon qui descendent dans le fût des douilles. Un tube de laiton taraudé sert de guide et d'écrou à la douille de 2 mm.\n\nDans le simulateur : cliquez sur deux douilles pour les relier par un câble, et sur une douille câblée pour retirer le câble.",
		"images": [
			["06-patch-panel.png", "Le tableau de connexions"],
			["07-patch-panel-plug-exploded.png", "Fiche en vue éclatée"],
			["08-patch-panel-plug.png", "La fiche double"],
			["09-patch-panel-jack-shorting-bar.png", "Douille et barrette de court-circuit"],
		],
	},
	"lid": {
		"title": "Couvercle intérieur",
		"text": "Le couvercle est en aluminium de 2 mm, formé sur une forme (« buck ») qui donne la bonne courbure ; les trous sont fraisés en commande numérique et les côtés soudés en s'aidant de la même forme.\n\nLe sélecteur d'alimentation est imprimé en 3D ; le crantage de ses positions est la seule pièce dont l'auteur n'est pas sûr. Les loquets de maintien, à ressort, se composent de deux pièces imprimées et de visserie standard, dont une vis à épaulement M2 garnie d'une tige de laiton. La plaque déflectrice des lampes est la pièce préférée de l'auteur.\n\nDans le simulateur : F5 ferme ou ouvre le couvercle.",
		"images": [
			["24-lid-assembly.png", "Le couvercle assemblé"],
			["23-lid-forming-buck.png", "La forme de cintrage"],
			["25-lid-power-selector-switch.png", "Le sélecteur d'alimentation"],
			["26-lid-hold-down-catch.png", "Loquet de maintien"],
			["27-lid-hold-down-catch-exploded.png", "Loquet en vue éclatée"],
			["28-lid-lamp-baffle.png", "Plaque déflectrice des lampes"],
		],
	},
	"case": {
		"title": "Enveloppe du boîtier",
		"text": "L'enveloppe du boîtier, comme le couvercle, est en aluminium de 2 mm d'épaisseur.",
		"images": [
			["22-case-wrapper.png", "L'enveloppe en aluminium"],
		],
	},
	"power-switch": {
		"title": "Interrupteur d'alimentation",
		"text": "L'interrupteur a été difficile à documenter : l'auteur l'a reconstitué à partir de nombreuses photos et de schémas de câblage, pour qu'il ressemble à l'original et fonctionne de la même façon. Il est fait de pièces imprimées, d'inserts filetés et de visserie en laiton.\n\nLe contact de court-circuit à ressort sera embouti dans une tôle de laiton entre deux matrices imprimées, qu'il faudra sans doute retoucher pour compenser le retour élastique.",
		"images": [
			["21-power-switch-panel.png", "Le panneau de l'interrupteur"],
		],
	},
	"battery-box": {
		"title": "Boîte à piles",
		"text": "La boîte à piles est prévue pour des accumulateurs lithium-ion 18650, avec leurs circuits de charge et de régulation.",
		"images": [
			["29-battery-box.png", "La boîte à piles"],
		],
	},
	"box": {
		"title": "Coffret en bois",
		"text": "Aucune Enigma ne serait complète sans son coffret en bois. Il est assemblé à queues droites borgnes, dessinées pour être fraisées d'un seul côté.\n\nLe compas qui tient le couvercle dans deux positions (la plus basse servait probablement à ombrer les lampes en plein soleil) et les guides de la porte avant sont en aluminium. Le loquet est une réplique achetée sur eBay.\n\nLa notice est imprimée sur papier décalcomanie puis transférée sur une feuille de styrène ; l'insigne Enigma est imprimé en 3D et rempli d'émail bleu ; le porte-lampe de rechange est imprimé lui aussi.\n\nDans le simulateur : F2 affiche ou masque le coffret.",
		"images": [
			["30-box-wooden-lid-stay.png", "Le coffret et le compas du couvercle"],
			["31-box-lid-latch.png", "Le loquet"],
			["32-box-lid-instruction-sheet-badge.png", "Notice, insigne et porte-lampe de rechange"],
			["33-box-finger-joints.png", "Les assemblages à queues droites"],
		],
	},
}


static func image(file: String) -> Texture2D:
	var path := IMAGE_DIR + file
	return load(path) if ResourceLoader.exists(path) else null
