/** un texto en los tres idiomas del juego */
typedef L3 = { fr : String, en : String, es : String };

/**
 * un palier de una estadistica: el valor que lo da, sus puntos (de medio en medio; 0: ninguno), su titulo en masculino y en
 * femenino (null: solo un icono), su icono (el de la estadistica si no tiene uno propio) y su forma: un titulo que se lleva solo
 * (null), delante del nombre ("prefix": Capitaine Ada) o detras ("suffix": Ada l'Infatigable)
 */
typedef CatGoal = { score : Int, points : Float, title : Null<L3>, titleF : Null<L3>, icon : String, ?form : String };

/**
 * una estadistica del perfil: clave permanente (la de Eternaltwin: a-z, 0-9, _, . y -), su grupo, nombre, descripcion, icono
 * (ruta del sitio), rareza (0..8, la de Eternaltwin) y paliers. hidden: secreta (Eternaltwin la marca asi en su catalogo).
 * staff: solo la ven los operadores (nunca el jugador ni Eternaltwin)
 */
typedef CatStat = { key : String, group : String, name : L3, desc : L3, icon : String, rarity : Int, goals : Array<CatGoal>, ?hidden : Bool, ?staff : Bool };

typedef CatGroup = { key : String, name : L3 };

/** un palier tal como se escribe abajo: titulos "masculino|femenino" (uno solo si no cambia), en frances, ingles y espanol */
private typedef GoalDef = { s : Int, ?t : Array<String>, ?icon : String, ?form : String, ?free : Bool, ?pts : Float };

/**
 * El catalogo de las estadisticas de los jugadores (anadido del port, PlayerStats): el unico sitio que dice los grupos, las
 * estadisticas con sus nombres, descripciones, iconos y rareza, y sus paliers con sus titulos y sus puntos. Lo leen el perfil
 * (PlayerProfile) y Eternaltwin Activity (ActivitySync, que lo manda al arrancar). Las claves no cambian nunca: son las de Eternaltwin.
 * - Los paliers: faciles al principio, y meses de juego para los ultimos.
 * - Los puntos: TOTAL_POINTS entre todos los paliers que los dan, de medio en medio, segun su orden en la estadistica y su rareza
 *   (normalize), salvo los de puntos fijos (fixed). Los que no dan (demasiado faciles, demasiado raros o sin merito: mensajes,
 *   distinciones, los ultimos paliers de algunas) los tienen a 0.
 * - Los tipos de planeta salen de ExpData.BIOMES, las causas de muerte de DeathCause, el numero de recetas de KubData: un bioma o
 *   una causa nueva tiene su estadistica sin tocar nada aqui (con titulos genericos si no esta en las tablas de abajo).
 * - Cada tipo de anomalia (anomaly.<id>, kubindex.json) tiene su estadistica secreta, con un sufijo; los operadores ven ademas la
 *   fecha de la primera (PlayerProfile).
 */
@:access(Lang)
class PlayerCatalog {

	/** los puntos de todos los paliers juntos (Eternaltwin da a cada juego 1000 y reparte segun los del catalogo) */
	public static inline var TOTAL_POINTS = 1000.;
	/** prefijo de las estadisticas de cada tipo de anomalia */
	public static inline var ANOMALY = "anomaly.";
	/** prefijo de las de cada tipo de planeta y de cada causa de muerte */
	public static inline var PLANET_TYPE = "planets.";
	public static inline var DEATH = "deaths.";
	/** los iconos de las estadisticas en el sitio (32x32, de las imagenes del juego) */
	public static inline var ICONS = "/site/img/activity/";
	/** las distinciones que da un operador (PlayerStats.addManual): tipo -> estadistica */
	public static var MANUAL = ["block" => "made_blocks", "planet" => "made_planets", "idea" => "ideas", "bug" => "bugs"];

	/** puntos de cada palier segun su orden en la estadistica (antes de repartir TOTAL_POINTS) */
	static var BASE = [5., 10, 20, 35, 50, 75, 100, 150, 200, 300];
	/** que paliers dan puntos */
	static inline var PTS_NONE = 0;
	static inline var PTS_FIRST = 1;
	static inline var PTS_ALL = 2;

	static var all : Array<CatStat>;
	/** los paliers de puntos fijos */
	static var fixedGoals : Array<CatGoal>;
	static var byKey : Map<String, CatStat>;
	static var groups : Array<CatGroup>;

	static inline function t( fr : String, en : String, es : String ) : L3 return { fr : fr, en : en, es : es };

	static function g( s : Int, fr : String, en : String, es : String ) : GoalDef return { s : s, t : [fr, en, es] };

	/** un titulo que se lleva delante del nombre */
	static function pre( d : GoalDef ) : GoalDef {
		d.form = "prefix";
		return d;
	}

	/** un titulo que se lleva detras del nombre */
	static function suf( d : GoalDef ) : GoalDef {
		d.form = "suffix";
		return d;
	}

	/** un palier con su propio icono (ICONS + file) */
	static function picto( d : GoalDef, file : String ) : GoalDef {
		d.icon = ICONS + file;
		return d;
	}

	/** un palier sin puntos */
	static function free( d : GoalDef ) : GoalDef {
		d.free = true;
		return d;
	}

	/** un palier con puntos fijos (fuera del reparto de normalize) */
	static function fixed( d : GoalDef, pts : Float ) : GoalDef {
		d.pts = pts;
		return d;
	}

	/** un palier sin titulo: solo su picto (ICONS + file) */
	static function only( s : Int, file : String ) : GoalDef return { s : s, icon : ICONS + file };

	/** "masculino|femenino": uno de los dos (el mismo si no hay |) */
	static function form( s : String, fem : Bool ) : String {
		var i = s.indexOf("|");
		return i < 0 ? s : fem ? s.substr(i + 1) : s.substr(0, i);
	}

	static function title( d : GoalDef, fem : Bool ) : Null<L3> return d.t == null ? null : t(form(d.t[0], fem), form(d.t[1], fem), form(d.t[2], fem));

	static function weight( i : Int, rarity : Int ) : Float return BASE[i < BASE.length ? i : BASE.length - 1] * (4 + rarity) / 4;

	static function stat( key : String, group : String, name : L3, desc : L3, rarity : Int, defs : Array<GoalDef>, pts = PTS_ALL, hidden = false, ?icon : String ) : CatStat {
		if( icon == null ) icon = ICONS + key + ".png";
		var goals = [];
		for( i in 0...defs.length ) {
			var d = defs[i];
			var scored = d.free != true && (pts == PTS_ALL || (pts == PTS_FIRST && i == 0));
			var g : CatGoal = { score : d.s, points : d.pts != null ? d.pts : scored ? weight(i, rarity) : 0., title : title(d, false),
				titleF : title(d, true), icon : d.icon != null ? d.icon : icon, form : d.form };
			if( d.pts != null ) fixedGoals.push(g);
			goals.push(g);
		}
		var st : CatStat = { key : key, group : group, name : name, desc : desc, icon : icon, rarity : rarity, goals : goals };
		if( hidden ) st.hidden = true;
		return st;
	}

	/** clave de un bioma en el sitio y en Eternaltwin: sin "BI", en minusculas (BIWinterPeaks: winterpeaks) */
	public static function biomeKey( biome : String ) : String {
		return (StringTools.startsWith(biome, "BI") ? biome.substr(2) : biome).toLowerCase();
	}

	/** un texto de Lang en los tres idiomas (Lang.T: [espanol, ingles, frances]) */
	public static function lang3( key : String ) : L3 {
		var a = Lang.T.get(key);
		return a == null ? t(key, key, key) : t(a[2], a[1], a[0]);
	}

	/** nombre del tipo de planeta biome (Lang "biome.<bioma>") */
	public static function biomeName( biome : String ) : L3 {
		var n = lang3("biome." + biome);
		return n.fr == "biome." + biome ? t(biomeKey(biome), biomeKey(biome), biomeKey(biome)) : n;
	}

	/** los tipos de planeta de la galaxia (ExpData.BIOMES: los Trefonds de la v1.2 entran solos) */
	public static function planetBiomes() : Array<String> return @:privateAccess ExpData.ExpOffline.BIOMES.copy();

