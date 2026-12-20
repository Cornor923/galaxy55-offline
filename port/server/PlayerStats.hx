import Common;
import Msg;
import haxe.DynamicAccess;
import GameServer.Session;
import ServerStats.StatFind;
import PlayerCatalog.L3;

/** un planeta (o una cometa) del diario de un jugador: la primera vez que entro en el */
typedef PlanetEntry = {
	/** gkey de la base (las cometas, uid:c<sistema>:<franja>, como las de ServerWorlds.cometLand) */
	var g : String;
	var b : String;
	/** uid del propietario al entrar */
	var o : String;
	/** de la galaxia de otro jugador */
	@:optional var f : Bool;
	@:optional var c : Bool;
	/** ms; null: del pasado importado, sin fecha */
	var t : Null<Float>;
	/** semilla del sector (StarNames, -1 si no se sabe) y numero del planeta en su galaxia: el nombre se rehace con ellos */
	var s : Int;
	var p : Int;
};

/** una distincion dada por un operador: su numero, tipo (block, planet, idea), la nota, cuando (ms) y quien (uid) */
typedef ManualEntry = { n : Int, k : String, note : String, t : Float, by : String };

/** lo que se guarda de un jugador (meta "pstats:<uid>", en JSON) */
typedef PlayerData = {
	/** su cuenta de Eternaltwin */
	var e : String;
	/** el pasado ya importado (importPast) */
	var imp : Bool;
	/** contadores (claves del catalogo; las que empiezan por _ son internas) */
	var s : DynamicAccess<Float>;
	/** paliers alcanzados: "estadistica|valor" -> ms (0: alcanzado con el pasado importado, sin fecha) */
	var goals : DynamicAccess<Float>;
	var j : Array<PlanetEntry>;
	var m : Array<ManualEntry>;
	/** numero de la siguiente distincion */
	var mn : Int;
	/** tipos de anomalia conocidos (kubindex.json) y la primera vez de cada uno (ms) */
	var at : Array<String>;
	var af : DynamicAccess<Float>;
	/** el ultimo dia de juego (fecha del servidor) */
	var d : String;
	/** exploradores cruzados y los que han entrado en uno de sus planetas (uid) */
	var met : Array<String>;
	var vis : Array<String>;
	/** ya mandado a Eternaltwin (el primer envio va con silent: el pasado no se anuncia) */
	var sent : Bool;
	/** los planetas que otros le han cedido (CTransfer): gkey -> ms (su perfil: desde cuando los tiene) */
	var got : DynamicAccess<Float>;
};

/**
 * Estadisticas de cada jugador (anadido del port) para su perfil (/profil, /user/<id>: PlayerProfile) y para Eternaltwin
 * (ActivitySync): solo en el servidor (el juego solo no pasa por aqui), solo los jugadores con cuenta de Eternaltwin, nunca en
 * creativo ni en el planeta del tutorial (counted). Todo va en meta ("pstats:<uid>", ninguna tabla nueva, nada en la partida, que
 * se reescribe entera) y se guarda junto cada minuto como ServerStats.
 * - Contadores: los llaman los sitios donde pasa cada cosa (ServerWorlds, ServerItems, ServerShip, ServerEcon, ServerGifts,
 *   ServerMap, GameServer). Las cifras del catalogo (PlayerCatalog) salen de ellos, del diario y de las distinciones (values).
 * - Diario de los planetas: la primera entrada en cada uno, con la fecha; el nombre no se guarda (StarNames).
 * - El pasado (importPast, una vez por jugador): lo que el servidor ya sabe (Base de datos ESCorp de su partida, finds:<uid>,
 *   uni.traveled), sin fechas salvo los descubrimientos de anomalias.
 * - Distinciones de los operadores (made_blocks, made_planets, ideas, bugs): addManual, removeManual.
 * - Cada palier alcanzado se apunta con su fecha (para el perfil; Eternaltwin lleva los suyos).
 */
@:access(ServerStats)
class PlayerStats {

	static inline var FLUSH = 60.;
	/** cada cuanto se suma el tiempo de juego y se miran las cifras de la Base de datos ESCorp de los conectados (s) */
	static inline var PLAY_EVERY = 10.;
	/** cuenta como jugando quien ha hecho algo en los ultimos (s) (ServerIdle) */
	static inline var ACTIVE = 300.;
	/** una muerte por jugador cada (s) como mucho: el juego la dice (CDied, CDeath) */
	static inline var DEATH_GAP = 3.;
	/** exploradores cruzados y visitantes apuntados como mucho */
	static inline var SET_MAX = 5000;
	public static inline var NOTE_MAX = 120;

