/** un texto en los tres idiomas del juego */
typedef L3 = { fr : String, en : String, es : String };

/** un palier de una estadistica: el valor que lo da, sus puntos en Eternaltwin y su titulo */
typedef CatGoal = { score : Int, points : Int, title : L3 };

/**
 * una estadistica del perfil: clave permanente (la de Eternaltwin: a-z, 0-9, _, . y -), su grupo, nombre, icono (ruta del sitio),
 * rareza (0..8, la de Eternaltwin) y paliers. staff: solo la ven los operadores (nunca el jugador ni Eternaltwin)
 */
typedef CatStat = { key : String, group : String, name : L3, icon : String, rarity : Int, goals : Array<CatGoal>, ?staff : Bool };

typedef CatGroup = { key : String, name : L3 };

/**
 * El catalogo de las estadisticas de los jugadores (anadido del port, PlayerStats): el unico sitio que dice los grupos, las
 * estadisticas con sus nombres, iconos y rareza, y sus paliers con sus titulos. Lo leen el perfil (PlayerProfile) y Eternaltwin
 * Activity (ActivitySync, que lo manda al arrancar). Las claves no cambian nunca: son las de Eternaltwin.
 * Los tipos de planeta salen de ExpData.BIOMES y las causas de muerte de DeathCause: un bioma o una causa nueva tiene su
 * estadistica sin tocar nada aqui (con un nombre y unos titulos genericos si no estan en las tablas de abajo).
 * Las estadisticas de cada tipo de anomalia (anomaly.<id>, kubindex.json) no estan en el catalogo: solo para los operadores.
 */
@:access(Lang)
class PlayerCatalog {

	/** prefijo de las estadisticas de cada tipo de anomalia (solo operadores, nunca en el catalogo) */
	public static inline var ANOMALY = "anomaly.";
	/** prefijo de las de cada tipo de planeta y de cada causa de muerte */
	public static inline var PLANET_TYPE = "planets.";
	public static inline var DEATH = "deaths.";
	/** las distinciones que da un operador (PlayerStats.addManual): tipo -> estadistica */
	public static var MANUAL = ["block" => "made_blocks", "planet" => "made_planets", "idea" => "ideas"];

	static var all : Array<CatStat>;
	static var byKey : Map<String, CatStat>;
	static var groups : Array<CatGroup>;

	static inline function t( fr : String, en : String, es : String ) : L3 return { fr : fr, en : en, es : es };

	/** puntos de cada palier segun su orden y la rareza de la estadistica (Eternaltwin reparte 1000 entre todos los del juego) */
	static function points( i : Int, rarity : Int ) : Int {
		var base = [5, 10, 20, 35, 50, 75, 100, 150];
		return Std.int(base[i < base.length ? i : base.length - 1] * (4 + rarity) / 4);
	}

	static function stat( key : String, group : String, name : L3, rarity : Int, goals : Array<{ s : Int, t : L3 }>, ?icon : String ) : CatStat {
		return { key : key, group : group, name : name, icon : icon != null ? icon : "/site/img/activity/" + key + ".png", rarity : rarity,
			goals : [for( i in 0...goals.length ) { score : goals[i].s, points : points(i, rarity), title : goals[i].t }] };
	}

	static inline function g( s : Int, fr : String, en : String, es : String ) return { s : s, t : t(fr, en, es) };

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

	/** lo que se ensena a todos y se manda a Eternaltwin (no las de cada anomalia) */
	public static inline function isPublic( key : String ) : Bool return !StringTools.startsWith(key, ANOMALY);