	/** las causas de muerte (DeathCause) */
	public static function deathCauses() : Array<String> return [for( i in 0...DeathCause.MAX + 1 ) (i : DeathCause).name()];

	/** cuantas recetas tiene el juego (KubData) */
	static function recipeCount() : Int {
		var ids = new Map<Int, Bool>();
		for( l in @:privateAccess KubData.get().makes ) for( r in l ) ids.set(r.id, true);
		return Lambda.count(ids);
	}

	/** los nombres de las anomalias muy raras (RareFind), en los tres idiomas */
	static function rareNames() : L3 {
		var fr = [], en = [], es = [];
		for( a in KubData.get().anomalies ) if( RareFind.isRare(a.id) ) {
			es.push(a.names[0]);
			en.push(a.names[1]);
			fr.push(a.names[2]);
		}
		return t(fr.join(", "), en.join(", "), es.join(", "));
	}

	public static function groupList() : Array<CatGroup> {
		build();
		return groups;
	}

	/** todas las estadisticas en el orden del perfil */
	public static function stats() : Array<CatStat> {
		build();
		return all;
	}

	public static function get( key : String ) : Null<CatStat> {
		build();
		return byKey.get(key);
	}

	/** los paliers de la ultima cifra n (la de los datos del juego: todos los tipos, todas las recetas) si es mayor que el anterior */
	static function upTo( defs : Array<GoalDef>, last : GoalDef ) : Array<GoalDef> {
		if( defs.length == 0 || last.s > defs[defs.length - 1].s ) defs.push(last);
		return defs;
	}

