/** Datos del explorador (ExploreProtocol.hx del original, sin Hash ni @:native) y el generador de datos sin servidor (Main.hx). */
typedef ExpSector = {
	var id : Int;
	var seed : Int;
	var width : Int;
	var height : Int;
	var name : String;
	/** semilla de la galaxia (anadido del port): la del sector Alpha; la de los otros sale de ella (Sectors.seedOf) */
	var galaxy : Int;
}

/** un agujero del sector: lleva al sector targetId (el pasaje: Sectors) */
typedef ExpHole = { x : Int, y : Int, targetId : Int, targetName : String };

enum ExpSystemStatus {
	SLocked( cost : Int );
	SOpen;
}

enum ExpPlanetStatus {
	PUnexplored;
	PActive;
	PAbandonned;
	PInvited;
	PForbidden;
	/** multijugador (anadido del port): planeta de otro jugador abierto solo a visitas */
	PVisit;
}

typedef ExpPlanet = {
	var id : Int;
	var seed : Int;
	var size : Int;
	var distance : Int;
	var name : String;
	var status : ExpPlanetStatus;
	var gas : Bool;
	var biome : String;
	/** cometa (Comets, añadido del port): su franja de tiempo; null en los planetas */
	@:optional var comet : Null<Int>;
}

typedef ExpSystem = {
	var id : Int;
	var seed : Int;
	var name : String;
	var x : Int;
	var y : Int;
	var status : ExpSystemStatus;
	var planets : Array<ExpPlanet>;
}

enum ExpShipPos {
	PInSector( x : Int, y : Int );
	PInSystem( id : Int );
	PPlanet( id : Int );
}

typedef ExpInfos = {
	var sector : ExpSector;
	var systems : Array<ExpSystem>;
	var holes : Array<ExpHole>;
	var shipPos : ExpShipPos;
	var energy : Int;
	var freeLicense : Bool;
}

/** Datos de sector y sistemas generados en local (exp.OfflineData del original sin servidor): todos los sistemas abiertos y planetas sin explorar. */
class ExpOffline {
	static var SYS(get, never) : String; static inline function get_SYS() return Lang.t("exp.system");
	/**
	 * Los tipos de planeta de cada sector (Sectors) y su parte. Alpha: los de base, con los pesos de la version publicada (sobre 410:
	 * 24,4 %, 24,4 %, 19,5 %, 19,5 % y 12,2 %), asi que en una partida de antes ningun planeta cambia de tipo. Beta, por mil: los de base
	 * el 20 % (5,3 %, 5,3 %, 3,9 %, 3,9 % y 1,6 %) y los nuevos el 80 % (la Fournaise y Monts Azur 18 %, los Tréfonds y Abysses
	 * 16 %, Gray Haven 12 %). Para equilibrarlos basta con cambiar un numero aqui; cambiar los de Alpha si cambia los planetas sin
	 * visitar de las partidas ya empezadas
	 */
	static var SECTOR_BIOMES = [
		[
			{ b : "BIAutumn", w : 100 },
			{ b : "BIWinterPeaks", w : 100 },
			{ b : "BIMars", w : 80 },
			{ b : "BIMoon", w : 80 },
			{ b : "BIAcidForest", w : 50 },
		],
		[
			{ b : "BIAutumn", w : 53 },
			{ b : "BIWinterPeaks", w : 53 },
			{ b : "BIMars", w : 39 },
			{ b : "BIMoon", w : 39 },
			{ b : "BIAcidForest", w : 16 },
			{ b : "BIGrayHaven", w : 120 },
			{ b : "BIHollows", w : 160 },
			{ b : "BIEmber", w : 180 },
			{ b : "BIAzure", w : 180 },
			{ b : "BIAbyss", w : 160 },
		],
	];
	/** todos los tipos de planeta del espacio */
	static var BIOMES = [for( e in SECTOR_BIOMES[Sectors.BETA] ) e.b];
	/** sistemas del sector; los que sustituyen a uno desaparecido (Licenses) siguen con los ids SYSTEMS, SYSTEMS + 1... */
	public static inline var SYSTEMS = 10;

	/** multijugador: los sistemas de las galaxias de otros jugadores en el mapa tienen ids desde aqui (ForeignMap) */
	public static inline var FOREIGN = 1000;
	/**
	 * multijugador: ids de los sistemas de otros jugadores en el mapa, de FOREIGN_FIRST a FOREIGN_FIRST + FOREIGN_SLOTS - 1, uno por
	 * hueco (ForeignMap.slotOf, un primo de huecos). Los de antes (FOREIGN + el orden de la lista), que guardan aun unas partidas, no
	 * caen en ninguno. El servidor no sabe cual es cual (depende de la lista que tiene el juego), solo que esta en ellos (ServerMap)
	 */
	public static inline var FOREIGN_FIRST = FOREIGN + 1000;
	public static inline var FOREIGN_SLOTS = 99991;
	/** lado (px) de una casilla del sector en el mapa (ExpRoom.GRID_WID) y de la vista de un sistema (ExpRoom), donde vuela la nave */
	public static inline var CELL = 32;
	public static inline var SOLAR_SIZE = 2200;

