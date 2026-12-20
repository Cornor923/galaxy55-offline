import PlayerCatalog.L3;
import PlayerStats.PlanetEntry;

/**
 * El perfil de un jugador tal como lo da GET /api/profile/<cuenta de Eternaltwin> (ProfileHttp, anadido del port): sus cifras por
 * grupo (las que no son 0), sus paliers alcanzados y sus puntos, y los planetas que tiene hoy; para un operador (staff), las
 * cifras de cada tipo de anomalia y las distinciones con sus notas (en la pagina publica solo cuentan, como cifras). Aqui, sin
 * nada de Node: lo prueba NetTest.
 */
@:access(Lang)
class PlayerProfile {

	/** codigos de idioma en el orden de Lang (Lang.cur) */
	static var CODES = ["es", "en", "fr"];

	/** indice de Lang de un codigo (fr si no se conoce) */
	public static function langIndex( code : String ) : Int {
		var i = CODES.indexOf(code);
		return i < 0 ? 2 : i;
	}

	static function nameIn( e : PlanetEntry, lang : Int, cache : Map<Int, StarNames> ) : String {
		if( e.s < 0 ) return "?";
		var saved = Lang.cur;
		Lang.cur = lang;
		var names = cache == null ? null : cache.get(e.s);
		if( names == null ) {
			names = new StarNames(e.s);
			if( cache != null ) cache.set(e.s, names);
		}
		var sys = Std.int(e.p / 10);
		var out = try e.c == true ? Lang.t("exp.comet") + " " + names.star(sys) : names.planet(sys, e.p % 10) catch( x : Dynamic ) "?";
		Lang.cur = saved;
		return out;
	}

	/** nombre del planeta (o la cometa) de una entrada del diario en los tres idiomas: StarNames, como el mapa */
	public static function planetName( e : PlanetEntry, ?cache : Map<Int, StarNames> ) : L3 {
		return { fr : nameIn(e, 2, cache), en : nameIn(e, 1, cache), es : nameIn(e, 0, cache) };
	}

	static function pick( t : L3, lang : Int ) : String return lang == 0 ? t.es : lang == 1 ? t.en : t.fr;

	/** ms enteros (en coma flotante: no caben en un Int) o null */
	static inline function ms( t : Float ) : Null<Float> return t > 0 ? Math.ffloor(t) : null;

	/**
	 * El perfil del jugador uid (cuenta de Eternaltwin etwinId); staff: lo pide un operador (las cifras de cada anomalia); self: lo
	 * pide el mismo jugador, el unico que ve su ultima conexion y si esta en linea (sin lista de amigos; a los demas, ni las claves);
	 * lang: fr, en o es, el idioma de los nombres de los planetas. null si no tiene estadisticas (sin cuenta de Eternaltwin)
	 */
	public static function build( server : GameServer, uid : String, etwinId : String, staff : Bool, self : Bool, lang : String ) : Dynamic {
		var ps = server.pstats;
		var d = ps.get(uid);
		if( d == null ) return null;
		var li = langIndex(lang);
		var row = server.db.getPlayer(uid);
		var values = ps.values(uid);
		var goals = ps.goalsOf(uid);
		var groups = [];
		for( gr in PlayerCatalog.groupList() ) {
			var stats = [];
			for( st in PlayerCatalog.stats() ) {
				if( st.group != gr.key || st.staff == true || !values.exists(st.key) ) continue;
				stats.push({ key : st.key, name : st.name, desc : st.desc, icon : st.icon, value : values.get(st.key) });
			}
			if( stats.length > 0 ) groups.push({ key : gr.key, name : gr.name, stats : stats });
		}
		var unlocked = [];
		var order = 0, points = 0.;
		for( st in PlayerCatalog.stats() ) for( g in st.goals ) {
			var k = st.key + "|" + g.score;
			order++;
			if( !goals.exists(k) ) continue;
			points += g.points;
			// title null: solo un icono; titleF: en femenino; form: prefix o suffix (delante o detras del nombre)
			var v : Dynamic = { stat : st.key, score : g.score, title : g.title, titleF : g.titleF,
				description : PlayerCatalog.goalDescription(st, g.score), icon : g.icon, rarity : st.rarity, points : g.points, at : ms(goals.get(k)) };
			if( g.form != null ) v.form = g.form;
			unlocked.push({ o : order, at : goals.get(k), v : v });
		}
		// los mas nuevos primero; los del pasado (sin fecha) al final, en el orden del catalogo
		unlocked.sort(function( a, b ) {
			if( a.at != b.at ) return a.at > b.at ? -1 : 1;
			return a.o - b.o;
		});
		// sus planetas de hoy, los mas nuevos primero (los de fecha desconocida al final)
		var cache = new Map<Int, StarNames>(), sectors = new Map<String, Int>();
		var owned = ps.ownedPlanets(uid);
		owned.sort(function( a, b ) {
			var ta = a.at == null ? -1. : a.at, tb = b.at == null ? -1. : b.at;
			if( ta != tb ) return ta > tb ? -1 : 1;
			return Reflect.compare(a.row.gkey, b.row.gkey);
		});
		var planets = [];
		for( x in owned ) {
			var r = x.row;
			if( !sectors.exists(r.galaxy) ) sectors.set(r.galaxy, server.worlds.sectorSeed(r.galaxy));
			var e : PlanetEntry = { g : r.gkey, b : r.biome, o : r.owner, t : x.at, s : sectors.get(r.galaxy), p : r.pid };
			planets.push({ name : pick(planetName(e, cache), li), biome : PlayerCatalog.biomeKey(r.biome), type : PlayerCatalog.biomeName(r.biome),
				at : x.at == null ? null : ms(x.at) });
		}
		var out : Dynamic = {
			user : { id : etwinId, name : nameOf(server, uid) },
			since : row == null ? null : ms(row.created * 1000),
			groups : groups,
			points : points,
			goals : [for( u in unlocked ) u.v],
			planets : planets,
			staff : staff,
		};
		if( self ) {
			var online = Lambda.exists(server.playing(), s -> s.uid == uid);
			out.last = online ? ms(ps.now()) : row == null ? null : ms(row.last * 1000);
			out.online = online;
		}
		if( staff ) {
			out.manual = manualList(server, uid);
			var anomalies = [];
			for( a in KubData.get().anomalies ) {
				var k = PlayerCatalog.ANOMALY + a.id;
				if( !values.exists(k) ) continue;
				anomalies.push({ id : a.id, name : { fr : a.names[2], en : a.names[1], es : a.names[0] }, value : values.get(k),
					first : d.af.exists(a.id) ? ms(d.af.get(a.id)) : null });
			}
			out.anomalies = anomalies;
		}
		return out;
	}

	/** las distinciones tal como las ve la pagina (POST, DELETE /manual) */
	public static function manualList( server : GameServer, uid : String ) : Array<Dynamic> {
		var l = server.pstats.manual(uid);
		return l == null ? [] : [for( m in l ) ({ n : m.n, kind : m.k, note : m.note, at : ms(m.t) } : Dynamic)];
	}

	static function nameOf( server : GameServer, uid : String ) : String {
		var n = server.db.displayOf(uid);
		return n == null ? "?" : n;
	}
}