	static function build() {
		if( all != null ) return;
		groups = [
			{ key : "exploration", name : t("Exploration", "Exploration", "Exploración") },
			{ key : "planets", name : t("Types de planète", "Planet types", "Tipos de planeta") },
			{ key : "anomalies", name : t("Types d'anomalie", "Anomaly types", "Tipos de anomalía") },
			{ key : "mining", name : t("Mine et construction", "Mining and building", "Minería y construcción") },
			{ key : "industry", name : t("Industrie", "Industry", "Industria") },
			{ key : "social", name : t("Vie sociale", "Social life", "Vida social") },
			{ key : "survival", name : t("Survie", "Survival", "Supervivencia") },
			{ key : "distinctions", name : t("Distinctions", "Distinctions", "Distinciones") },
		];
		all = [];
		fixedGoals = [];
		var biomes = planetBiomes();
		// ---------------------------------------------------------------- exploracion
		all.push(stat("tutorial", "exploration", t("Formation ESCorp", "ESCorp training", "Formación ESCorp"),
			t("Le tutoriel terminé ou passé.", "The tutorial finished or skipped.", "El tutorial terminado o saltado."), 0, [
			{ s : 1 },
		], PTS_NONE));
		all.push(stat("planets", "exploration", t("Planètes explorées", "Planets explored", "Planetas explorados"),
			t("Planètes de votre galaxie où vous avez posé le pied au moins une fois.", "Planets of your galaxy you have set foot on at least once.",
				"Planetas de tu galaxia que has pisado al menos una vez."), 1, [
			g(1, "Premiers pas", "First steps", "Primeros pasos"),
			g(10, "Éclaireur|Éclaireuse", "Scout", "Explorador|Exploradora"),
			g(25, "Prospecteur|Prospectrice", "Prospector", "Prospector|Prospectora"),
			g(50, "Arpenteur stellaire|Arpenteuse stellaire", "Star surveyor", "Agrimensor estelar|Agrimensora estelar"),
			picto(g(100, "Cartographe galactique", "Galactic cartographer", "Cartógrafo galáctico|Cartógrafa galáctica"), "flag.png"),
			g(250, "Explorateur chevronné|Exploratrice chevronnée", "Seasoned explorer", "Explorador curtido|Exploradora curtida"),
			g(500, "Conquérant des confins|Conquérante des confins", "Conqueror of the outer reaches", "Conquistador de los confines|Conquistadora de los confines"),
			g(1000, "Légende de l'ESCorp", "ESCorp legend", "Leyenda de la ESCorp"),
		]));
		all.push(stat("planet_types", "exploration", t("Types de planète visités", "Planet types visited", "Tipos de planeta visitados"),
			t("Types de planète différents où vous avez posé le pied, chez vous ou chez les autres.", "Different planet types you have set foot on, yours or other explorers'.",
				"Tipos de planeta distintos que has pisado, tuyos o de otros exploradores."), 2,
			upTo([g(2, "Curieux|Curieuse", "Curious", "Curioso|Curiosa"), g(3, "Voyageur|Voyageuse", "Traveller", "Viajero|Viajera")],
				g(biomes.length, "Globe-trotteur|Globe-trotteuse", "Globetrotter", "Trotamundos"))));
		all.push(stat("comets", "exploration", t("Comètes visitées", "Comets visited", "Cometas visitados"),
			t("Comètes différentes où vous avez posé le pied.", "Different comets you have set foot on.", "Cometas distintos que has pisado."), 2, [
			g(1, "Attrape-comète", "Comet catcher", "Cazacometas"),
			g(5, "Coureur de comètes|Coureuse de comètes", "Comet chaser", "Perseguidor de cometas|Perseguidora de cometas"),
			g(10, "Dompteur de comètes|Dompteuse de comètes", "Comet tamer", "Domador de cometas|Domadora de cometas"),
			g(25, "Chevaucheur de comètes|Chevaucheuse de comètes", "Comet rider", "Jinete de cometas"),
			g(50, "Seigneur des comètes|Dame des comètes", "Comet lord|Comet lady", "Señor de los cometas|Señora de los cometas"),
			g(100, "Astre errant", "Wandering star", "Astro errante"),
		]));
		all.push(stat("foreign_planets", "exploration", t("Planètes d'autres explorateurs visitées", "Other explorers' planets visited", "Planetas de otros exploradores visitados"),
			t("Planètes d'autres explorateurs où vous avez posé le pied.", "Other explorers' planets you have set foot on.", "Planetas de otros exploradores que has pisado."), 1, [
			g(1, "Visiteur|Visiteuse", "Visitor", "Visitante"),
			g(10, "Ambassadeur|Ambassadrice", "Ambassador", "Embajador|Embajadora"),
			g(50, "Citoyen de la galaxie|Citoyenne de la galaxie", "Citizen of the galaxy", "Ciudadano de la galaxia|Ciudadana de la galaxia"),
			g(100, "Nomade éternel|Nomade éternelle", "Eternal nomad", "Nómada eterno|Nómada eterna"),
		], PTS_NONE));
		all.push(stat("anomalies", "exploration", t("Anomalies découvertes", "Anomalies discovered", "Anomalías descubiertas"),
			t("Anomalies où vous êtes entré, chacune une fois, même si un autre explorateur l'avait trouvée avant.",
				"Anomalies you have entered, each once, even if another explorer found it first.",
				"Anomalías en las que has entrado, cada una una vez, aunque otro explorador la encontrara antes."), 1, [
			g(1, "Ça alors !", "Well, well!", "¡Vaya!"),
			g(10, "Fouineur|Fouineuse", "Snoop", "Fisgón|Fisgona"),
			g(50, "Chercheur d'anomalies|Chercheuse d'anomalies", "Anomaly seeker", "Buscador de anomalías|Buscadora de anomalías"),
			g(100, "Anomaliste", "Anomalist", "Anomalista"),
			g(250, "Expert de l'ESCorp|Experte de l'ESCorp", "ESCorp expert", "Experto de la ESCorp|Experta de la ESCorp"),
			g(500, "Chasseur d'étrangetés|Chasseuse d'étrangetés", "Oddity hunter", "Cazador de rarezas|Cazadora de rarezas"),
			g(1000, "Archiviste de l'étrange", "Archivist of the strange", "Archivista de lo extraño"),
			picto(g(2500, "Œil de l'ESCorp", "Eye of the ESCorp", "Ojo de la ESCorp"), "painting_volcano.png"),
		]));
		all.push(stat("anomaly_types", "exploration", t("Types d'anomalie découverts", "Anomaly types discovered", "Tipos de anomalía descubiertos"),
			t("Types d'anomalie différents où vous êtes entré.", "Different anomaly types you have entered.", "Tipos de anomalía distintos en los que has entrado."), 3, [
			g(5, "Collectionneur|Collectionneuse", "Collector", "Coleccionista"),
			g(10, "Naturaliste", "Naturalist", "Naturalista"),
			g(15, "Curieux de nature|Curieuse de nature", "Naturally curious", "Curioso por naturaleza|Curiosa por naturaleza"),
			g(20, "Encyclopédiste", "Encyclopedist", "Enciclopedista"),
			g(25, "Savant de l'étrange|Savante de l'étrange", "Scholar of the strange", "Sabio de lo extraño|Sabia de lo extraño"),
			picto(suf(g(30, "du F.U.R.I", "of the F.U.R.I", "del F.U.R.I")), "furi.png"),
		]));
		all.push(stat("first_finds", "exploration", t("Premières découvertes", "First discoveries", "Primeros descubrimientos"),
			t("Anomalies où vous êtes le premier explorateur du serveur à entrer.", "Anomalies you are the first explorer of the server to enter.",
				"Anomalías en las que eres el primer explorador del servidor en entrar."), 4, [
			g(1, "Pionnier|Pionnière", "Pioneer", "Pionero|Pionera"),
			g(10, "Défricheur|Défricheuse", "Trailblazer", "Precursor|Precursora"),
			g(25, "Premier sur place|Première sur place", "First on the scene", "El primero en llegar|La primera en llegar"),
			g(50, "Éclaireur de l'inconnu|Éclaireuse de l'inconnu", "Scout of the unknown", "Explorador de lo desconocido|Exploradora de lo desconocido"),
			g(100, "Découvreur de mondes|Découvreuse de mondes", "World discoverer", "Descubridor de mundos|Descubridora de mundos"),
			pre(g(250, "Professeur|Professeure", "Professor", "Profesor|Profesora")),
			g(500, "Légende des confins", "Legend of the outer reaches", "Leyenda de los confines"),
			picto(g(1000, "Premier partout|Première partout", "First everywhere", "El primero en todo|La primera en todo"), "painting_island.png"),
		]));
		var rare = rareNames();
		all.push(stat("rare_first_finds", "exploration", t("Anomalie rare", "Rare anomaly", "Anomalía rara"),
			t("Anomalies très rares (" + rare.fr + ") où vous êtes le premier explorateur du serveur à entrer : elles font une nouvelle sur Eternaltwin.",
				"Very rare anomalies (" + rare.en + ") you are the first explorer of the server to enter: they make a news item on Eternaltwin.",
				"Anomalías muy raras (" + rare.es + ") en las que eres el primer explorador del servidor en entrar: dan una noticia en Eternaltwin."), 7, [
			g(1, "Chanceux|Chanceuse", "Lucky", "Afortunado|Afortunada"),
			g(3, "Dénicheur de trésors|Dénicheuse de trésors", "Treasure hunter", "Cazatesoros"),
			g(5, "Œil de lynx", "Eagle eye", "Ojo de lince"),
			g(10, "Légende vivante", "Living legend", "Leyenda viva"),
			g(25, "Élu des étoiles|Élue des étoiles", "Chosen by the stars", "Elegido de las estrellas|Elegida de las estrellas"),
			g(100, "Mythe de la galaxie", "Myth of the galaxy", "Mito de la galaxia"),
		], PTS_NONE));
		all.push(stat("event_finds", "exploration", t("Trouvailles des fêtes", "Holiday finds", "Hallazgos festivos"),
			t("Anomalies des fêtes du calendrier (le sapin de Noël…) où vous êtes entré.", "Anomalies of the calendar holidays (the Christmas tree…) you have entered.",
				"Anomalías de las fiestas del calendario (el árbol de Navidad…) en las que has entrado."), 4, [
			g(1, "Esprit de fête", "Festive spirit", "Espíritu festivo"),
			g(5, "Lutin de l'espace|Lutine de l'espace", "Space elf", "Duende espacial"),
			g(10, "Fêtard galactique|Fêtarde galactique", "Galactic reveller", "Juerguista galáctico|Juerguista galáctica"),
			g(25, "Maître des fêtes|Maîtresse des fêtes", "Master of revels|Mistress of revels", "Maestro de fiestas|Maestra de fiestas"),
			g(50, "Calendrier vivant", "Living calendar", "Calendario viviente"),
			g(100, "Toujours en fête", "Always celebrating", "Siempre de fiesta"),
			picto(free(g(500, "Éternel fêtard|Éternelle fêtarde", "Eternal reveller", "Juerguista eterno|Juerguista eterna")), "lights.png"),
		]));
		all.push(stat("walked", "exploration", t("Kubes parcourus", "Kubes travelled", "Kubes recorridos"),
			t("Distance parcourue sur les planètes et les comètes, à pied, en sautant ou au jetpack, en kubes (sans le vaisseau ni les téléportations).",
				"Distance covered on planets and comets, walking, jumping or with the jetpack, in kubes (no ship, no teleports).",
				"Distancia recorrida por planetas y cometas, a pie, saltando o con el jetpack, en kubes (sin la nave ni los teletransportes)."), 1, [
			g(1000, "Promeneur|Promeneuse", "Stroller", "Paseante"),
			g(10000, "Randonneur|Randonneuse", "Hiker", "Excursionista"),
			g(50000, "Marcheur infatigable|Marcheuse infatigable", "Tireless walker", "Caminante incansable"),
			g(100000, "Grand voyageur|Grande voyageuse", "Great traveller", "Gran viajero|Gran viajera"),
			g(250000, "Semelles de fer", "Iron soles", "Suelas de hierro"),
			g(500000, "Mollets d'acier", "Steel calves", "Pantorrillas de acero"),
			g(1000000, "Arpenteur de l'infini|Arpenteuse de l'infini", "Walker of the infinite", "Caminante del infinito"),
			suf(g(2500000, "l'Infatigable", "the Tireless", "el Incansable|la Incansable")),
			picto(free(g(5000000, "Au bout du monde", "To the end of the world", "Al fin del mundo")), "painting_moon.png"),
		]));
		all.push(stat("light_years", "exploration", t("Années-lumière parcourues", "Light-years travelled", "Años luz recorridos"),
			t("Distance parcourue sur la carte des étoiles (100 px de la carte = 1 année-lumière).", "Distance travelled on the star map (100 map px = 1 light-year).",
				"Distancia recorrida en el mapa estelar (100 px del mapa = 1 año luz)."), 1, [
			g(50, "Pilote", "Pilot", "Piloto"),
			g(250, "Navigateur|Navigatrice", "Navigator", "Navegante"),
			g(1000, "As du pilotage", "Ace pilot", "As del pilotaje"),
			g(2500, "Vagabond des étoiles|Vagabonde des étoiles", "Star wanderer", "Vagabundo estelar|Vagabunda estelar"),
			pre(g(5000, "Capitaine", "Captain", "Capitán|Capitana")),
			pre(g(10000, "Amiral|Amirale", "Admiral", "Almirante")),
			g(25000, "Au-delà des cartes", "Beyond the charts", "Más allá de los mapas"),
			g(50000, "Voyageur de l'infini|Voyageuse de l'infini", "Infinite voyager", "Viajero del infinito|Viajera del infinito"),
		], PTS_NONE));
		// ---------------------------------------------------------------- tipos de planeta (ExpData.BIOMES, con su peso)
		var weights : Array<Int> = @:privateAccess ExpData.ExpOffline.BWEIGHTS;
		for( i in 0...biomes.length ) {
			var b = biomes[i], n = biomeName(b);
			var w = i < weights.length ? weights[i] : 50, sx = BIOME_SUFFIX.get(biomeKey(b));
			var rarity = w >= 100 ? 1 : w >= 80 ? 2 : 3;
			function bg( s : Int, fr : String, en : String, es : String ) return g(s, StringTools.replace(fr, "%b", n.fr), StringTools.replace(en, "%b", n.en), StringTools.replace(es, "%b", n.es));
			all.push(stat(PLANET_TYPE + biomeKey(b), "planets", n, t("Planètes « " + n.fr + " » de votre galaxie où vous avez posé le pied.",
				"\"" + n.en + "\" planets of your galaxy you have set foot on.", "Planetas «" + n.es + "» de tu galaxia que has pisado."), rarity, [
				bg(1, "Explorateur de %b|Exploratrice de %b", "%b explorer", "Explorador de %b|Exploradora de %b"),
				bg(10, "Pionnier de %b|Pionnière de %b", "%b pioneer", "Pionero de %b|Pionera de %b"),
				bg(25, "Habitué de %b|Habituée de %b", "%b regular", "Habitual de %b"),
				bg(50, "Spécialiste de %b", "%b specialist", "Especialista de %b"),
				bg(100, "Maître de %b|Maîtresse de %b", "%b expert", "Maestro de %b|Maestra de %b"),
				bg(200, "Seigneur de %b|Dame de %b", "Lord of %b|Lady of %b", "Señor de %b|Señora de %b"),
				suf(free(sx != null ? g(500, sx[0], sx[1], sx[2]) : bg(500, "de %b", "of %b", "de %b"))),
			], PTS_ALL, false, "/site/img/planets/" + biomeKey(b) + ".png"));
		}
		// ---------------------------------------------------------------- tipos de anomalia (kubindex.json): un sufijo cada uno, secretas
		var suffixes = anomalySuffixes();
		for( a in KubData.get().anomalies ) {
			var n = t(a.names[2], a.names[1], a.names[0]), sx = suffixes.get(a.id);
			var rare = RareFind.isRare(a.id), event = a.event != null, cave = a.biomes != null;
			var need = rare ? 3 : event ? 5 : cave || a.id == "invisible" ? 10 : 25;
			all.push(stat(ANOMALY + a.id, "anomalies", n, t("Anomalies « " + n.fr + " » où vous êtes entré.", "\"" + n.en + "\" anomalies you have entered.",
				"Anomalías «" + n.es + "» en las que has entrado."), rare ? 6 : event ? 5 : 3, [
				suf(sx != null ? g(need, sx[0], sx[1], sx[2]) : g(need, "de " + n.fr, "of " + n.en, "de " + n.es)),
			], PTS_NONE, true));
		}
		// ---------------------------------------------------------------- mina y construccion
		all.push(stat("blocks_broken", "mining", t("Blocs cassés", "Blocks broken", "Bloques rotos"),
			t("Blocs cassés au laser.", "Blocks broken with the laser.", "Bloques rotos con el láser."), 0, [
			g(100, "Apprenti mineur|Apprentie mineuse", "Apprentice miner", "Aprendiz de minero|Aprendiz de minera"),
			g(1000, "Mineur|Mineuse", "Miner", "Minero|Minera"),
			g(5000, "Foreur|Foreuse", "Driller", "Perforador|Perforadora"),
			g(10000, "Briseur de roches|Briseuse de roches", "Rock breaker", "Rompedor de rocas|Rompedora de rocas"),
			g(50000, "Laser vivant", "Living laser", "Láser viviente"),
			g(100000, "Terrassier de l'espace|Terrassière de l'espace", "Space digger", "Excavador espacial|Excavadora espacial"),
			g(250000, "Dévoreur de planètes|Dévoreuse de planètes", "Planet eater", "Devorador de planetas|Devoradora de planetas"),
			g(500000, "Fléau des roches", "Bane of rocks", "Azote de las rocas"),
			picto(suf(g(1000000, "Brise-Monde", "Worldbreaker", "Rompemundos")), "digger.png"),
		]));
		all.push(stat("blocks_placed", "mining", t("Blocs posés", "Blocks placed", "Bloques colocados"),
			t("Blocs posés.", "Blocks placed.", "Bloques colocados."), 0, [
			g(100, "Bricoleur|Bricoleuse", "Tinkerer", "Manitas"),
			g(1000, "Bâtisseur|Bâtisseuse", "Builder", "Constructor|Constructora"),
			g(5000, "Maçon de l'espace|Maçonne de l'espace", "Space mason", "Albañil espacial"),
			g(10000, "Architecte", "Architect", "Arquitecto|Arquitecta"),
			g(50000, "Maître d'œuvre|Maîtresse d'œuvre", "Master builder", "Maestro de obras|Maestra de obras"),
			g(100000, "Bâtisseur de mondes|Bâtisseuse de mondes", "Worldbuilder", "Constructor de mundos|Constructora de mundos"),
			g(250000, "Urbaniste galactique", "Galactic planner", "Urbanista galáctico|Urbanista galáctica"),
			picto(g(500000, "Sculpteur de planètes|Sculptrice de planètes", "Planet sculptor", "Escultor de planetas|Escultora de planetas"), "painting_village.png"),
		]));
		all.push(stat("kubes_found", "mining", t("Kubes répertoriés", "Kubes catalogued", "Kubes catalogados"),
			t("Kubes répertoriés dans la Base de données ESCorp.", "Kubes catalogued in the ESCorp database.", "Kubes catalogados en la base de datos de la ESCorp."), 1, [
			g(10, "Catalogueur|Catalogueuse", "Cataloguer", "Catalogador|Catalogadora"),
			g(25, "Amateur de kubes|Amatrice de kubes", "Kube fancier", "Aficionado a los kubes|Aficionada a los kubes"),
			g(50, "Collectionneur de kubes|Collectionneuse de kubes", "Kube collector", "Coleccionista de kubes"),
			g(100, "Géologue", "Geologist", "Geólogo|Geóloga"),
			g(150, "Minéralogiste", "Mineralogist", "Mineralogista"),
			g(200, "Taxinomiste", "Taxonomist", "Taxonomista"),
			picto(g(250, "Encyclopédie vivante", "Living encyclopedia", "Enciclopedia viviente"), "bust.png"),
		]));
		all.push(stat("bedrock", "mining", t("Roche mère atteinte", "Bedrock reached", "Roca madre alcanzada"),
			t("Vous avez tenté de miner la roche mère, le fond indestructible des planètes.", "You tried to mine the bedrock, the unbreakable bottom of planets.",
				"Intentaste minar la roca madre, el fondo indestructible de los planetas."), 5, [
			suf(g(1, "le Têtu|la Têtue", "the Stubborn", "el Testarudo|la Testaruda")),
		], PTS_NONE, true));
		// ---------------------------------------------------------------- industria
		all.push(stat("crafts", "industry", t("Objets fabriqués", "Items crafted", "Objetos fabricados"),
			t("Objets fabriqués avec une recette.", "Items crafted with a recipe.", "Objetos fabricados con una receta."), 0, [
			g(1, "Premier assemblage", "First assembly", "Primer montaje"),
			g(50, "Artisan|Artisane", "Craftsman|Craftswoman", "Artesano|Artesana"),
			g(250, "Technicien|Technicienne", "Technician", "Técnico|Técnica"),
			g(1000, "Ingénieur|Ingénieure", "Engineer", "Ingeniero|Ingeniera"),
			g(2500, "Usine ambulante", "One-person factory", "Fábrica andante"),
			g(5000, "Chaîne de montage", "Assembly line", "Cadena de montaje"),
			g(10000, "Industriel de l'ESCorp|Industrielle de l'ESCorp", "ESCorp industrialist", "Industrial de la ESCorp"),
		]));
		all.push(stat("recipes", "industry", t("Recettes différentes", "Different recipes", "Recetas distintas"),
			t("Recettes différentes réalisées.", "Different recipes crafted.", "Recetas distintas realizadas."), 2,
			upTo([
				g(5, "Touche-à-tout", "Jack of all trades", "Aprendiz de todo"),
				g(10, "Inventeur|Inventrice", "Inventor", "Inventor|Inventora"),
				g(25, "Savant fou|Savante folle", "Mad scientist", "Científico loco|Científica loca"),
				only(50, "vase.png"),
				g(75, "Génie de la synthèse", "Synthesis genius", "Genio de la síntesis"),
			], pre(g(recipeCount(), "Docteur|Docteure", "Doctor", "Doctor|Doctora")))));
		all.push(stat("charges_citronox", "industry", t("Charges de citronox utilisées", "Citronox charges used", "Cargas de citronox usadas"),
			t("Charges jaunes de citronox utilisées pour miner.", "Yellow citronox charges used for mining.", "Cargas amarillas de citronox usadas para minar."), 0, [
			g(1, "Goût acide", "Sour taste", "Sabor ácido"),
			g(100, "Zeste de citronox", "Citronox zest", "Pizca de citronox"),
			g(500, "Presse-citronox", "Citronox squeezer", "Exprimidor de citronox"),
			g(1000, "Jus de citronox", "Citronox juice", "Zumo de citronox"),
			g(5000, "Citronox à volonté", "Citronox galore", "Citronox a raudales"),
			g(10000, "Roi du citronox|Reine du citronox", "Citronox king|Citronox queen", "Rey del citronox|Reina del citronox"),
		]));
		all.push(stat("charges_etherium", "industry", t("Charges d'etherium utilisées", "Etherium charges used", "Cargas de eterium usadas"),
			t("Charges bleues d'etherium utilisées pour miner.", "Blue etherium charges used for mining.", "Cargas azules de eterium usadas para minar."), 1, [
			g(1, "Première lueur", "First glow", "Primer brillo"),
			g(100, "Lueur bleue", "Blue glow", "Brillo azul"),
			g(500, "Éclat d'azur", "Azure gleam", "Destello azul"),
			g(1000, "Flamme bleue", "Blue flame", "Llama azul"),
			g(5000, "Cœur d'etherium", "Etherium heart", "Corazón de eterium"),
			g(10000, "Âme d'etherium", "Etherium soul", "Alma de eterium"),
		]));
		all.push(stat("charges_pink", "industry", t("Charges roses utilisées", "Pink charges used", "Cargas rosas usadas"),
			t("Charges roses utilisées pour miner.", "Pink charges used for mining.", "Cargas rosas usadas para minar."), 3, [
			g(1, "Touche de rose", "Touch of pink", "Toque rosa"),
			g(10, "La vie en rose", "Rose-tinted", "La vida en rosa"),
			g(100, "Rose bonbon", "Candy pink", "Rosa chicle"),
			g(500, "Fuchsia absolu", "Total fuchsia", "Fucsia total"),
		]));
		all.push(stat("hexalite_got", "industry", t("Hexalite obtenue", "Hexalite obtained", "Hexalita obtenida"),
			t("Hexalite gagnée : ramassée, vendue au marché, contrats, cadeaux.", "Hexalite earned: picked up, sold at the market, contracts, gifts.",
				"Hexalita ganada: recogida, vendida en el mercado, contratos, regalos."), 1, [
			g(100, "Petite monnaie", "Pocket change", "Calderilla"),
			g(1000, "Bourse pleine", "Full purse", "Bolsa llena"),
			g(10000, "Coffre d'hexalite", "Hexalite chest", "Cofre de hexalita"),
			g(50000, "Rentier|Rentière", "Well-off", "Rentista"),
			g(100000, "Magnat de l'hexalite", "Hexalite tycoon", "Magnate de la hexalita"),
			g(250000, "Banquier de l'ESCorp|Banquière de l'ESCorp", "ESCorp banker", "Banquero de la ESCorp|Banquera de la ESCorp"),
			g(500000, "Fortune galactique", "Galactic fortune", "Fortuna galáctica"),
			g(1000000, "Millionnaire", "Millionaire", "Millonario|Millonaria"),
		]));
		all.push(stat("hexalite_spent", "industry", t("Hexalite dépensée", "Hexalite spent", "Hexalita gastada"),
			t("Hexalite dépensée en améliorations ESCorp.", "Hexalite spent on ESCorp upgrades.", "Hexalita gastada en mejoras de la ESCorp."), 1, [
			g(100, "Premier achat", "First purchase", "Primera compra"),
			g(1000, "Bon client|Bonne cliente", "Good customer", "Buen cliente|Buena clienta"),
			g(10000, "Client privilégié|Cliente privilégiée", "Valued customer", "Cliente preferente"),
			g(50000, "Dépensier|Dépensière", "Big spender", "Derrochador|Derrochadora"),
			g(100000, "Actionnaire de l'ESCorp", "ESCorp shareholder", "Accionista de la ESCorp"),
			free(g(250000, "Mécène", "Patron", "Mecenas")),
			free(g(500000, "Panier percé", "Spendthrift", "Manirroto|Manirrota")),
			free(g(1000000, "Pilier de l'économie", "Pillar of the economy", "Pilar de la economía")),
		]));
		all.push(stat("upgrades", "industry", t("Améliorations ESCorp", "ESCorp upgrades", "Mejoras de la ESCorp"),
			t("Améliorations ESCorp achetées.", "ESCorp upgrades bought.", "Mejoras de la ESCorp compradas."), 2, [
			g(1, "Premier module", "First module", "Primer módulo"),
			g(5, "Bien équipé|Bien équipée", "Well equipped", "Bien equipado|Bien equipada"),
			g(10, "Suréquipé|Suréquipée", "Overequipped", "Sobreequipado|Sobreequipada"),
			g(25, "Fidèle de l'ESCorp", "ESCorp loyalist", "Fiel de la ESCorp"),
			g(50, "Vaisseau amiral", "Flagship", "Buque insignia"),
			picto(suf(g(100, "de l'ESCorp", "of the ESCorp", "de la ESCorp")), "escorp.png"),
		]));
		all.push(stat("market_bought", "industry", t("Articles achetés au marché", "Items bought at the market", "Artículos comprados en el mercado"),
			t("Articles achetés aux robots du marché.", "Items bought from the market robots.", "Artículos comprados a los robots del mercado."), 0, [
			g(10, "Client|Cliente", "Customer", "Cliente|Clienta"),
			g(100, "Acheteur compulsif|Acheteuse compulsive", "Shopaholic", "Comprador compulsivo|Compradora compulsiva"),
			g(500, "Habitué du marché|Habituée du marché", "Market regular", "Habitual del mercado"),
			g(1000, "Grossiste", "Wholesaler", "Mayorista"),
			g(5000, "Dévaliseur de robots|Dévaliseuse de robots", "Robot raider", "Saqueador de robots|Saqueadora de robots"),
			g(10000, "Terreur des robots", "Robots' nightmare", "Pesadilla de los robots"),
			g(50000, "Roi du shopping|Reine du shopping", "Shopping king|Shopping queen", "Rey de las compras|Reina de las compras"),
		], PTS_NONE));
		all.push(stat("market_sold", "industry", t("Articles vendus au marché", "Items sold at the market", "Artículos vendidos en el mercado"),
			t("Articles vendus aux robots du marché.", "Items sold to the market robots.", "Artículos vendidos a los robots del mercado."), 0, [
			g(10, "Vendeur|Vendeuse", "Seller", "Vendedor|Vendedora"),
			g(100, "Marchand|Marchande", "Merchant", "Mercader"),
			g(500, "Colporteur|Colporteuse", "Peddler", "Buhonero|Buhonera"),
			g(1000, "Négociant|Négociante", "Trader", "Negociante"),
			g(5000, "Baron du commerce|Baronne du commerce", "Trade baron|Trade baroness", "Barón del comercio|Baronesa del comercio"),
			g(10000, "Magnat du marché", "Market mogul", "Magnate del mercado"),
			g(50000, "Empire commercial", "Trading empire", "Imperio comercial"),
		], PTS_NONE));
		// ---------------------------------------------------------------- vida social
		all.push(stat("days", "social", t("Jours de jeu", "Days played", "Días de juego"),
			t("Jours différents où vous avez joué (date du serveur).", "Different days you have played (server date).", "Días distintos en los que has jugado (fecha del servidor)."), 1, [
			g(7, "Une semaine dans les étoiles", "A week among the stars", "Una semana entre estrellas"),
			g(30, "Un mois en orbite", "A month in orbit", "Un mes en órbita"),
			g(60, "Habitué|Habituée", "Regular", "Habitual"),
			g(100, "Centenaire", "Centurion", "Centenario|Centenaria"),
			g(200, "Pilier du serveur", "Server pillar", "Pilar del servidor"),
			g(365, "Un an de voyage", "A year of travel", "Un año de viaje"),
			g(730, "Vétéran de l'ESCorp|Vétérane de l'ESCorp", "ESCorp veteran", "Veterano de la ESCorp|Veterana de la ESCorp"),
			picto(suf(g(1000, "l'Ancien|l'Ancienne", "the Elder", "el Anciano|la Anciana")), "painting_tree.png"),
		]));
		all.push(stat("hours", "social", t("Heures de jeu", "Hours played", "Horas de juego"),
			t("Heures de jeu actif (plus de 5 minutes sans rien faire ne comptent pas).", "Hours of active play (over 5 minutes idle do not count).",
				"Horas de juego activo (más de 5 minutos sin hacer nada no cuentan)."), 1, [
			g(1, "Moteurs chauds", "Engines warm", "Motores calientes"),
			g(10, "Passionné|Passionnée", "Enthusiast", "Apasionado|Apasionada"),
			g(50, "Explorateur dévoué|Exploratrice dévouée", "Devoted explorer", "Explorador entregado|Exploradora entregada"),
			g(100, "Accro aux étoiles", "Star addict", "Adicto a las estrellas|Adicta a las estrellas"),
			g(250, "Vieux loup de l'espace|Vieille louve de l'espace", "Old space dog", "Viejo lobo del espacio|Vieja loba del espacio"),
			g(500, "Insomniaque galactique", "Galactic insomniac", "Insomne galáctico|Insomne galáctica"),
			g(1000, "Né dans les étoiles|Née dans les étoiles", "Star-born", "Nacido en las estrellas|Nacida en las estrellas"),
			g(2000, "Éternel voyageur|Éternelle voyageuse", "Eternal traveller", "Viajero eterno|Viajera eterna"),
			picto(suf(free(g(5000, "de Galaxy55", "of Galaxy55", "de Galaxy55"))), "portrait.png"),
		]));
		all.push(stat("messages", "social", t("Messages envoyés", "Messages sent", "Mensajes enviados"),
			t("Messages envoyés sur tous les canaux (monde, planète, privés), ceux que l'anti-spam laisse passer.",
				"Messages sent on every channel (world, planet, private), those the anti-spam lets through.",
				"Mensajes enviados por todos los canales (mundo, planeta, privados), los que deja pasar el antispam."), 0, [
			g(10, "Bavard|Bavarde", "Chatty", "Charlatán|Charlatana"),
			g(100, "Causeur|Causeuse", "Talker", "Conversador|Conversadora"),
			g(500, "Porte-voix", "Megaphone", "Megáfono"),
			g(1000, "Radio galactique", "Galactic radio", "Radio galáctica"),
			g(5000, "Moulin à paroles", "Chatterbox", "Cotorra"),
			g(10000, "Voix de la galaxie", "Voice of the galaxy", "Voz de la galaxia"),
			g(25000, "Intarissable", "Inexhaustible", "Inagotable"),
			suf(g(50000, "le Conteur|la Conteuse", "the Storyteller", "el Cuentacuentos|la Cuentacuentos")),
		], PTS_NONE));
		all.push(stat("explorers_met", "social", t("Explorateurs croisés", "Explorers met", "Exploradores encontrados"),
			t("Explorateurs différents croisés sur une même planète.", "Different explorers met on the same planet.", "Exploradores distintos encontrados en un mismo planeta."), 1, [
			g(1, "Pas seul dans l'univers|Pas seule dans l'univers", "Not alone in the universe", "No estamos solos"),
			g(10, "Sociable", "Sociable", "Sociable"),
			g(25, "Populaire", "Popular", "Popular"),
			g(50, "Carrefour galactique", "Galactic crossroads", "Encrucijada galáctica"),
			g(100, "Connu de tous|Connue de tous", "Known to all", "Conocido por todos|Conocida por todos"),
			g(250, "Âme de la galaxie", "Soul of the galaxy", "Alma de la galaxia"),
		], PTS_NONE));
		all.push(stat("visitors", "social", t("Explorateurs reçus sur vos planètes", "Explorers welcomed on your planets", "Exploradores recibidos en tus planetas"),
			t("Explorateurs différents venus sur vos planètes.", "Different explorers who came to your planets.", "Exploradores distintos que han venido a tus planetas."), 2, [
			g(1, "Hôte|Hôtesse", "Host|Hostess", "Anfitrión|Anfitriona"),
			g(5, "Maison ouverte", "Open house", "Casa abierta"),
			g(10, "Hôtelier|Hôtelière", "Innkeeper", "Hostelero|Hostelera"),
			g(25, "Lieu de rendez-vous", "Meeting place", "Punto de encuentro"),
			g(50, "Capitale de la galaxie", "Capital of the galaxy", "Capital de la galaxia"),
			g(100, "Escale incontournable", "Must-see stopover", "Escala obligada"),
		], PTS_NONE));
		all.push(stat("gifts", "social", t("Cadeaux reçus", "Gifts received", "Regalos recibidos"),
			t("Cadeaux reçus.", "Gifts received.", "Regalos recibidos."), 1, [
			g(1, "Petite attention", "Small token", "Detallito"),
			g(10, "Gâté|Gâtée", "Spoiled", "Mimado|Mimada"),
			g(50, "Chouchou du serveur|Chouchoute du serveur", "Server darling", "Favorito del servidor|Favorita del servidor"),
			g(100, "Enfant gâté|Enfant gâtée", "Spoiled child", "Niño mimado|Niña mimada"),
			g(365, "Noël tous les jours", "Christmas every day", "Navidad todos los días"),
		], PTS_NONE));
		all.push(stat("gallery_kubes", "social", t("Kubes publiés dans la galerie", "Kubes in the gallery", "Kubes publicados en la galería"),
			t("Kubes publiés en ce moment dans la galerie du site.", "Kubes currently published in the site gallery.", "Kubes publicados ahora en la galería del sitio."), 3, [
			fixed(g(1, "Exposant de Galaxy55|Exposante de Galaxy55", "Galaxy55 exhibitor", "Expositor de Galaxy55|Expositora de Galaxy55"), 10),
			g(5, "Artiste", "Artist", "Artista"),
			g(10, "Designer", "Designer", "Diseñador|Diseñadora"),
			g(25, "Maître kubiste|Maîtresse kubiste", "Master cubist", "Maestro cubista|Maestra cubista"),
			g(50, "Galeriste", "Gallery owner", "Galerista"),
			picto(g(100, "Kubiste de génie", "Cubist genius", "Genio cubista"), "painting_hero.png"),
		], PTS_NONE));
		all.push(stat("gallery_likes", "social", t("« J'aime » reçus", "Likes received", "«Me gusta» recibidos"),
			t("« J'aime » reçus par vos kubes de la galerie.", "Likes received by your gallery kubes.", "«Me gusta» recibidos por tus kubes de la galería."), 3, [
			g(1, "Remarqué|Remarquée", "Noticed", "Notado|Notada"),
			g(10, "Apprécié|Appréciée", "Appreciated", "Apreciado|Apreciada"),
			g(50, "Coup de cœur", "Crowd favourite", "Flechazo"),
			g(100, "Star de la galerie", "Gallery star", "Estrella de la galería"),
			g(250, "Idole des kubistes", "Cubists' idol", "Ídolo de los cubistas"),
			g(500, "Muse", "Muse", "Musa"),
			g(1000, "Légende de la galerie", "Gallery legend", "Leyenda de la galería"),
		], PTS_NONE));
		// ---------------------------------------------------------------- supervivencia
		all.push(stat("deaths", "survival", t("Morts", "Deaths", "Muertes"),
			t("Morts, toutes causes (une toutes les 3 secondes au plus).", "Deaths, all causes (one every 3 seconds at most).", "Muertes, todas las causas (una cada 3 segundos como mucho)."), 0, [
			g(1, "Baptême du feu", "Baptism of fire", "Bautismo de fuego"),
			g(10, "Casse-cou", "Daredevil", "Temerario|Temeraria"),
			g(50, "Kamikaze", "Kamikaze", "Kamikaze"),
			g(100, "Increvable", "Unkillable", "Indestructible"),
			g(250, "Trompe-la-mort", "Death dodger", "Burlamuerte"),
			g(500, "Immortel (ou presque)|Immortelle (ou presque)", "Immortal (almost)", "Inmortal (casi)"),
			picto(suf(g(1000, "l'Immortel|l'Immortelle", "the Immortal", "el Inmortal|la Inmortal")), "heart.png"),
		]));
		var causes = deathTexts();
		for( c in deathCauses() ) {
			var d = causes.get(c);
			if( d == null ) d = { name : t("Morts (" + c + ")", "Deaths (" + c + ")", "Muertes (" + c + ")"), desc : t("Morts (" + c + ").", "Deaths (" + c + ").", "Muertes (" + c + ")."), goals : [], pts : PTS_NONE };
			all.push(stat(DEATH + c, "survival", d.name, d.desc, 2, d.goals, d.pts));
		}
		all.push(stat("ship_returns", "survival", t("Retours au vaisseau", "Returns to the ship", "Regresos a la nave"),
			t("Retours volontaires au vaisseau.", "Voluntary returns to the ship.", "Regresos voluntarios a la nave."), 0, [
			g(10, "Téléporté|Téléportée", "Beamed up", "Teletransportado|Teletransportada"),
			g(100, "Retour express", "Express return", "Regreso exprés"),
			g(500, "Navette perpétuelle", "Perpetual shuttle", "Lanzadera perpetua"),
			g(1000, "Élastique cosmique", "Cosmic bungee", "Elástico cósmico"),
		], PTS_NONE));
		// ---------------------------------------------------------------- distinciones (las da un operador, sin puntos)
		all.push(stat("made_blocks", "distinctions", t("Blocs créés et intégrés au jeu", "Blocks created and added to the game", "Bloques creados e integrados en el juego"),
			t("Blocs créés par le joueur et entrés dans le jeu.", "Blocks created by the player that made it into the game.",
				"Bloques creados por el jugador que han entrado en el juego."), 7, [
			g(1, "Créateur de blocs|Créatrice de blocs", "Block creator", "Creador de bloques|Creadora de bloques"),
			g(5, "Kubiste du jeu", "Game cubist", "Cubista del juego"),
			g(10, "Façonneur de matière|Façonneuse de matière", "Matter shaper", "Moldeador de materia|Moldeadora de materia"),
			g(25, "Bâtisseur de Galaxy55|Bâtisseuse de Galaxy55", "Galaxy55 builder", "Constructor de Galaxy55|Constructora de Galaxy55"),
		], PTS_NONE));
		all.push(stat("made_planets", "distinctions", t("Planètes créées et intégrées au jeu", "Planets created and added to the game", "Planetas creados e integrados en el juego"),
			t("Planètes créées par le joueur et entrées dans le jeu.", "Planets created by the player that made it into the game.",
				"Planetas creados por el jugador que han entrado en el juego."), 8, [
			g(1, "Démiurge", "Demiurge", "Demiurgo"),
			g(3, "Créateur de mondes|Créatrice de mondes", "World creator", "Creador de mundos|Creadora de mundos"),
			g(5, "Architecte cosmique", "Cosmic architect", "Arquitecto cósmico|Arquitecta cósmica"),
			g(10, "Dieu des planètes|Déesse des planètes", "Planet god|Planet goddess", "Dios de los planetas|Diosa de los planetas"),
		], PTS_NONE));
		all.push(stat("ideas", "distinctions", t("Idées suggérées et retenues", "Ideas suggested and accepted", "Ideas sugeridas y aceptadas"),
			t("Idées proposées par le joueur et retenues pour le jeu.", "Ideas suggested by the player and accepted for the game.",
				"Ideas propuestas por el jugador y aceptadas para el juego."), 6, [
			g(1, "Bonne idée !", "Good idea!", "¡Buena idea!"),
			g(5, "Force de proposition", "Idea machine", "Fuente de ideas"),
			g(10, "Conseiller de l'ESCorp|Conseillère de l'ESCorp", "ESCorp advisor", "Asesor de la ESCorp|Asesora de la ESCorp"),
			g(25, "Cerveau de l'équipe", "Team brain", "Cerebro del equipo"),
			g(50, "Pilier du projet", "Project pillar", "Pilar del proyecto"),
		], PTS_NONE));
		all.push(stat("bugs", "distinctions", t("Bugs signalés", "Bugs reported", "Errores señalados"),
			t("Bugs signalés par le joueur et confirmés.", "Bugs reported by the player and confirmed.",
				"Errores señalados por el jugador y confirmados."), 5, [
			g(1, "Œil de testeur", "Tester's eye", "Ojo de probador"),
			g(5, "Chasseur de bugs|Chasseuse de bugs", "Bug hunter", "Cazador de errores|Cazadora de errores"),
			g(10, "Exterminateur|Exterminatrice", "Exterminator", "Exterminador|Exterminadora"),
			g(25, "Fléau des bugs", "Bane of bugs", "Azote de los errores"),
			g(50, "Testeur en chef|Testeuse en chef", "Chief tester", "Probador jefe|Probadora jefa"),
		], PTS_NONE));
		normalize();
		byKey = [for( s in all ) s.key => s];
	}

