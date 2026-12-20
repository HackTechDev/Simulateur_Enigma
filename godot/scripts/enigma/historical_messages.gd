# Messages historiques authentiques, avec leurs réglages, pour les déchiffrer dans le
# simulateur (panneau F1, onglet « Messages »). Chaque texte clair est vérifié par
# tests/test_enigma.gd. Les textes allemands gardent les conventions de l'époque :
# X pour le point, Q pour CH, nombres écrits en toutes lettres.
class_name HistoricalMessages
extends RefCounted

const MESSAGES := [
	{
		"id": "barbarossa",
		"title": "Barbarossa, 1941 (Heer)",
		"machine": "Enigma I",
		"description": "Message réel de l'opération Barbarossa, 7 juillet 1941 (partie 1) : rapport d'une unité à l'est.",
		"settings": {"rotors": ["II", "IV", "V"], "rings": "BUL", "positions": "BLA", "reflector": "B", "plugboard": "AV BS CG DL FU HZ IN KM OW RX"},
		"cipher": ("EDPUD NRGYS ZRCXN UYTPO MRMBO FKTBZ REZKM LXLVE FGUEY SIOZV EQMIK UBPMM "
			+ "YLKLT TDEIS MDICA GYKUA CTCDO MOHWX MUUIA UBSTS LRNBZ SZWNR FXWFY SSXJZ "
			+ "VIJHI DISHP RKLKA YUPAD TXQSP INQMA TLPIF SVKDA SCTAC DPBOP VHJK"),
		"plain": ("AUFKL XABTE ILUNG XVONX KURTI NOWAX KURTI NOWAX NORDW ESTLX SEBEZ XSEBE "
			+ "ZXUAF FLIEG ERSTR ASZER IQTUN GXDUB ROWKI XDUBR OWKIX OPOTS CHKAX OPOTS "
			+ "CHKAX UMXEI NSAQT DREIN ULLXU HRANG ETRET ENXAN GRIFF XINFX RGTX"),
	},
	{
		"id": "manuel_1930",
		"title": "Manuel d'instruction, 1930",
		"machine": "Enigma I, réflecteur A",
		"description": "Exemple du manuel d'utilisation de l'Enigma (Gebrauchsanleitung, 1930), avec le premier réflecteur, A.",
		"settings": {"rotors": ["II", "I", "III"], "rings": "XMV", "positions": "ABL", "reflector": "A", "plugboard": "AM FI NV PS TU WZ"},
		"cipher": ("GCDSE AHUGW TQGRK VLFGX UCALX VYMIG MMNMF DXTGN VHVRM MEVOU YFZSL RHDRR "
			+ "XFJWC FHUHM UNZEF RDISI KBGPM YVXUZ"),
		"plain": ("FEIND LIQEI NFANT ERIEK OLONN EBEOB AQTET XANFA NGSUE DAUSG ANGBA ERWAL "
			+ "DEXEN DEDRE IKMOS TWAER TSNEU STADT"),
	},
	{
		"id": "m4_1942",
		"title": "Kriegsmarine, 1942 (M4)",
		"machine": "M4, rotor Beta, réflecteur B mince",
		"description": "Message d'un sous-marin (U-264), 25 novembre 1942, déchiffré par le projet M4 en 2006.",
		"settings": {"greek": "Beta", "greek_ring": "A", "greek_position": "V", "rotors": ["II", "IV", "I"], "rings": "AAV", "positions": "JNA", "reflector": "B mince", "plugboard": "AT BL DF GJ HM NW OP QY RZ VX"},
		"cipher": ("NCZWV USXPN YMINH ZXMQX SFWXW LKJAH SHNMC OCCAK UQPMK CSMHK SEINJ USBLK "
			+ "IOSXC KUBHM LLXCS JUSRR DVKOH ULXWC CBGVL IYXEO AHXRH KKFVD REWEZ LXOBA "
			+ "FGYUJ QUKGR TVUKA MEURB VEKSU HHVOY HABCJ WMAKL FKLMY FVNRI ZRVVR TKOFD "
			+ "ANJMO LBGFF LEOPR GTFLV RHOWO PBEKV WMUQF MPWPA RMFHA GKXII BG"),
		"plain": ("VONVO NJLOO KSJHF FTTTE INSEI NSDRE IZWOY YQNNS NEUNI NHALT XXBEI ANGRI "
			+ "FFUNT ERWAS SERGE DRUEC KTYWA BOSXL ETZTE RGEGN ERSTA NDNUL ACHTD REINU "
			+ "LUHRM ARQUA NTONJ OTANE UNACH TSEYH SDREI YZWOZ WONUL GRADY ACHTS MYSTO "
			+ "SSENA CHXEK NSVIE RMBFA ELLTY NNNNN NOOOV IERYS ICHTE INSNU LL"),
	},
	{
		"id": "ukw_d_1945",
		"title": "Luftwaffe, 1945 (réflecteur D)",
		"machine": "Enigma I, réflecteur D",
		"description": "Message du 11 mars 1945 (2e partie, Luftwaffenkommando West), déchiffré par Ostwald et Weierud (Cryptologia, 2016).",
		"settings": {"rotors": ["I", "II", "V"], "rings": "PLX", "positions": "REJ", "reflector": "D", "ukw_d": "AV EZ GX PW LU CT IS KR HQ BO FN DM", "plugboard": "AJ CP DO FU GI MX QZ RW SV TY"},
		"cipher": ("DKRKI CUZAF MNSDC AWXVJ DVZNH DMOZN NWRJC KKJQO ELWIK XDUUF RCEGN OUNNQ "
			+ "CIIZX FUTNF BTNWI GOECK CMYUC KTTYB ZMDTU WCNWH OXOFX ERVQW JUCVY PQACQ "
			+ "EBMXE NOQKF LWRWR LGKXZ BPYWR GQVYG WJDGA QXKVC MQQJJ PVSLG WFZJZ HHWQG "
			+ "YFCQQ RMVRR QQIDQ QVVIW LJLBH LHHDI OFWUY JJQGX BWPZ"),
		"plain": ("ZWEIT ENSJA GDEIN SATZD OPPEL PKQJA BOJAG DIMER WEITE RTENG ESQWA DERUN "
			+ "TETBR INGBN GSRAU MXARI UNDTI EFFLI EGERB EKAEM PFUNG XJAGD VORST OSZXA "
			+ "LARMS TARTX PLATZ BEZIE HUNGS WMISE BEGLE ITSQU TZXWE TTERE RKUND UNGXD "
			+ "RITTE NSAUF KLAER UNGSE INSAT ZXLUF TBILD ERKUN DUNG"),
	},
]