	static function build() {
		if( all != null ) return;
		groups = [
			{ key : "exploration", name : t("Exploration", "Exploration", "Exploración") },
			{ key : "planets", name : t("Types de planète", "Planet types", "Tipos de planeta") },
			{ key : "mining", name : t("Mine et construction", "Mining and building", "Minería y construcción") },
			{ key : "industry", name : t("Industrie", "Industry", "Industria") },
			{ key : "social", name : t("Vie sociale", "Social life", "Vida social") },
			{ key : "survival", name : t("Survie", "Survival", "Supervivencia") },
			{ key : "distinctions", name : t("Distinctions", "Distinctions", "Distinciones") },
		];
		all = [];
		var biomes = planetBiomes();
		// ---------------------------------------------------------------- exploracion
		all.push(stat("planets", "exploration", t("Planètes explorées", "Planets explored", "Planetas explorados"), 1, [
			g(1, "Premiers pas", "First steps", "Primeros pasos"),
			g(5, "Éclaireur", "Scout", "Explorador"),
			g(10, "Prospecteur", "Prospector", "Prospector"),
			g(25, "Arpenteur stellaire", "Star surveyor", "Agrimensor estelar"),
			g(50, "Cartographe galactique", "Galactic cartographer", "Cartógrafo galáctico"),
			g(100, "Légende de l'ESCorp", "ESCorp legend", "Leyenda de la ESCorp"),
		]));
		var typeGoals = [g(2, "Curieux", "Curious", "Curioso"), g(3, "Voyageur", "Traveller", "Viajero")];
		if( biomes.length > 3 ) typeGoals.push(g(biomes.length, "Globe-trotteur", "Globetrotter", "Trotamundos"));
		all.push(stat("planet_types", "exploration", t("Types de planète découverts", "Planet types discovered", "Tipos de planeta descubiertos"), 2, typeGoals));
		all.push(stat("comets", "exploration", t("Comètes visitées", "Comets visited", "Cometas visitados"), 2, [
			g(1, "Attrape-comète", "Comet catcher", "Cazacometas"),
			g(5, "Coureur de comètes", "Comet chaser", "Perseguidor de cometas"),
			g(10, "Dompteur de comètes", "Comet tamer", "Domador de cometas"),
			g(25, "Seigneur des comètes", "Comet lord", "Señor de los cometas"),
		]));
		all.push(stat("foreign_planets", "exploration", t("Planètes d'autres explorateurs visitées", "Other explorers' planets visited", "Planetas de otros exploradores visitados"), 1, [
			g(1, "Visiteur", "Visitor", "Visitante"),
			g(5, "Invité de marque", "Guest of honour", "Invitado de honor"),
			g(10, "Hôte des étoiles", "Guest of the stars", "Huésped de las estrellas"),
			g(25, "Ambassadeur", "Ambassador", "Embajador"),
		]));
		all.push(stat("anomalies", "exploration", t("Anomalies découvertes", "Anomalies discovered", "Anomalías descubiertas"), 1, [
			g(1, "Ça alors !", "Well, well!", "¡Vaya!"),
			g(10, "Fouineur", "Snoop", "Fisgón"),
			g(25, "Chercheur d'anomalies", "Anomaly seeker", "Buscador de anomalías"),
			g(50, "Anomaliste", "Anomalist", "Anomalista"),
			g(100, "Expert de l'ESCorp", "ESCorp expert", "Experto de la ESCorp"),
			g(250, "Archiviste de l'étrange", "Archivist of the strange", "Archivista de lo extraño"),
		]));
		all.push(stat("anomaly_types", "exploration", t("Types d'anomalie découverts", "Anomaly types discovered", "Tipos de anomalía descubiertos"), 3, [
			g(5, "Collectionneur", "Collector", "Coleccionista"),
			g(10, "Naturaliste", "Naturalist", "Naturalista"),
			g(20, "Encyclopédiste", "Encyclopedist", "Enciclopedista"),
			g(30, "Mémoire de la galaxie", "Memory of the galaxy", "Memoria de la galaxia"),
		]));
		all.push(stat("rare_anomalies", "exploration", t("Anomalies rares découvertes", "Rare anomalies discovered", "Anomalías raras descubiertas"), 5, [
			g(1, "Chanceux", "Lucky", "Afortunado"),
			g(3, "Dénicheur", "Treasure hunter", "Cazatesoros"),
			g(10, "Œil de lynx", "Eagle eye", "Ojo de lince"),
			g(25, "Légende vivante", "Living legend", "Leyenda viva"),
		]));
		all.push(stat("first_finds", "exploration", t("Premières découvertes", "First discoveries", "Primeros descubrimientos"), 4, [
			g(1, "Pionnier", "Pioneer", "Pionero"),
			g(10, "Défricheur", "Trailblazer", "Precursor"),
			g(50, "Premier sur place", "First on the scene", "El primero en llegar"),
			g(100, "Découvreur de mondes", "World discoverer", "Descubridor de mundos"),
		]));
		all.push(stat("event_finds", "exploration", t("Trouvailles des fêtes", "Holiday finds", "Hallazgos festivos"), 4, [
			g(1, "Esprit de fête", "Festive spirit", "Espíritu festivo"),
			g(5, "Lutin de l'espace", "Space elf", "Duende espacial"),
		]));
		all.push(stat("walked", "exploration", t("Kubes parcourus à pied", "Kubes walked", "Kubes recorridos a pie"), 1, [
			g(1000, "Promeneur", "Stroller", "Paseante"),
			g(10000, "Randonneur", "Hiker", "Excursionista"),
			g(50000, "Marcheur infatigable", "Tireless walker", "Caminante incansable"),
			g(200000, "Semelles de fer", "Iron soles", "Suelas de hierro"),
			g(1000000, "Arpenteur de l'infini", "Walker of the infinite", "Caminante del infinito"),
		]));
		all.push(stat("light_years", "exploration", t("Années-lumière parcourues", "Light-years travelled", "Años luz recorridos"), 1, [
			g(100, "Pilote", "Pilot", "Piloto"),
			g(1000, "Navigateur", "Navigator", "Navegante"),
			g(5000, "As du pilotage", "Ace pilot", "As del pilotaje"),
			g(20000, "Vagabond des étoiles", "Star wanderer", "Vagabundo estelar"),
		]));
		all.push(stat("takeoffs", "exploration", t("Décollages", "Takeoffs", "Despegues"), 0, [
			g(10, "Décollage immédiat", "Liftoff", "¡Despegue!"),
			g(100, "Habitué du cockpit", "Cockpit regular", "Habitual de la cabina"),
			g(500, "Fusée humaine", "Human rocket", "Cohete humano"),
			g(1000, "Toujours en partance", "Always departing", "Siempre de partida"),
		]));
		all.push(stat("landings", "exploration", t("Atterrissages", "Landings", "Aterrizajes"), 0, [
			g(10, "Train sorti", "Gear down", "Tren fuera"),
			g(100, "Atterrissage en douceur", "Smooth landing", "Aterrizaje suave"),
			g(500, "Pilote chevronné", "Seasoned pilot", "Piloto curtido"),
			g(1000, "Maître de l'atterrissage", "Landing master", "Maestro del aterrizaje"),
		]));
		// ---------------------------------------------------------------- tipos de planeta (ExpData.BIOMES, con su peso)
		for( i in 0...biomes.length ) {
			var b = biomes[i], n = biomeName(b);
			var weights : Array<Int> = @:privateAccess ExpData.ExpOffline.BWEIGHTS;
			var w = i < weights.length ? weights[i] : 50;
			var rarity = w >= 100 ? 1 : w >= 80 ? 2 : 3;
			function title( fr : String, en : String, es : String ) return t(StringTools.replace(fr, "%b", n.fr), StringTools.replace(en, "%b", n.en), StringTools.replace(es, "%b", n.es));
			all.push({ key : PLANET_TYPE + biomeKey(b), group : "planets", name : n, icon : "/site/img/planets/" + biomeKey(b) + ".png", rarity : rarity, goals : [
				{ score : 1, points : points(0, rarity), title : title("Explorateur de %b", "%b explorer", "Explorador de %b") },
				{ score : 5, points : points(1, rarity), title : title("Pionnier de %b", "%b pioneer", "Pionero de %b") },
				{ score : 10, points : points(2, rarity), title : title("Spécialiste de %b", "%b specialist", "Especialista de %b") },
				{ score : 25, points : points(3, rarity), title : title("Maître de %b", "%b master", "Maestro de %b") },
			] });
		}
		// ---------------------------------------------------------------- mina y construccion
		all.push(stat("blocks_broken", "mining", t("Blocs cassés", "Blocks broken", "Bloques rotos"), 0, [
			g(100, "Apprenti mineur", "Apprentice miner", "Aprendiz de minero"),
			g(1000, "Mineur", "Miner", "Minero"),
			g(10000, "Foreur", "Driller", "Perforador"),
			g(50000, "Briseur de roches", "Rock breaker", "Rompedor de rocas"),
			g(100000, "Laser vivant", "Living laser", "Láser viviente"),
			g(500000, "Dévoreur de planètes", "Planet eater", "Devorador de planetas"),
		]));
		all.push(stat("blocks_placed", "mining", t("Blocs posés", "Blocks placed", "Bloques colocados"), 0, [
			g(100, "Bricoleur", "Tinkerer", "Manitas"),
			g(1000, "Bâtisseur", "Builder", "Constructor"),
			g(10000, "Architecte", "Architect", "Arquitecto"),
			g(50000, "Maître d'œuvre", "Master builder", "Maestro de obras"),
			g(100000, "Bâtisseur de mondes", "Worldbuilder", "Constructor de mundos"),
		]));
		all.push(stat("kubes_found", "mining", t("Kubes répertoriés", "Kubes catalogued", "Kubes catalogados"), 1, [
			g(10, "Catalogueur", "Cataloguer", "Catalogador"),
			g(50, "Collectionneur de kubes", "Kube collector", "Coleccionista de kubes"),
			g(100, "Géologue", "Geologist", "Geólogo"),
			g(150, "Encyclopédie vivante", "Living encyclopedia", "Enciclopedia viviente"),
		]));
		all.push(stat("kubes_seen", "mining", t("Kubes observés au laser", "Kubes scanned", "Kubes observados con el láser"), 1, [
			g(25, "Œil curieux", "Curious eye", "Ojo curioso"),
			g(75, "Scanner ambulant", "Walking scanner", "Escáner andante"),
			g(150, "Rien ne m'échappe", "Nothing escapes me", "Nada se me escapa"),
		]));
		// ---------------------------------------------------------------- industria
		all.push(stat("crafts", "industry", t("Objets fabriqués", "Items crafted", "Objetos fabricados"), 0, [
			g(1, "Premier assemblage", "First assembly", "Primer montaje"),
			g(10, "Artisan", "Craftsman", "Artesano"),
			g(100, "Technicien", "Technician", "Técnico"),
			g(500, "Ingénieur", "Engineer", "Ingeniero"),
			g(1000, "Usine ambulante", "One-person factory", "Fábrica andante"),
		]));
		all.push(stat("recipes", "industry", t("Recettes différentes", "Different recipes", "Recetas distintas"), 2, [
			g(5, "Touche-à-tout", "Jack of all trades", "Aprendiz de todo"),
			g(10, "Inventeur", "Inventor", "Inventor"),
			g(25, "Savant fou", "Mad scientist", "Científico loco"),
			g(50, "Génie de la synthèse", "Synthesis genius", "Genio de la síntesis"),
		]));
		all.push(stat("charges_citronox", "industry", t("Charges de citronox utilisées", "Citronox charges used", "Cargas de citronox usadas"), 0, [
			g(100, "Zeste de citronox", "Citronox zest", "Pizca de citronox"),
			g(1000, "Jus de citronox", "Citronox juice", "Zumo de citronox"),
			g(10000, "Citronox à volonté", "Citronox galore", "Citronox a raudales"),
		]));
		all.push(stat("charges_etherium", "industry", t("Charges d'etherium utilisées", "Etherium charges used", "Cargas de eterium usadas"), 1, [
			g(100, "Lueur bleue", "Blue glow", "Brillo azul"),
			g(1000, "Flamme bleue", "Blue flame", "Llama azul"),
			g(10000, "Cœur d'etherium", "Etherium heart", "Corazón de eterium"),
		]));
		all.push(stat("charges_pink", "industry", t("Charges roses utilisées", "Pink charges used", "Cargas rosas usadas"), 3, [
			g(10, "La vie en rose", "Rose-tinted", "La vida en rosa"),
			g(100, "Rose bonbon", "Candy pink", "Rosa chicle"),
			g(1000, "Fuchsia absolu", "Total fuchsia", "Fucsia total"),
		]));
		all.push(stat("hexalite_got", "industry", t("Hexalite obtenue", "Hexalite obtained", "Hexalita obtenida"), 1, [
			g(100, "Petite monnaie", "Pocket change", "Calderilla"),
			g(1000, "Bourse pleine", "Full purse", "Bolsa llena"),
			g(10000, "Coffre d'hexalite", "Hexalite chest", "Cofre de hexalita"),
			g(50000, "Magnat de l'hexalite", "Hexalite tycoon", "Magnate de la hexalita"),
		]));
		all.push(stat("hexalite_spent", "industry", t("Hexalite dépensée", "Hexalite spent", "Hexalita gastada"), 1, [
			g(100, "Premier achat", "First purchase", "Primera compra"),
			g(1000, "Bon client", "Good customer", "Buen cliente"),
			g(10000, "Client privilégié", "Valued customer", "Cliente preferente"),
			g(50000, "Actionnaire de l'ESCorp", "ESCorp shareholder", "Accionista de la ESCorp"),
		]));
		all.push(stat("upgrades", "industry", t("Améliorations ESCorp", "ESCorp upgrades", "Mejoras de la ESCorp"), 2, [
			g(1, "Premier module", "First module", "Primer módulo"),
			g(5, "Bien équipé", "Well equipped", "Bien equipado"),
			g(10, "Suréquipé", "Overequipped", "Sobreequipado"),
		]));
		all.push(stat("market_bought", "industry", t("Articles achetés au marché", "Items bought at the market", "Artículos comprados en el mercado"), 0, [
			g(10, "Client", "Customer", "Cliente"),
			g(100, "Acheteur compulsif", "Shopaholic", "Comprador compulsivo"),
			g(1000, "Grossiste", "Wholesaler", "Mayorista"),
			g(10000, "Dévaliseur de robots", "Robot raider", "Saqueador de robots"),
		]));
		all.push(stat("market_sold", "industry", t("Articles vendus au marché", "Items sold at the market", "Artículos vendidos en el mercado"), 0, [
			g(10, "Vendeur", "Seller", "Vendedor"),
			g(100, "Marchand", "Merchant", "Mercader"),
			g(1000, "Négociant", "Trader", "Negociante"),
			g(10000, "Baron du commerce", "Trade baron", "Barón del comercio"),
		]));
		// ---------------------------------------------------------------- vida social
		all.push(stat("logins", "social", t("Connexions", "Logins", "Conexiones"), 0, [
			g(10, "De retour", "Back again", "De vuelta"),
			g(50, "Fidèle", "Faithful", "Fiel"),
			g(100, "Pilier du serveur", "Server pillar", "Pilar del servidor"),
			g(500, "Inséparable", "Inseparable", "Inseparable"),
		]));
		all.push(stat("days", "social", t("Jours de jeu", "Days played", "Días de juego"), 1, [
			g(7, "Une semaine dans les étoiles", "A week among the stars", "Una semana entre estrellas"),
			g(30, "Un mois en orbite", "A month in orbit", "Un mes en órbita"),
			g(100, "Centenaire", "Centurion", "Centenario"),
			g(365, "Un an de voyage", "A year of travel", "Un año de viaje"),
		]));
		all.push(stat("hours", "social", t("Heures de jeu", "Hours played", "Horas de juego"), 1, [
			g(1, "Moteurs chauds", "Engines warm", "Motores calientes"),
			g(10, "Passionné", "Enthusiast", "Apasionado"),
			g(50, "Explorateur dévoué", "Devoted explorer", "Explorador entregado"),
			g(100, "Vétéran", "Veteran", "Veterano"),
			g(500, "Vieux loup de l'espace", "Old space dog", "Viejo lobo del espacio"),
		]));
		all.push(stat("chat_world", "social", t("Messages au monde", "Messages to the world", "Mensajes al mundo"), 0, [
			g(10, "Bavard", "Chatty", "Charlatán"),
			g(100, "Porte-voix", "Megaphone", "Megáfono"),
			g(1000, "Radio galactique", "Galactic radio", "Radio galáctica"),
		]));
		all.push(stat("chat_planet", "social", t("Messages sur une planète", "Messages on a planet", "Mensajes en un planeta"), 0, [
			g(10, "Voisin sympa", "Friendly neighbour", "Vecino simpático"),
			g(100, "Animateur local", "Local host", "Animador local"),
			g(1000, "Voix de la planète", "Voice of the planet", "Voz del planeta"),
		]));
		all.push(stat("chat_private", "social", t("Messages privés", "Private messages", "Mensajes privados"), 0, [
			g(10, "Confident", "Confidant", "Confidente"),
			g(100, "Correspondant", "Pen pal", "Corresponsal"),
			g(1000, "Messager de l'ombre", "Shadow messenger", "Mensajero en la sombra"),
		]));
		all.push(stat("explorers_met", "social", t("Explorateurs croisés", "Explorers met", "Exploradores encontrados"), 1, [
			g(1, "Pas seul dans l'univers", "Not alone in the universe", "No estamos solos"),
			g(10, "Sociable", "Sociable", "Sociable"),
			g(25, "Populaire", "Popular", "Popular"),
			g(50, "Carrefour galactique", "Galactic crossroads", "Encrucijada galáctica"),
		]));
		all.push(stat("visitors", "social", t("Explorateurs reçus sur vos planètes", "Explorers welcomed on your planets", "Exploradores recibidos en tus planetas"), 2, [
			g(1, "Hôte", "Host", "Anfitrión"),
			g(5, "Maison ouverte", "Open house", "Casa abierta"),
			g(10, "Hôtelier", "Innkeeper", "Hostelero"),
			g(25, "Capitale de la galaxie", "Capital of the galaxy", "Capital de la galaxia"),
		]));
		all.push(stat("gifts", "social", t("Cadeaux reçus", "Gifts received", "Regalos recibidos"), 1, [
			g(1, "Petite attention", "Small token", "Detallito"),
			g(10, "Gâté", "Spoiled", "Mimado"),
			g(50, "Chouchou du serveur", "Server darling", "Favorito del servidor"),
		]));
		all.push(stat("gallery_kubes", "social", t("Kubes publiés dans la galerie", "Kubes in the gallery", "Kubes publicados en la galería"), 3, [
			g(1, "Exposant", "Exhibitor", "Expositor"),
			g(5, "Artiste", "Artist", "Artista"),
			g(10, "Designer", "Designer", "Diseñador"),
			g(25, "Maître kubiste", "Master cubist", "Maestro cubista"),
		]));
		all.push(stat("gallery_likes", "social", t("« J'aime » reçus", "Likes received", "«Me gusta» recibidos"), 3, [
			g(1, "Remarqué", "Noticed", "Notado"),
			g(10, "Apprécié", "Appreciated", "Apreciado"),
			g(50, "Coup de cœur", "Crowd favourite", "Flechazo"),
			g(100, "Star de la galerie", "Gallery star", "Estrella de la galería"),
		]));
		// ---------------------------------------------------------------- supervivencia
		all.push(stat("deaths", "survival", t("Morts", "Deaths", "Muertes"), 0, [
			g(1, "Baptême du feu", "Baptism of fire", "Bautismo de fuego"),
			g(10, "Casse-cou", "Daredevil", "Temerario"),
			g(50, "Kamikaze", "Kamikaze", "Kamikaze"),
			g(100, "Increvable", "Unkillable", "Indestructible"),
			g(500, "Immortel (ou presque)", "Immortal (almost)", "Inmortal (casi)"),
		]));
		var causes = deathTexts();
		for( c in deathCauses() ) {
			var d = causes.get(c);
			if( d == null ) d = { name : t("Morts (" + c + ")", "Deaths (" + c + ")", "Muertes (" + c + ")"), goals : [] };
			all.push(stat(DEATH + c, "survival", d.name, 2, d.goals));
		}
		all.push(stat("ship_returns", "survival", t("Retours au vaisseau", "Returns to the ship", "Regresos a la nave"), 0, [
			g(10, "Téléporté", "Beamed up", "Teletransportado"),
			g(100, "Retour express", "Express return", "Regreso exprés"),
			g(500, "Navette perpétuelle", "Perpetual shuttle", "Lanzadera perpetua"),
		]));
		// ---------------------------------------------------------------- distinciones (las da un operador)
		all.push(stat("made_blocks", "distinctions", t("Blocs créés et intégrés au jeu", "Blocks created and added to the game", "Bloques creados e integrados en el juego"), 7, [
			g(1, "Créateur de blocs", "Block creator", "Creador de bloques"),
			g(5, "Kubiste du jeu", "Game cubist", "Cubista del juego"),
			g(10, "Façonneur de matière", "Matter shaper", "Moldeador de materia"),
			g(25, "Bâtisseur de Galaxy55", "Galaxy55 builder", "Constructor de Galaxy55"),
		]));
		all.push(stat("made_planets", "distinctions", t("Planètes créées et intégrées au jeu", "Planets created and added to the game", "Planetas creados e integrados en el juego"), 8, [
			g(1, "Démiurge", "Demiurge", "Demiurgo"),
			g(3, "Créateur de mondes", "World creator", "Creador de mundos"),
			g(5, "Architecte cosmique", "Cosmic architect", "Arquitecto cósmico"),
		]));
		all.push(stat("ideas", "distinctions", t("Idées et bugs retenus", "Ideas and bugs accepted", "Ideas y errores aceptados"), 6, [
			g(1, "Bonne idée !", "Good idea!", "¡Buena idea!"),
			g(5, "Chasseur de bugs", "Bug hunter", "Cazador de errores"),
			g(10, "Conseiller de l'ESCorp", "ESCorp advisor", "Asesor de la ESCorp"),
			g(25, "Cerveau de l'équipe", "Team brain", "Cerebro del equipo"),
			g(50, "Pilier du projet", "Project pillar", "Pilar del proyecto"),
		]));
		byKey = [for( s in all ) s.key => s];
	}