	/**
	 * los puntos: TOTAL_POINTS (menos los fijos) repartidos segun el peso de cada palier (BASE por su orden y la rareza), de medio en
	 * medio, al menos medio punto; lo que falta o sobra al redondear, de medio en medio en los mas grandes
	 */
	static function normalize() {
		var gs = [for( s in all ) for( g in s.goals ) if( g.points > 0 && fixedGoals.indexOf(g) < 0 ) g];
		var sum = 0., total = TOTAL_POINTS;
		for( g in fixedGoals ) total -= g.points;
		for( g in gs ) sum += g.points;
		if( sum <= 0 ) return;
		var got = 0.;
		for( g in gs ) {
			g.points = Math.max(0.5, Math.round(g.points * total / sum * 2) / 2);
			got += g.points;
		}
		var order = [for( i in 0...gs.length ) i];
		order.sort((a, b) -> gs[a].points != gs[b].points ? (gs[a].points > gs[b].points ? -1 : 1) : a - b);
		var i = 0;
		while( Math.abs(total - got) > 0.25 && i < order.length * 4 ) {
			var step = total > got ? 0.5 : -0.5;
			var g = gs[order[i % order.length]];
			if( g.points + step >= 0.5 ) {
				g.points += step;
				got += step;
			}
			i++;
		}
	}