	var server : GameServer;
	var db : ServerDb;
	var data = new Map<String, PlayerData>();
	/** uid -> cuenta de Eternaltwin */
	var etwin : Map<String, String>;
	var dirty = new Map<String, Bool>();
	var flushIn = FLUSH;
	var playIn = PLAY_EVERY;
	var deathAt = new Map<String, Float>();
	/** los que han cambiado desde la ultima vez que se pidio (takeChanged: Eternaltwin) */
	var changed = new Map<String, Bool>();
	/** la primera entrada de cada anomalia (gkey|i -> s), para las primeras del pasado; null hasta que se pide */
	var firstOf : Map<String, Float>;
	/** la hora en ms enteros (NetTest pone una falsa) */
	public var now : Void -> Float = () -> Math.ffloor(Sys.time() * 1000);
	/** Eternaltwin no conoce a estos jugadores (UnknownUser): nada hasta que vuelvan a entrar (login) */
	public var activityIgnored = new Map<String, Bool>();
	/**
	 * una anomalia muy rara (RareFind) en la que nadie habia entrado: uid, su id (kubindex.json), la clave de la anomalia (gkey y su
	 * numero) y el nombre del planeta en los tres idiomas (ActivitySync: la noticia del nexus)
	 */
	public var onRareFind : String -> String -> String -> L3 -> Void;

	public function new( server : GameServer, db : ServerDb ) {
		this.server = server;
		this.db = db;
		etwin = db.identitiesOf("etwin");
	}

	// ---------------------------------------------------------------- datos

	/** la cuenta de Eternaltwin del jugador uid (null: sin cuenta, nunca cuenta) */
	public inline function etwinOf( uid : String ) : Null<String> return etwin.get(uid);

	/** los jugadores con cuenta de Eternaltwin */
	public function players() : Array<String> return [for( u in etwin.keys() ) u];

	/** sus datos (se leen la primera vez, con su pasado si aun no se habia importado); null sin cuenta de Eternaltwin */
	public function get( uid : String ) : Null<PlayerData> {
		var d = data.get(uid);
		if( d != null ) return d;
		var e = etwin.get(uid);
		if( e == null ) return null;
		var v = db.meta("pstats:" + uid);
		var o : Dynamic = v == null || v == "" ? null : try haxe.Json.parse(v) catch( x : Dynamic ) null;
		d = {
			e : e,
			imp : o != null && o.imp == true,
			s : o != null && o.s != null ? o.s : {},
			goals : o != null && o.goals != null ? o.goals : {},
			j : o != null && o.j != null ? o.j : [],
			m : o != null && o.m != null ? o.m : [],
			mn : o != null && o.mn != null ? Std.int(o.mn) : 0,
			at : o != null && o.at != null ? o.at : [],
			af : o != null && o.af != null ? o.af : {},
			d : o != null && o.d != null ? o.d : "",
			met : o != null && o.met != null ? o.met : [],
			vis : o != null && o.vis != null ? o.vis : [],
			sent : o != null && o.sent == true,
			got : o != null && o.got != null ? o.got : {},
		};
		d.e = e;
		data.set(uid, d);
		if( !d.imp ) {
			try importPast(uid, d) catch( x : Dynamic ) server.files.log("server error [importing the statistics of " + uid + "]: " + x);
			d.imp = true;
			checkGoals(uid, d, true);
			touch(uid);
		}
		return d;
	}

	inline function touch( uid : String ) {
		dirty.set(uid, true);
		changed.set(uid, true);
	}

	/** s cuenta: cuenta de Eternaltwin, ni en creativo ni en el tutorial */
	public function counted( s : Session ) : Bool {
		return s != null && s.uid != null && etwin.exists(s.uid) && !s.creative && s.record != null && s.record.tuto == null;
	}

	function add( s : Session, k : String, n : Float = 1 ) {
		if( !(n > 0) || !Math.isFinite(n) || !counted(s) ) return;
		addTo(s.uid, k, n);
	}

