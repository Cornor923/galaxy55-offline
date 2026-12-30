import SaveData.SaveInfo;
import SaveData.UniInfo;
import ExpData;

/** lo que falta para abrir el pasaje al sector Beta (Sectors.progress): tipos de planeta del sector Alpha y de anomalias descubiertos */
typedef GateProgress = {
	var biomes : Int;
	var biomesMax : Int;
	var anomalies : Int;
	var anomaliesMax : Int;
	/** la etapa de la historia que lo abre (Sectors.storyDone) */
	var story : Bool;
}

/**
 * Los sectores del mapa (anadido del port): Alpha (0), donde empieza la partida, con los planetas de base; Beta (1), con ellos y los
 * nuevos (ExpOffline.SECTOR_BIOMES). Los dos salen de la semilla de la galaxia. Se pasa de uno a otro por el pasaje, un agujero en el
 * mismo sitio de los dos mapas (GATE_X, GATE_Y; ExpInfos.holes, los "holes" del protocolo original).
 * - Los numeros de sistema dicen el sector: IDS por sector (Alpha 0..299, Beta 300..599, el sitio de Ceta desde 600), por debajo de
 *   los de otros jugadores (ExpOffline.FOREIGN). Los planetas y cometas (sistema * 10 + orbita), las licencias, los abandonados y los
 *   desaparecidos no cambian de forma: su numero basta.
 * - UniInfo.sector: donde esta la nave (sin el, en Alpha: las partidas de antes).
 * - El pasaje se abre con isOpen, el unico sitio que lo decide (el mapa, las licencias, las mejoras y el servidor lo preguntan).
 */
class Sectors {

	public static inline var ALPHA = 0;
	public static inline var BETA = 1;
	public static inline var COUNT = 2;
	/** numeros de sistema de cada sector: los del principio (ExpOffline.SYSTEMS) y los que sustituyen a los desaparecidos */
	public static inline var IDS = 300;
	/**
	 * casilla del pasaje, la misma en los dos sectores: arriba, a la derecha de los sistemas de otros jugadores (ExpOffline.foreignSpot:
	 * x de 4 a 24) y por encima de los del jugador (y desde 25)
	 */
	public static inline var GATE_X = 36;
	public static inline var GATE_Y = 5;
	/** ningun sistema que sustituye a otro sale a menos de tantas casillas del pasaje */
	public static inline var GATE_FREE = 5;
	/** a cuantas casillas del pasaje se puede cruzar (el servidor: la nave se para al lado, y el dibujo no esta justo en la casilla) */
	public static inline var GATE_REACH = 3.;
	/** tipos de anomalias que hay que haber descubierto para abrirlo */
	public static inline var ANOMALIES = 10;

	// ---------------------------------------------------------------- numeros

	/** el sector del sistema id; los de otros jugadores (desde ExpOffline.FOREIGN), en ninguno: 0 */
	public static inline function ofSystem( id : Int ) : Int return id >= IDS && id < COUNT * IDS ? Std.int(id / IDS) : ALPHA;

	/** el sector del planeta (o la cometa) id de una galaxia */
	public static inline function ofPlanet( id : Int ) : Int return ofSystem(Std.int(id / 10));

	/** el primer numero de sistema de un sector */
	public static inline function first( sector : Int ) : Int return sector * IDS;

	/** el orden de un sistema en su sector (0, 1, 2...): su nombre y su sitio */
	public static inline function local( id : Int ) : Int return id - first(ofSystem(id));

	/** los sistemas desaparecidos de un sector (UniInfo.gone los lleva todos juntos), en orden */
	public static function gone( list : Array<Int>, sector : Int ) : Array<Int> return list == null ? [] : [for( id in list ) if( ofSystem(id) == sector ) id];

	/** cuantos de esos planetas son de ese sector */
	public static function count( planets : Array<Int>, sector : Int ) : Int {
		var n = 0;
		if( planets != null ) for( id in planets ) if( ofPlanet(id) == sector ) n++;
		return n;
	}

	/** semilla de un sector: la de la galaxia (ya normalizada, ExpOffline.make) en Alpha; en Beta, otra que sale de ella, lejos */
	public static function seedOf( seed : Int, sector : Int ) : Int {
		if( sector == ALPHA ) return seed;
		var s = 1 + (gen.Rng.hash(seed, "sector" + sector) & 0x3FFFFFFF) % 999998;
		// las semillas de los sistemas y los planetas son las siguientes a la del sector: que no caigan en las de Alpha
		return Math.abs(s - seed) < 2000 ? 1 + (s + 500000) % 999998 : s;
	}