	/** el sufijo de cada tipo de planeta (su ultimo palier, sin puntos): fr, en, es; los demas, "de <tipo>" */
	static var BIOME_SUFFIX = [
		"autumn" => ["des Terres Rouges", "of Autumn", "del Otoño"],
		"winterpeaks" => ["des Sommets enneigés", "of the Winter Peaks", "de las Cumbres nevadas"],
		"mars" => ["des Sables arides", "of Mars", "de Marte"],
		"moon" => ["de la Rocaille sombre", "of the Moon", "de la Luna"],
		"acidforest" => ["de la Forêt acide", "of the Acid Forest", "del Bosque ácido"],
	];

	/** el sufijo de cada tipo de anomalia (kubindex.json): fr, en, es; las demas, "de <nombre>" */
	static function anomalySuffixes() : Map<String, Array<String>> {
		return [
			"capsule" => ["de la Capsule", "of the Capsule", "de la Cápsula"],
			"pillars" => ["des Piliers", "of the Pillars", "de los Pilares"],
			"robot" => ["du Robot", "of the Robot", "del Robot"],
			"bigcrater" => ["du Grand Cratère", "of the Great Crater", "del Gran Cráter"],
			"pyramid" => ["de la Pyramide", "of the Pyramid", "de la Pirámide"],
			"ruins" => ["des Ruines", "of the Ruins", "de las Ruinas"],
			"bigmush" => ["du Champignon géant", "of the Giant Mushroom", "de la Seta gigante"],
			"largepit" => ["du Gouffre", "of the Abyss", "de la Sima"],
			"ice" => ["de la Banquise", "of the Ice Field", "de la Banquisa"],
			"grove" => ["du Bosquet", "of the Grove", "de la Arboleda"],
			"artifact" => ["de l'Artefact", "of the Artifact", "del Artefacto"],
			"pit" => ["du Puits", "of the Pit", "del Pozo"],
			"fence" => ["de l'Enclos", "of the Enclosure", "del Cercado"],
			"volcano" => ["du Volcan", "of the Volcano", "del Volcán"],
			"crater" => ["des Météorites", "of the Meteorites", "de los Meteoritos"],
			"meadow" => ["des Prairies", "of the Meadows", "de las Praderas"],
			"cascade" => ["des Cascades", "of the Waterfalls", "de las Cascadas"],
			"lavafall" => ["des Cascades de lave", "of the Lava Falls", "de las Cascadas de lava"],
			"tree" => ["de l'Arbre isolé", "of the Lone Tree", "del Árbol solitario"],
			"burned" => ["des Terres brûlées", "of the Burnt Lands", "de las Tierras quemadas"],
			"heal" => ["des Calendulas", "of the Calendulas", "de las Caléndulas"],
			"bonus" => ["de l'Hexalite", "of Hexalite", "de la Hexalita"],
			"invisible" => ["l'Invisible", "the Invisible", "el Invisible|la Invisible"],
			"cavesphere" => ["des Géodes", "of the Geodes", "de las Geodas"],
			"caveruins" => ["des Profondeurs", "of the Depths", "de las Profundidades"],
			"cavefrozen" => ["des Grottes gelées", "of the Frozen Caves", "de las Cuevas heladas"],
			"cavegarden" => ["des Jardins souterrains", "of the Underground Gardens", "de los Jardines subterráneos"],
			"cavecharges" => ["du Citronox", "of Citronox", "del Citronox"],
			"caveveins" => ["des Filons", "of the Veins", "de las Vetas"],
			"cavecascade" => ["des Sources", "of the Springs", "de los Manantiales"],
			"cavelava" => ["des Sources de lave", "of the Lava Springs", "de los Manantiales de lava"],
			"cavebonus" => ["des Cristaux", "of the Crystals", "de los Cristales"],
			"christmastree" => ["de Noël", "of Christmas", "de Navidad"],
		];
	}