	/**
	 * la casilla del sector del k-esimo sistema de otros jugadores en el mapa (ForeignMap.inject): arriba a la izquierda, de 6 en 6
	 * filas abajo; con muchos pasan de la altura del sector (el servidor lo mira con los que manda: ServerMap)
	 */
	public static function foreignSpot( k : Int ) : { x : Int, y : Int } return { x : 4 + (k % 6) * 4, y : 4 + Std.int(k / 6) * 5 };

	/** los tipos de planeta de base, los del sector Alpha */
	public static function baseBiomes() : Array<String> return [for( e in SECTOR_BIOMES[Sectors.ALPHA] ) e.b];

	/**
	 * los nombres de un sector de la galaxia de semilla galaxy (ExpSector.galaxy): salen de la semilla del sector, y su constelacion
	 * nunca es la de Alpha
	 */
	public static function names( galaxy : Int, sector : Int ) : StarNames {
		return sector == Sectors.ALPHA ? new StarNames(galaxy) : new StarNames(Sectors.seedOf(galaxy, sector), new StarNames(galaxy).sector());
	}

	/** nombre de un sector en el idioma actual: "Secteur Alpha", sin su constelacion */
	public static function sectorShort( sector : Int ) : String return Lang.t("exp.sector." + sector);

	/** nombre del sector: "Secteur Alpha · Lyra" */
	static function sectorName( names : StarNames, sector : Int ) : String return sectorShort(sector) + " · " + names.sector();

	/** nombre del planeta id de la galaxia de semilla galaxy (ExpSector.galaxy) en el idioma actual */
	public static function planetName( galaxy : Int, id : Int ) : String {
		return names(galaxy, Sectors.ofPlanet(id)).planet(Sectors.local(Std.int(id / 10)), id % 10);
	}

	/** nombre del sistema id en el idioma actual (StarNames: sale de la semilla del sector) */
	public static function systemName( names : StarNames, id : Int ) : String {
		return SYS + " " + names.star(Sectors.local(id));
	}
	/** nombre del bioma en el idioma actual; tambien los que no salen al azar (las cometas) */
	public static function biomeName( biome : String ) : String {
		var n = Lang.t("biome." + biome);
		return n != "biome." + biome ? n : Lang.t("biome." + BIOMES[biomeIndex(biome)]);
	}

	public static function biomeIndex( biome : String ) : Int {
		var i = BIOMES.indexOf(biome);
		return i < 0 ? 0 : i;
	}

	/**
	 * la primera fila de los sistemas de un sector (ocupan 20): en Alpha, la de siempre; en Beta algo mas arriba, para dejar sitio por
	 * debajo al pasaje por el que se llega (Sectors.GATE_DOWN)
	 */
	static inline function systemsY( sector : Int ) : Int return sector == Sectors.ALPHA ? 25 : 20;

	static function generateSystem( id : Int, seed : Int, names : StarNames ) : ExpSystem {
		var rseed = new mt.Rand(seed);
		var s : ExpSystem = {
			id : id,
			seed : seed,
			name : systemName(names, id),
			planets : [],
			x : 20 + Sectors.local(id) * 3,
			y : systemsY(Sectors.ofSystem(id)),
			status : SOpen,
		};
		var total = 0, biomes = SECTOR_BIOMES[Sectors.ofSystem(id)];
		for( e in biomes ) total += e.w;
		for( i in 0...rseed.random(3) + 2 ) {
			var roll = rseed.random(total);
			var bi = 0;
			while( roll >= biomes[bi].w ) {
				roll -= biomes[bi].w;
				bi++;
			}
			s.planets.push({
				id : id * 10 + i,
				seed : seed + i,
				size : [1, 2, 2, 3][rseed.random(4)], // pequena 128, normal 256, grande 384
				distance : i,
				name : names.planet(Sectors.local(id), i),
				status : PUnexplored,
				gas : false,
				biome : biomes[bi].b,
			});
		}
		return s;
	}