	function addTo( uid : String, k : String, n : Float ) {
		var d = get(uid);
		if( d == null ) return;
		d.s.set(k, (d.s.exists(k) ? d.s.get(k) : 0) + n);
		touch(uid);
	}

	/** una cifra que se toma tal cual (la galeria de kubes, la Base de datos ESCorp) */
	public function setGauge( uid : String, k : String, v : Float ) {
		var d = get(uid);
		if( d == null ) return;
		var old = d.s.exists(k) ? d.s.get(k) : 0.;
		if( old == v ) return;
		if( v > 0 ) d.s.set(k, v) else d.s.remove(k);
		touch(uid);
	}

	// ---------------------------------------------------------------- cifras

	/** semilla del sector de la galaxia de semilla seed (ExpOffline.make: la de StarNames) */
	public static inline function sector( seed : Int ) : Int return 1 + Std.int(Math.abs(seed)) % 999998;

	/** todas sus cifras (las del catalogo y las de cada anomalia), las que no son 0; null sin cuenta */
	public function values( uid : String ) : Null<Map<String, Int>> {
		var d = get(uid);
		return d == null ? null : valuesOf(d);
	}

	static function valuesOf( d : PlayerData ) : Map<String, Int> {
		var out = new Map<String, Int>();
		inline function put( k : String, v : Float ) {
			var n = Math.isFinite(v) ? Math.floor(v) : 0;
			if( n > 0 ) out.set(k, n);
		}
		for( k => v in d.s ) if( k.charAt(0) != "_" ) put(k, v);
		inline function raw( k : String ) return d.s.exists(k) ? d.s.get(k) : 0.;
		put("hours", raw("_play_s") / 3600);
		put("light_years", raw("_ship_px") / 100);
		var planets = 0, comets = 0, foreign = 0;
		var types = new Map<String, Bool>(), perType = new Map<String, Int>();
		for( e in d.j ) {
			if( e.c == true ) { comets++; continue; }
			types.set(e.b, true);
			if( e.f == true ) { foreign++; continue; }
			planets++;
			var k = PlayerCatalog.PLANET_TYPE + PlayerCatalog.biomeKey(e.b);
			perType.set(k, (perType.exists(k) ? perType.get(k) : 0) + 1);
		}
		put("planets", planets);
		put("comets", comets);
		put("foreign_planets", foreign);
		put("planet_types", Lambda.count(types));
		for( k => n in perType ) put(k, n);
		put("anomaly_types", d.at.length);
		put("explorers_met", d.met.length);
		put("visitors", d.vis.length);
		for( kind => key in PlayerCatalog.MANUAL ) put(key, Lambda.count(d.m, m -> m.k == kind));
		return out;
	}

	/** lo que se ensena a todos y va a Eternaltwin: las del catalogo, mas de 0 */
	public function publicValues( uid : String ) : Null<Map<String, Int>> {
		var v = values(uid);
		if( v == null ) return null;
		return [for( k => n in v ) if( PlayerCatalog.isPublic(k) && PlayerCatalog.get(k) != null ) k => n];
	}

	/** los paliers alcanzados con su fecha (ms, 0: sin fecha); los que ya no lo estan se quitan. imported: del pasado, sin fecha */
	function checkGoals( uid : String, d : PlayerData, imported = false ) {
		var v = valuesOf(d), t = now(), upd = false;
		for( st in PlayerCatalog.stats() ) {
			var n = v.exists(st.key) ? v.get(st.key) : 0;
			for( g in st.goals ) {
				var k = st.key + "|" + g.score;
				if( n >= g.score ) {
					if( !d.goals.exists(k) ) {
						d.goals.set(k, imported ? 0 : t);
						upd = true;
					}
				} else if( d.goals.exists(k) ) {
					d.goals.remove(k);
					upd = true;
				}
			}
		}
		if( upd ) dirty.set(uid, true);
	}

	/** sus paliers alcanzados, al dia */
	public function goalsOf( uid : String ) : Null<DynamicAccess<Float>> {
		var d = get(uid);
		if( d == null ) return null;
		checkGoals(uid, d);
		return d.goals;
	}

	/** los que han cambiado desde la ultima vez (ActivitySync, cada minuto) */
	public function takeChanged() : Array<String> {
		var l = [for( u in changed.keys() ) u];
		changed = new Map();
		return l;
	}