	// ---------------------------------------------------------------- la nave

	/** el sector donde esta la nave */
	public static inline function current( uni : UniInfo ) : Int return uni != null && uni.sector == BETA ? BETA : ALPHA;

	/** el sector al que lleva el pasaje desde uno */
	public static inline function through( sector : Int ) : Int return sector == ALPHA ? BETA : ALPHA;

	/** la nave de la partida (en el sector, no en un sistema) esta junto al pasaje */
	public static function atGate( uni : UniInfo ) : Bool {
		if( uni == null || uni.pos == null || uni.pos.length < 3 || uni.pos[0] != 0 ) return false;
		var cell = ExpOffline.CELL, x = uni.pos[1] + 0.5, y = uni.pos[2] + 0.5;
		if( uni.ship != null ) {
			if( uni.ship.sys != null ) return false;
			x = uni.ship.x / cell;
			y = uni.ship.y / cell;
		}
		var dx = x - GATE_X - 0.5, dy = y - GATE_Y - 0.5;
		return dx * dx + dy * dy <= GATE_REACH * GATE_REACH;
	}

	/**
	 * Cruzar el pasaje: la nave pasa al otro sector, junto al suyo. false si no se puede (cerrado o en el tutorial); que la nave este al
	 * lado lo mira quien llama (atGate). Una vez cruzado, queda abierto para siempre (UniInfo.passage). El robot se queda en Alpha
	 */
	public static function cross( info : SaveInfo ) : Bool {
		var uni = info.uni;
		if( uni == null || info.tuto != null ) return false;
		var to = through(current(uni));
		if( !isOpen(info, to) ) return false;
		moveTo(uni, to);
		return true;
	}

	/** la nave queda junto al pasaje del sector to (cross; en multijugador, el juego con lo que dice el servidor) */
	public static function moveTo( uni : UniInfo, to : Int ) {
		uni.sector = to == ALPHA ? null : to;
		uni.passage = true;
		uni.pos = [0, GATE_X, GATE_Y];
		uni.ship = null;
	}

	// ---------------------------------------------------------------- apertura

	/**
	 * se puede ir a ese sector: Alpha siempre; Beta, en una partida creativa, con el pasaje ya cruzado o con todo lo de progress.
	 * Es lo unico que decide: la mision que lo abra (la historia de la ESCorp) se enchufa en storyDone
	 */
	public static function isOpen( info : SaveInfo, sector : Int ) : Bool {
		if( sector == ALPHA ) return true;
		if( info == null || info.uni == null || sector >= COUNT ) return false;
		if( info.creative == true || info.uni.passage == true ) return true;
		if( info.tuto != null ) return false;
		var p = progress(info);
		return p.story && p.anomalies >= p.anomaliesMax && p.biomes >= p.biomesMax;
	}

	/** la etapa de la historia que abre el pasaje. Aun no hay misiones: hecha. Aqui ira la de la ESCorp */
	static function storyDone( info : SaveInfo ) : Bool return true;

	/**
	 * lo que lleva descubierto la partida para abrir el pasaje, segun su Base de datos ESCorp (Kubindex, que en multijugador lleva el
	 * servidor): cada tipo de planeta de base que hay en su sector Alpha (a una de cada 30 galaxias le falta alguno, casi siempre el
	 * Bosque acido: ese no se pide) y ANOMALIES tipos de anomalias, sin las de los eventos del calendario
	 */
	public static function progress( info : SaveInfo ) : GateProgress {
		var uni = info.uni, there = new Map<String, Bool>();
		for( s in ExpOffline.make(uni.seed, uni.start, null, null, null, uni.gone).systems )
			for( p in s.planets ) there.set(p.biome, true);
		var biomes = [for( b in ExpOffline.baseBiomes() ) if( there.exists(b) ) b];
		var known = 0, anomalies = 0;
		for( b in biomes ) if( Kubindex.biomeKnown(info, b) ) known++;
		for( a in KubData.get().anomalies ) if( a.event == null && Kubindex.anomalyKnown(info, a.id) ) anomalies++;
		return { biomes : known, biomesMax : biomes.length, anomalies : anomalies < ANOMALIES ? anomalies : ANOMALIES, anomaliesMax : ANOMALIES,
			story : storyDone(info) };
	}
}