	/** nombres del sector, los sistemas y los planetas en el idioma actual (al cambiar de idioma con el mapa abierto); los de otros
	    jugadores (ids desde FOREIGN) los pone ForeignMap.relabel: antes salian como los del jugador ("Sistema Eskel...") */
	public static function relabel( d : ExpInfos ) {
		var names = names(d.sector.galaxy, d.sector.id);
		d.sector.name = sectorName(names, d.sector.id);
		for( h in d.holes ) h.targetName = sectorShort(h.targetId);
		for( s in d.systems ) {
			if( s.id >= FOREIGN ) continue;
			s.name = systemName(names, s.id);
			for( i in 0...s.planets.length ) s.planets[i].name = names.planet(Sectors.local(s.id), i);
		}
	}

	/**
	 * `start` sustituye al planeta 0 del sistema 0 (con el que empieza la partida), `visited` son los planetas con licencia
	 * (activos), `pos` donde esta la nave en el mapa, `abandoned` los planetas abandonados y `gone` los sistemas que
	 * desaparecieron, en orden (Licenses, anadido del port). sector: cual de los dos (Sectors); de los demas parametros solo cuenta lo
	 * que es de el (cada numero dice su sector), y start es siempre de Alpha.
	 */
	public static function make( seed : Int, ?start : { seed : Int, biome : String, size : Int }, ?visited : Array<Int>, ?pos : Array<Int>, ?abandoned : Array<Int>, ?gone : Array<Int>, sector = 0 ) : ExpInfos {
		var galaxy = 1 + Std.int(Math.abs(seed)) % 999998, first = Sectors.first(sector);
		seed = Sectors.seedOf(galaxy, sector);
		var names = names(galaxy, sector), to = Sectors.through(sector), gate = Sectors.gateSpot(sector, to);
		var d : ExpInfos = {
			sector : { id : sector, seed : seed, width : 50, height : 50, name : sectorName(names, sector), galaxy : galaxy },
			systems : [],
			holes : [{ x : gate.x, y : gate.y, targetId : to, targetName : sectorShort(to) }],
			shipPos : PInSector(30, 30),
			energy : 100,
			freeLicense : true,
		};
		for( i in 0...SYSTEMS ) d.systems.push(generateSystem(first + i, seed + i, names));
		var rseed = new mt.Rand(seed);
		rseed.initSeed(seed);
		for( s in d.systems ) {
			s.x += rseed.random(2);
			s.y += rseed.random(20);
		}
		if( sector != Sectors.ALPHA ) everyBiome(d);
		if( start != null && sector == Sectors.ALPHA ) {
			var p = d.systems[0].planets[0];
			p.seed = start.seed;
			p.biome = start.biome;
			p.size = start.size;
		}
		var removed : Array<ExpSystem> = [];
		var gone = Sectors.gone(gone, sector);
		for( i in 0...gone.length ) {
			// el sector ya no tiene mas numeros (Licenses.abandon no deja llegar aqui)
			if( SYSTEMS + i >= Sectors.IDS ) break;
			var old = system(d, gone[i]);
			if( replaceSystem(d, gone[i], first + SYSTEMS + i, names) != null ) removed.push(old);
		}
		for( s in d.systems )
			for( p in s.planets ) {
				if( visited != null && visited.indexOf(p.id) >= 0 ) p.status = PActive;
				if( abandoned != null && abandoned.indexOf(p.id) >= 0 ) p.status = PAbandonned;
			}
		if( pos != null && pos.length > 0 )
			d.shipPos = switch( pos[0] ) {
				case 1: PInSystem(pos[1]);
				case 2: PPlanet(pos[1]);
				default: PInSector(pos[1], pos[2]);
			};
		// la nave estaba en un sistema que ya no esta: queda en el sector, donde estaba ese sistema
		for( s in removed ) {
			var inside = switch( d.shipPos ) {
				case PInSystem(id): id == s.id;
				case PPlanet(id): Lambda.exists(s.planets, function(p) return p.id == id);
				default: false;
			};
			if( inside ) d.shipPos = PInSector(s.x, s.y);
		}
		return d;
	}

	/**
	 * Beta tiene al menos un planeta de cada tipo nuevo (las misiones los piden): si en sus primeros sistemas falta alguno (el 2 % de
	 * las galaxias), sustituye a uno de base, siempre el mismo para la misma semilla
	 */
	static function everyBiome( d : ExpInfos ) {
		var base = baseBiomes(), rseed = new mt.Rand(0);
		rseed.initSeed(d.sector.seed + 77);
		for( e in SECTOR_BIOMES[d.sector.id] ) {
			if( e.w == 0 || base.indexOf(e.b) >= 0 || Lambda.exists(d.systems, s -> Lambda.exists(s.planets, p -> p.biome == e.b)) ) continue;
			var free = [for( s in d.systems ) for( p in s.planets ) if( base.indexOf(p.biome) >= 0 ) p];
			if( free.length > 0 ) free[rseed.random(free.length)].biome = e.b;
		}
	}