	public function wasSent( uid : String ) : Bool {
		var d = get(uid);
		return d != null && d.sent;
	}

	public function markSent( uid : String ) {
		var d = get(uid);
		if( d == null || d.sent ) return;
		d.sent = true;
		dirty.set(uid, true);
	}

	/** uid recibe el planeta gkey de otro jugador (CTransfer): la fecha, para su perfil */
	public function gotPlanet( uid : String, gkey : String ) {
		var d = get(uid);
		if( d == null ) return;
		d.got.set(gkey, now());
		dirty.set(uid, true);
	}

	/**
	 * los planetas que tiene hoy (sin las cometas) y desde cuando (ms): el dia que se lo cedieron, si no su primera entrada si ya
	 * era suyo (el que se da de alta al llegar); null si no se sabe (el pasado importado)
	 */
	public function ownedPlanets( uid : String ) : Array<{ row : ServerDb.PlanetRow, at : Null<Float> }> {
		var d = get(uid);
		if( d == null ) return [];
		var out = [];
		for( row in db.allPlanets() ) {
			if( row.owner != uid || CometRules.isComet(row.biome) ) continue;
			var t : Null<Float> = d.got.exists(row.gkey) ? d.got.get(row.gkey) : null;
			if( t == null ) {
				var e = Lambda.find(d.j, x -> x.g == row.gkey && x.o == uid);
				if( e != null ) t = e.t;
			}
			out.push({ row : row, at : t != null && t > 0 ? t : null });
		}
		return out;
	}

	// ---------------------------------------------------------------- el pasado

	/**
	 * Lo que el servidor ya sabe del jugador, una sola vez: su Base de datos ESCorp (planetas y cometas sin fecha, anomalias, kubes
	 * recuperados y vistos, puestos y rotos, recetas), sus descubrimientos de anomalias (finds:<uid>, con fecha) y lo recorrido en el
	 * mapa (uni.traveled). Lo demas empieza en 0
	 */
	function importPast( uid : String, d : PlayerData ) {
		var info : SaveData.SaveInfo = null;
		for( p in server.playing() ) if( p.uid == uid && p.record != null ) info = p.record;
		if( info == null ) {
			var row = db.getPlayer(uid);
			if( row != null && row.record != "" ) info = try SaveData.parse(haxe.Json.parse(row.record), uid) catch( e : Dynamic ) null;
		}
		var k = info == null ? null : info.kub;
		var uni = info == null ? null : info.uni;
		var own = uni == null ? -1 : sector(uni.seed);
		if( k != null ) {
			var visit = uni != null && uni.visit != null ? db.getPlanet(uni.visit) : null;
			var rows : Array<ServerDb.PlanetRow> = null;
			for( kp in k.planets ) {
				// el del tutorial aun en curso: entra al acabarlo (tutorialOver)
				if( info.tuto != null && kp.id == TutoSetup.PLANET ) continue;
				var row = db.getPlanet(uid + ":" + kp.id);
				var foreign = false;
				if( row == null ) {
					// uno de otro jugador (la Base no guarda de que galaxia): el que visita ahora o el unico con ese numero y bioma
					if( visit != null && visit.pid == kp.id && visit.biome == kp.b ) row = visit;
					else {
						if( rows == null ) rows = db.allPlanets();
						var c = [for( r in rows ) if( r.galaxy != uid && r.pid == kp.id && r.biome == kp.b && !CometRules.isComet(r.biome) ) r];
						if( c.length == 1 ) row = c[0];
					}
					foreign = row != null;
				}
				if( row == null ) continue;
				if( Lambda.exists(d.j, e -> e.g == row.gkey) ) continue;
				d.j.push({ g : row.gkey, b : row.biome, o : row.owner, f : foreign ? true : null, t : null,
					s : foreign ? server.worlds.sectorSeed(row.galaxy) : own, p : row.pid });
			}
			for( c in k.comets ) {
				var g = uid + ":c" + c.sys + ":" + c.slot;
				if( !Lambda.exists(d.j, e -> e.g == g) ) d.j.push({ g : g, b : c.b, o : uid, c : true, t : null, s : own, p : Comets.idOf(c.sys) });
			}
			for( a in k.anomalies ) if( d.at.indexOf(a) < 0 ) d.at.push(a);
			d.s.set("kubes_found", k.got.length);
			var placed = 0, broken = 0;
			for( st in k.stats ) {
				placed += st.p;
				broken += st.b;
			}
			d.s.set("blocks_placed", placed);
			d.s.set("blocks_broken", broken);
			var crafts = 0;
			for( c in k.crafts ) crafts += c.n;
			d.s.set("crafts", crafts);
			d.s.set("recipes", k.crafts.length);
		}
		if( uni != null && uni.traveled != null && uni.traveled > 0 ) d.s.set("_ship_px", uni.traveled);
		// una partida sin tutorial (acabado o pasado)
		if( info != null && info.uni != null && info.tuto == null ) d.s.set("tutorial", 1);
		// los descubrimientos de anomalias (ServerStats): con fecha; primera = nadie habia entrado antes en ella
		var l = server.stats.finds.get(uid);
		if( l != null ) {
			if( firstOf == null ) {
				firstOf = new Map();
				for( fl in server.stats.finds ) for( f in fl ) {
					var key = f.gkey + "|" + f.i;
					if( !firstOf.exists(key) || f.t < firstOf.get(key) ) firstOf.set(key, f.t);
				}
			}
			for( f in l ) {
				var first = firstOf.get(f.gkey + "|" + f.i) == f.t;
				countFind(d, f.a, f.t * 1000, first);
			}
		}
		for( k => v in d.s ) if( !(v > 0) ) d.s.remove(k);
		// un jugador sin pasado (nuevo) no se apunta
		if( d.j.length > 0 || d.s.keys().length > 0 ) server.files.log("statistics of " + uid + " imported (" + d.j.length + " planets, " + (l == null ? 0 : l.length) + " anomalies)");
	}