	/** nombre y paliers de cada causa de muerte conocida (DeathCause) */
	static function deathTexts() : Map<String, { name : L3, goals : Array<{ s : Int, t : L3 }> }> {
		return [
			"fall" => { name : t("Chutes mortelles", "Fatal falls", "Caídas mortales"), goals : [
				g(1, "Mal du vide", "Fear of heights", "Vértigo"), g(10, "Ami de la gravité", "Gravity's friend", "Amigo de la gravedad"),
				g(50, "Parachute ? Quel parachute ?", "Parachute? What parachute?", "¿Paracaídas? ¿Qué paracaídas?")] },
			"lava" => { name : t("Plongeons dans la lave", "Lava dips", "Chapuzones en lava"), goals : [
				g(1, "Pieds brûlants", "Hot feet", "Pies calientes"), g(10, "Fondu", "Melted", "Derretido"), g(50, "Salamandre", "Salamander", "Salamandra")] },
			"acid" => { name : t("Bains d'acide", "Acid baths", "Baños de ácido"), goals : [
				g(1, "Peau sensible", "Sensitive skin", "Piel sensible"), g(10, "Dissous", "Dissolved", "Disuelto"), g(50, "Mariné à l'acide", "Acid-pickled", "Escabechado en ácido")] },
			"drown" => { name : t("Noyades", "Drownings", "Ahogamientos"), goals : [
				g(1, "La tasse", "Gulp", "Trago de agua"), g(10, "Coule comme une pierre", "Sinks like a stone", "Se hunde como una piedra"), g(50, "Ami des poissons", "Friend of the fishes", "Amigo de los peces")] },
			"sand" => { name : t("Enlisements", "Sunk in sand", "Hundimientos en arena"), goals : [
				g(1, "Pris au piège", "Trapped", "Atrapado"), g(10, "Sablier humain", "Human hourglass", "Reloj de arena humano"), g(50, "Roi des sables", "Sand king", "Rey de las arenas")] },
			"embers" => { name : t("Brûlures fatales", "Fatal burns", "Quemaduras fatales"), goals : [
				g(1, "Roussi", "Singed", "Chamuscado"), g(10, "Grillé", "Grilled", "A la parrilla"), g(50, "Phénix", "Phoenix", "Fénix")] },
			"dryad" => { name : t("Victimes des dryades", "Dryad victims", "Víctimas de las dríadas"), goals : [
				g(1, "Mauvaise rencontre", "Bad encounter", "Mal encuentro"), g(10, "Engrais pour dryades", "Dryad fertilizer", "Abono de dríadas"), g(50, "Ennemi des forêts", "Enemy of the forests", "Enemigo de los bosques")] },
			"bomb" => { name : t("Explosions", "Explosions", "Explosiones"), goals : [
				g(1, "Boum", "Boom", "Bum"), g(10, "Artificier maladroit", "Clumsy blaster", "Artificiero torpe"), g(50, "Tête brûlée", "Hothead", "Cabeza loca")] },
			"other" => { name : t("Autres morts", "Other deaths", "Otras muertes"), goals : [
				g(1, "Mystère", "Mystery", "Misterio"), g(10, "Malchanceux", "Unlucky", "Gafe")] },
		];
	}

	/** la descripcion de un palier: "<estadistica> : <valor>" */
	public static function goalDescription( s : CatStat, score : Int ) : L3 {
		return t(s.name.fr + " : " + score, s.name.en + ": " + score, s.name.es + ": " + score);
	}
}