	/** el planeta pid de la galaxia de una partida y su sistema, en el sector que sea, y el mapa de ese sector; null si no esta */
	public static function find( uni : SaveData.UniInfo, pid : Int ) : { p : ExpPlanet, s : ExpSystem, d : ExpInfos } {
		var d = make(uni.seed, uni.start, null, null, uni.abandoned, uni.gone, Sectors.ofPlanet(pid));
		var f = planet(d, pid);
		return f == null ? null : { p : f.p, s : f.s, d : d };
	}

	public static function system( d : ExpInfos, id : Int ) : ExpSystem {
		for( s in d.systems ) if( s.id == id ) return s;
		return null;
	}

	/**
	 * Rejoindre (multijugador, anadido del port): al irse al planeta de otro jugador la nave sale, al despegar de alli, al sector de
	 * su galaxia y fuera de cualquier sistema (joinSectorPos: el sistema del otro no esta en su mapa), y solo sigue donde estaba si
	 * ya estaba en el sector. Lo hace el juego al irse (GalaxyApp.staffJoin) y el servidor igual, sin mensaje (ServerWorlds.staffJoin)
	 */
	public static function joinSector( uni : SaveData.UniInfo ) {
		var pos = joinSectorPos(uni);
		if( uni.pos == null || uni.pos.length < 3 || uni.pos[0] != 0 ) uni.ship = null;
		uni.pos = pos;
	}

	/**
	 * Rejoindre: donde sale la nave al despegar del planeta del otro, en el sector de su galaxia y fuera de cualquier sistema: donde
	 * estaba en el sector, o junto al sistema en el que estaba; si no (en el de otro jugador), junto al de su planeta principal
	 */
	static function joinSectorPos( uni : SaveData.UniInfo ) : Array<Int> {
		var pos = uni.pos;
		if( pos != null && pos.length >= 3 && pos[0] == 0 ) return [0, pos[1], pos[2]];
		var d = make(uni.seed, uni.start, null, null, null, uni.gone, Sectors.current(uni));
		var s : ExpSystem = null;
		if( pos != null && pos.length >= 2 ) {
			if( pos[0] == 1 ) s = system(d, pos[1]);
			else if( pos[0] == 2 ) {
				var f = planet(d, pos[1]);
				// una cometa: su id lleva el de su sistema (Comets.idOf)
				s = f != null ? f.s : system(d, Std.int(pos[1] / 10));
			}
		}
		if( s == null && uni.main != null ) {
			var f = planet(d, uni.main);
			if( f != null ) s = f.s;
		}
		return s == null ? [0, 30, 30] : [0, s.x, s.y];
	}

	/** el planeta id y su sistema (null si no esta en el sector) */
	public static function planet( d : ExpInfos, id : Int ) : { p : ExpPlanet, s : ExpSystem } {
		for( s in d.systems )
			for( p in s.planets )
				if( p.id == id ) return { p : p, s : s };
		return null;
	}

	/**
	 * Anadido del port (Licenses): el sistema oldId desaparece porque se abandonaron todos sus planetas y aparece el newId, con
	 * planetas nuevos, a entre 3 y 5 casillas, en un sitio del sector a 3 o mas de los demas sistemas (si no hay ninguno, en
	 * el mismo). Devuelve el nuevo, o null si oldId no estaba.
	 */
	public static function replaceSystem( d : ExpInfos, oldId : Int, newId : Int, ?names : StarNames ) : ExpSystem {
		var old = system(d, oldId);
		if( old == null ) return null;
		d.systems.remove(old);
		var free = [];
		for( dy in -5...6 )
			for( dx in -5...6 ) {
				var x = old.x + dx, y = old.y + dy, dd = dx * dx + dy * dy;
				if( dd < 9 || dd > 25 || x < 2 || y < 2 || x > d.sector.width - 3 || y > d.sector.height - 3 ) continue;
				// ni en un pasaje, ni con su nombre encima
				if( Sectors.nearGate(d.sector.id, x, y) ) continue;
				if( !Lambda.exists(d.systems, function(o) return (o.x - x) * (o.x - x) + (o.y - y) * (o.y - y) < 9) ) free.push({ x : x, y : y });
			}
		var at = free.length > 0 ? free[new mt.Rand(d.sector.seed + Sectors.local(newId) * 97).random(free.length)] : { x : old.x, y : old.y };
		var s = generateSystem(newId, d.sector.seed + Sectors.local(newId), names != null ? names : ExpOffline.names(d.sector.galaxy, d.sector.id));
		s.x = at.x;
		s.y = at.y;
		d.systems.push(s);
		return s;
	}
}