	/** una anomalia mas (id de kubindex.json) descubierta a las t (ms); first: nadie habia entrado antes en ella */
	static function countFind( d : PlayerData, id : String, t : Float, first : Bool ) {
		inline function inc( k : String ) d.s.set(k, (d.s.exists(k) ? d.s.get(k) : 0) + 1);
		inc("anomalies");
		inc(PlayerCatalog.ANOMALY + id);
		if( d.at.indexOf(id) < 0 ) d.at.push(id);
		if( !d.af.exists(id) || t < d.af.get(id) ) d.af.set(id, t);
		if( first ) inc("first_finds");
		if( first && RareFind.isRare(id) ) inc("rare_first_finds");
		for( a in KubData.get().anomalies ) if( a.id == id && a.event != null ) inc("event_finds");
	}

	// ---------------------------------------------------------------- lo que pasa en el juego

	/** s entra en el servidor (despues de cargar su partida); acc: su cuenta de Eternaltwin (null por TCP) */
	public function login( s : Session, acc : Null<Transport.TransportAccount> ) {
		if( acc != null && etwin.get(s.uid) != acc.id ) etwin.set(s.uid, acc.id);
		activityIgnored.remove(s.uid);
		if( !counted(s) ) return;
		newDay(s.uid);
	}

	/** un dia de juego mas si es otro dia (del servidor) */
	function newDay( uid : String ) {
		var d = get(uid);
		if( d == null ) return;
		var day = ServerStats.dayKey(now() / 1000);
		if( d.d == day ) return;
		d.d = day;
		addTo(uid, "days", 1);
	}

	/**
	 * s entra en el planeta (o la cometa) row (ServerWorlds.enterRow, y el del tutorial al acabarlo); staff: con Rejoindre (no
	 * cuenta). En el diario la primera vez; cruza a los que estan alli; visita a su propietario
	 */
	public function entered( s : Session, row : ServerDb.PlanetRow, inst : PlanetInstance, staff : Bool ) {
		if( staff || !counted(s) ) return;
		var d = get(s.uid);
		if( !Lambda.exists(d.j, e -> e.g == row.gkey) ) {
			var comet = CometRules.isComet(row.biome);
			d.j.push({ g : row.gkey, b : row.biome, o : row.owner, f : !comet && row.galaxy != s.uid ? true : null, c : comet ? true : null,
				t : now(), s : server.worlds.sectorSeed(row.galaxy), p : row.pid });
			touch(s.uid);
		}
		if( !s.hidden ) for( o in inst.players ) if( o != s && !o.hidden && counted(o) ) {
			meet(s.uid, o.uid);
			meet(o.uid, s.uid);
		}
		if( row.owner != s.uid ) {
			var od = get(row.owner);
			if( od != null && od.vis.indexOf(s.uid) < 0 && od.vis.length < SET_MAX ) {
				od.vis.push(s.uid);
				touch(row.owner);
			}
		}
	}