	/** nombre, descripcion y paliers de cada causa de muerte conocida (DeathCause) */
	static function deathTexts() : Map<String, { name : L3, desc : L3, goals : Array<GoalDef>, pts : Int }> {
		function d( fr : String, en : String, es : String ) return t("Morts " + fr + ".", "Deaths " + en + ".", "Muertes " + es + ".");
		return [
			"fall" => { name : t("Chutes mortelles", "Fatal falls", "Caídas mortales"), desc : d("par chute", "from a fall", "por caída"), pts : PTS_NONE, goals : [
				g(1, "Mal du vide", "Fear of heights", "Vértigo"),
				g(10, "Ami de la gravité|Amie de la gravité", "Gravity's friend", "Amigo de la gravedad|Amiga de la gravedad"),
				g(50, "Parachute ? Quel parachute ?", "Parachute? What parachute?", "¿Paracaídas? ¿Qué paracaídas?"),
				g(100, "Chute libre", "Free fall", "Caída libre")] },
			"lava" => { name : t("Plongeons dans la lave", "Lava dips", "Chapuzones en lava"), desc : d("dans la lave", "in lava", "en la lava"), pts : PTS_NONE, goals : [
				g(1, "Pieds brûlants", "Hot feet", "Pies calientes"), g(10, "Fondu|Fondue", "Melted", "Derretido|Derretida"),
				g(50, "Salamandre", "Salamander", "Salamandra"), g(100, "Né de la lave|Née de la lave", "Lava-born", "Nacido de la lava|Nacida de la lava")] },
			"acid" => { name : t("Bains d'acide", "Acid baths", "Baños de ácido"), desc : d("dans l'acide", "in acid", "en el ácido"), pts : PTS_NONE, goals : [
				g(1, "Peau sensible", "Sensitive skin", "Piel sensible"), g(10, "Dissous|Dissoute", "Dissolved", "Disuelto|Disuelta"),
				g(50, "Mariné à l'acide|Marinée à l'acide", "Acid-pickled", "Escabechado en ácido|Escabechada en ácido"), g(100, "Corrodé|Corrodée", "Corroded", "Corroído|Corroída")] },
			"drown" => { name : t("Noyades", "Drownings", "Ahogamientos"), desc : d("noyé", "by drowning", "ahogado"), pts : PTS_NONE, goals : [
				g(1, "La tasse", "Gulp", "Trago de agua"), g(10, "Coule comme une pierre", "Sinks like a stone", "Se hunde como una piedra"),
				g(50, "Ami des poissons|Amie des poissons", "Friend of the fishes", "Amigo de los peces|Amiga de los peces"), g(100, "Triton|Sirène", "Merman|Mermaid", "Tritón|Sirena")] },
			"sand" => { name : t("Enlisements", "Sunk in sand", "Hundimientos en arena"), desc : d("enlisé", "sunk in sand", "hundido en la arena"), pts : PTS_NONE, goals : [
				g(1, "Pris au piège|Prise au piège", "Trapped", "Atrapado|Atrapada"), g(10, "Sablier humain", "Human hourglass", "Reloj de arena humano"),
				g(50, "Roi des sables|Reine des sables", "Sand king|Sand queen", "Rey de las arenas|Reina de las arenas"), g(100, "Enseveli|Ensevelie", "Buried", "Sepultado|Sepultada")] },
			"embers" => { name : t("Brûlures fatales", "Fatal burns", "Quemaduras fatales"), desc : d("brûlé", "from burns", "quemado"), pts : PTS_NONE, goals : [
				g(1, "Roussi|Roussie", "Singed", "Chamuscado|Chamuscada"), g(10, "Grillé|Grillée", "Grilled", "A la parrilla"),
				g(50, "Phénix", "Phoenix", "Fénix"), g(100, "Cendres", "Ashes", "Cenizas")] },
			"dryad" => { name : t("Victimes des dryades", "Dryad victims", "Víctimas de las dríadas"), desc : d("par une dryade", "by a dryad", "por una dríada"), pts : PTS_NONE, goals : [
				g(1, "Mauvaise rencontre", "Bad encounter", "Mal encuentro"), g(10, "Engrais pour dryades", "Dryad fertilizer", "Abono de dríadas"),
				g(50, "Ennemi des forêts|Ennemie des forêts", "Enemy of the forests", "Enemigo de los bosques|Enemiga de los bosques"), g(100, "Proie des dryades", "Dryad prey", "Presa de las dríadas")] },
			"bomb" => { name : t("Explosions", "Explosions", "Explosiones"), desc : d("dans une explosion", "in an explosion", "en una explosión"), pts : PTS_NONE, goals : [
				fixed(g(1, "Boum", "Boom", "Bum"), 5), g(10, "Artificier maladroit|Artificière maladroite", "Clumsy blaster", "Artificiero torpe|Artificiera torpe"),
				g(50, "Tête brûlée", "Hothead", "Cabeza loca"), g(100, "Feu d'artifice", "Fireworks", "Fuegos artificiales")] },
			"other" => { name : t("Autres morts", "Other deaths", "Otras muertes"), desc : d("d'une autre cause que celles-ci", "from any other cause", "por otra causa"), pts : PTS_NONE, goals : [
				g(1, "Mystère", "Mystery", "Misterio"), g(10, "Malchanceux|Malchanceuse", "Unlucky", "Gafe"), g(50, "Chat noir", "Black cat", "Gato negro|Gata negra")] },
		];
	}

	/** un numero con los separadores de miles de cada idioma (1 000 000, 1,000,000, 1.000.000) */
	public static function number( n : Int, sep : String ) : String {
		var s = Std.string(n), out = "";
		while( s.length > 3 ) {
			out = sep + s.substr(s.length - 3) + out;
			s = s.substr(0, s.length - 3);
		}
		return s + out;
	}

	/** la descripcion de un palier: "<estadistica> : <valor>" */
	public static function goalDescription( s : CatStat, score : Int ) : L3 {
		return t(s.name.fr + " : " + number(score, " "), s.name.en + ": " + number(score, ","), s.name.es + ": " + number(score, "."));
	}
}