	function meet( a : String, b : String ) {
		var d = get(a);
		if( d == null || d.met.indexOf(b) >= 0 || d.met.length >= SET_MAX ) return;
		d.met.push(b);
		touch(a);
	}

	public function broke( s : Session ) add(s, "blocks_broken");

	public function placed( s : Session ) add(s, "blocks_placed");

	/** lo andado (bloques) en un estado (CState) */
	public function walked( s : Session, dist : Float ) add(s, "walked", dist);

	/** lo recorrido en el mapa de estrellas (px, lo que ServerMap acepta) */
	public function traveled( s : Session, px : Float ) add(s, "_ship_px", px);

	/** un mensaje del chat ya mandado (CWorld, CPlanet, CPrivate): todos los canales juntos */
	public function talked( s : Session, chan : ChatChan ) add(s, "messages");

	/**
	 * el laser de s apunta al punto (hx, hy, hz) del mundo w (CState con FLaser): si toca la roca madre (indestructible: el juego
	 * no manda nada mas), la estadistica secreta "bedrock"
	 */
	public function laserAt( s : Session, w : WorldData, hx : Float, hy : Float, hz : Float ) {
		if( !counted(s) || !Math.isFinite(hx) || !Math.isFinite(hy) || !Math.isFinite(hz) ) return;
		var d = get(s.uid);
		if( d.s.exists("bedrock") ) return;
		// el punto esta en una cara: el bloque puede ser el de cualquier lado
		for( dx in [-0.01, 0.01] ) for( dy in [-0.01, 0.01] ) for( dz in [-0.01, 0.01] ) {
			var z = Math.floor(hz + dz);
			if( z < 0 || z >= WorldData.SHIP_Z ) continue;
			var x = Math.floor(hx + dx) % w.size, y = Math.floor(hy + dy) % w.size;
			if( x < 0 ) x += w.size;
			if( y < 0 ) y += w.size;
			var b = w.block(x, y, z);
			if( b != null && b.k == BBedrock ) {
				setGauge(s.uid, "bedrock", 1);
				return;
			}
		}
	}

	/**
	 * s entra por primera vez en una anomalia (ServerStats.check) del planeta row. La primera vez que alguien entra en una muy rara
	 * (RareFind): onRareFind
	 */
	public function found( s : Session, f : StatFind, row : ServerDb.PlanetRow ) {
		if( !counted(s) ) return;
		var d = get(s.uid);
		countFind(d, f.a, f.t * 1000, f.first == true);
		touch(s.uid);
		firstOf = null;
		if( f.first == true && RareFind.isRare(f.a) && onRareFind != null )
			onRareFind(s.uid, f.a, f.gkey + "." + f.i, PlayerProfile.planetName({ g : row.gkey, b : row.biome, o : row.owner, t : null,
				s : server.worlds.sectorSeed(row.galaxy), p : row.pid }));
	}

	function deathDue( s : Session ) : Bool {
		if( !counted(s) ) return false;
		var t = now(), last = deathAt.get(s.uid);
		if( last != null && t - last < DEATH_GAP * 1000 ) return false;
		deathAt.set(s.uid, t);
		return true;
	}

	/** s ha muerto de cause (CDied, el anti-triche) */
	public function died( s : Session, cause : DeathCause ) {
		if( !deathDue(s) ) return;
		add(s, "deaths");
		add(s, PlayerCatalog.DEATH + cause.name());
	}

	/** s vuelve a su nave a mano (Mayus+K: CDeath(true)) */
	public function backToShip( s : Session ) {
		if( deathDue(s) ) add(s, "ship_returns");
	}

	/** el sintetizador ha fabricado una receta para s (ServerShip.craft) */
	public function crafted( s : Session ) {
		add(s, "crafts");
		syncKub(s);
	}

	/** el laser de s ha gastado una carga c (ServerItems.mineCharge) */
	public function chargeUsed( s : Session, c : ChargeKind ) {
		switch( c ) {
		case CYellow: add(s, "charges_citronox");
		case CBlue: add(s, "charges_etherium");
		case CPink: add(s, "charges_pink");
		default:
		}
	}

	/** la hexalita (carga CBonus) del inventario de s */
	public static function hexalite( s : Session ) : Int {
		return s == null || s.record == null || s.record.inv == null ? 0 : EscorpUpgrades.hexalite(new Inv(s.record.inv));
	}

	/** la hexalita de s ha cambiado desde before (hexalite): lo de mas, obtenido; spent: lo de menos, gastado (mejoras) */
	public function hexaliteChanged( s : Session, before : Int, spent = false ) {
		var n = hexalite(s) - before;
		if( n > 0 ) add(s, "hexalite_got", n);
		else if( n < 0 && spent ) add(s, "hexalite_spent", -n);
	}

	public function upgraded( s : Session ) add(s, "upgrades");

	/** n articulos comprados (buy) o vendidos al robot */
	public function market( s : Session, buy : Bool, n : Int ) add(s, buy ? "market_bought" : "market_sold", n);

	public function giftClaimed( s : Session ) add(s, "gifts");

	/** las cifras de su Base de datos ESCorp: kubes recuperados y vistos, recetas distintas */
	public function syncKub( s : Session ) {
		if( !counted(s) || s.record.kub == null ) return;
		var k = s.record.kub;
		setGauge(s.uid, "kubes_found", k.got.length);
		setGauge(s.uid, "recipes", k.crafts.length);
	}

	// ---------------------------------------------------------------- distinciones de los operadores

	/** la lista de sus distinciones, de la mas nueva */
	public function manual( uid : String ) : Null<Array<ManualEntry>> {
		var d = get(uid);
		if( d == null ) return null;
		var l = d.m.copy();
		l.sort((a, b) -> b.n - a.n);
		return l;
	}

	/** una distincion mas (kind: block, planet, idea), dada por el operador by (uid o cuenta); null si no se puede */
	public function addManual( uid : String, kind : String, note : String, by : String ) : Null<ManualEntry> {
		var d = get(uid);
		if( d == null || !PlayerCatalog.MANUAL.exists(kind) ) return null;
		var e : ManualEntry = { n : d.mn++, k : kind, note : SafeText.clean(note == null ? "" : note, NOTE_MAX), t : now(), by : by };
		d.m.push(e);
		touch(uid);
		checkGoals(uid, d);
		server.files.log("distinction " + kind + " #" + e.n + " given to " + uid + " by " + by + (e.note != "" ? ": " + e.note : ""));
		// lo da un operador a mano: se guarda ya
		flush();
		return e;
	}

	/** quita la distincion n; false si no la tiene */
	public function removeManual( uid : String, n : Int, by : String ) : Bool {
		var d = get(uid);
		if( d == null ) return false;
		var e = Lambda.find(d.m, x -> x.n == n);
		if( e == null ) return false;
		d.m.remove(e);
		touch(uid);
		checkGoals(uid, d);
		server.files.log("distinction " + e.k + " #" + n + " of " + uid + " removed by " + by);
		flush();
		return true;
	}

	// ---------------------------------------------------------------- bucle y guardado

	/** cada vuelta del servidor: el tiempo de juego de los activos, la Base de datos ESCorp y, cada minuto, se guarda */
	public function tick( dt : Float ) {
		if( (playIn -= dt) <= 0 ) {
			var secs = PLAY_EVERY - playIn;
			playIn = PLAY_EVERY;
			var clock = server.idle.clock();
			for( s in server.playing() ) {
				if( !counted(s) ) continue;
				// fuera del tutorial (acabado o pasado): su picto G55
				setGauge(s.uid, "tutorial", 1);
				if( s.idle == null || clock - s.idle.at < ACTIVE ) {
					add(s, "_play_s", secs);
					newDay(s.uid);
				}
				syncKub(s);
			}
		}
		if( (flushIn -= dt) <= 0 ) flush();
	}

	public function flush() {
		flushIn = FLUSH;
		if( !dirty.keys().hasNext() ) return;
		var keys = [for( k in dirty.keys() ) k];
		for( uid in keys ) {
			var d = data.get(uid);
			if( d != null ) checkGoals(uid, d);
		}
		dirty = new Map();
		db.begin();
		for( uid in keys ) {
			var d = data.get(uid);
			if( d != null ) db.setMeta("pstats:" + uid, haxe.Json.stringify(d));
		}
		db.commit();
	}
}
