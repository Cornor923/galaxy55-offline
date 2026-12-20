import js.lib.Promise;
import js.node.buffer.Buffer;
import PlayerCatalog.L3;

/**
 * Eternaltwin Activity (anadido del port; docs/app/etwin-activity.md de Eternaltwin): las estadisticas de los jugadores
 * (PlayerStats) en su perfil de Eternaltwin, donde se ganan los paliers y sus titulos, y las anomalias muy raras en el nexus.
 * Con el client_id y el secreto de OAuth del servidor (Basic), sin nada que configurar en Eternaltwin. Sin ETERNALTWIN_URL,
 * client_id o secreto (servidores de prueba) o con GALAXY55_ACTIVITY=0, apagado.
 * - El catalogo (PlayerCatalog: estadisticas y paliers en fr-FR, en-US y es-SP) va al arrancar; mientras no se acepta, se vuelve
 *   a mandar cada CATALOG_RETRY_MS y no sale ninguna cifra.
 * - Cada minuto, las cifras (totales, solo las de mas de 0, nunca las de cada anomalia) de los jugadores que han cambiado, de
 *   BATCH en BATCH; el primer envio de cada uno va con silent (su pasado no se anuncia). Una vez al dia, todos (y al arrancar si
 *   aun no se ha hecho hoy: tambien el primer dia, la importacion). UnknownUser: nada mas de ese jugador hasta que vuelva a entrar;
 *   422: se apunta y el catalogo se vuelve a mandar.
 * - Las noticias: la primera vez que alguien entra en una anomalia muy rara (RareFind, como el anuncio del chat), "a decouvert ..."
 *   en el nexus del jugador. 429 (cuota de Eternaltwin): se deja, nunca se vuelve a intentar. Los paliers los anuncia Eternaltwin.
 * Todo en segundo plano: el juego no espera nunca a Eternaltwin, y si no contesta el juego sigue igual.
 */
class ActivitySync {

	static inline var STATS_MS = 60000;
	static inline var CATALOG_RETRY_MS = 300000;
	static inline var FETCH_MS = 15000;
	static inline var BATCH = 100;
	static inline var NEWS_TEXT = 200;
	static inline var NEWS_KEY = 100;
	/** meta: el dia (del servidor) de la ultima vez que se mandaron todos */
	static inline var FULL_KEY = "activity:full";
	static var LANGS = ["fr-FR", "en-US", "es-SP"];

	var server : GameServer;
	var api : String;
	var basic : String;
	var selfUrl : Null<String>;
	/** SELF_URL si es https (Eternaltwin solo acepta iconos https); null: sin iconos */
	var iconBase : Null<String>;
	var catalogOk = false;
	var catalogBusy = false;
	var sending = false;
	var pending = new Map<String, Bool>();
	var fullDay : String;
	var timer : js.node.Timers.Timeout;
	var closed = false;
	/** ultimo error apuntado (el mismo una vez por hora como mucho) */
	var lastError = "";
	var lastErrorAt = -1e12;

	/** el sincronizador, o null si falta algo de Eternaltwin (apagado) */
	public static function start( server : GameServer, etwinUrl : Null<String>, clientId : Null<String>, secret : Null<String>, selfUrl : Null<String> ) : Null<ActivitySync> {
		if( Sys.getEnv("GALAXY55_ACTIVITY") == "0" ) {
			server.files.log("Eternaltwin Activity: off (GALAXY55_ACTIVITY=0)");
			return null;
		}
		if( etwinUrl == null || clientId == null || secret == null ) {
			server.files.log("Eternaltwin Activity: off (ETERNALTWIN_URL, ETERNALTWIN_CLIENT_ID and ETERNALTWIN_CLIENT_SECRET are needed)");
			return null;
		}
		return new ActivitySync(server, etwinUrl, clientId, secret, selfUrl);
	}

	function new( server : GameServer, etwinUrl : String, clientId : String, secret : String, selfUrl : Null<String> ) {
		this.server = server;
		while( StringTools.endsWith(etwinUrl, "/") ) etwinUrl = etwinUrl.substr(0, etwinUrl.length - 1);
		api = etwinUrl + "/api/v1/activity";
		basic = "Basic " + Buffer.from(clientId + ":" + secret).toString("base64");
		if( selfUrl != null ) while( StringTools.endsWith(selfUrl, "/") ) selfUrl = selfUrl.substr(0, selfUrl.length - 1);
		this.selfUrl = selfUrl;
		iconBase = selfUrl != null && StringTools.startsWith(selfUrl, "https://") ? selfUrl : null;
		fullDay = server.db.meta(FULL_KEY);
		server.pstats.onRareFind = rareFind;
		timer = js.Node.setInterval(tick, STATS_MS);
		timer.unref();
		server.files.log("Eternaltwin Activity: on (" + api + ")");
		putCatalog();
	}

	public function close() {
		closed = true;
		if( timer != null ) js.Node.clearInterval(timer);
		if( server.pstats.onRareFind == rareFind ) server.pstats.onRareFind = null;
	}

	function note( what : String, e : Dynamic ) {
		var msg = "Eternaltwin Activity: " + what + " (" + SafeText.clean(errorText(e), 400) + ")";
		var now = haxe.Timer.stamp();
		if( msg == lastError && now - lastErrorAt < 3600 ) return;
		lastError = msg;
		lastErrorAt = now;
		server.files.log(msg);
	}

	static function errorText( e : Dynamic ) : String {
		if( e == null ) return "?";
		var m : String = e.message;
		return m != null ? m : Std.string(e);
	}

	/** un texto en los idiomas de Eternaltwin */
	static function langs( t : L3 ) : Dynamic return { "fr-FR" : t.fr, "en-US" : t.en, "es-SP" : t.es };

	static function cut( s : String, n : Int ) : String return s.length <= n ? s : s.substr(0, n - 1) + "…";

	/** una llamada a Eternaltwin: { status, body } (body: el JSON de la respuesta, o null) */
	function call( method : String, path : String, body : Dynamic ) : Promise<{ status : Int, body : Dynamic }> {
		var init : Dynamic = {
			method : method,
			headers : { "Authorization" : basic, "Content-Type" : "application/json", "Accept" : "application/json" },
			body : haxe.Json.stringify(body),
			signal : js.Syntax.code("AbortSignal.timeout({0})", FETCH_MS),
		};
		var p : Promise<Dynamic> = js.Syntax.code("fetch({0}, {1})", api + path, init);
		return p.then(function( r : Dynamic ) : Promise<{ status : Int, body : Dynamic }> {
			var status : Int = r.status;
			var read : Promise<String> = r.text();
			return read.then(function( text : String ) {
				var o : Dynamic = text == null || text == "" ? null : try haxe.Json.parse(text) catch( e : Dynamic ) null;
				return { status : status, body : o };
			});
		});
	}

	static function answer( r : { status : Int, body : Dynamic } ) : String {
		var b = r.body;
		var err : Dynamic = b == null ? null : b.error;
		var details : Dynamic = b == null ? null : b.details;
		return "HTTP " + r.status + (err != null ? " " + Std.string(err) : "") + (details != null ? ": " + haxe.Json.stringify(details) : "");
	}

	// ---------------------------------------------------------------- catalogo

	/**
	 * el catalogo de Eternaltwin (PlayerCatalog). Los puntos van en medios puntos (enteros): Eternaltwin reparte sus 1000 puntos
	 * del juego segun la parte de cada palier, asi que el doble da lo mismo. Un palier sin puntos o sin titulo (solo un icono) los
	 * deja fuera; su icono solo si no es el de la estadistica. Los titulos, en masculino (Eternaltwin no tiene femenino)
	 */
	public function catalog() : Dynamic {
		var stats = [];
		for( st in PlayerCatalog.stats() ) {
			if( st.staff == true || !PlayerCatalog.isPublic(st.key) ) continue;
			var goals = [];
			for( g in st.goals ) {
				var o : Dynamic = { score : g.score, description : langs(PlayerCatalog.goalDescription(st, g.score)) };
				if( g.points > 0 ) o.points = Math.round(g.points * 2);
				if( g.title != null ) o.title = langs(g.title);
				if( iconBase != null && g.icon != st.icon ) o.icon = iconBase + g.icon;
				goals.push(o);
			}
			var o : Dynamic = { key : st.key, name : langs(st.name), description : langs(st.desc), rarity : st.rarity, goals : goals };
			if( st.hidden == true ) o.hidden = true;
			if( iconBase != null ) o.icon = iconBase + st.icon;
			stats.push(o);
		}
		return { stats : stats };
	}

	function putCatalog() {
		if( closed || catalogBusy ) return;
		catalogBusy = true;
		call("PUT", "/catalog", catalog()).then(function( r ) {
			catalogBusy = false;
			if( r.status == 204 || r.status == 200 ) {
				if( !catalogOk ) server.files.log("Eternaltwin Activity: catalog accepted (" + PlayerCatalog.stats().length + " statistics)");
				catalogOk = true;
				tick();
			} else {
				note("catalog refused", answer(r));
				retryCatalog();
			}
			return null;
		}, function( e : Dynamic ) {
			catalogBusy = false;
			note("cannot send the catalog", e);
			retryCatalog();
			return null;
		});
	}

	function retryCatalog() {
		if( closed ) return;
		var t = js.Node.setTimeout(putCatalog, CATALOG_RETRY_MS);
		t.unref();
	}

	// ---------------------------------------------------------------- cifras

	/** cada minuto: los que han cambiado; una vez al dia, todos */
	function tick() {
		if( closed ) return;
		for( uid in server.pstats.takeChanged() ) pending.set(uid, true);
		if( !catalogOk || sending ) return;
		var today = ServerStats.dayKey(Sys.time());
		var full = fullDay != today;
		if( full ) for( uid in server.pstats.players() ) pending.set(uid, true);
		var list = [for( uid in pending.keys() ) uid];
		pending = new Map();
		if( list.length == 0 ) {
			if( full ) fullDone(today);
			return;
		}
		sending = true;
		sendAll(list).then(function( ok : Bool ) {
			sending = false;
			if( full && ok ) fullDone(today);
			return null;
		});
	}

	function fullDone( today : String ) {
		fullDay = today;
		server.db.begin();
		server.db.setMeta(FULL_KEY, today);
		server.db.commit();
	}

	/**
	 * las cifras de list, de BATCH en BATCH, una llamada detras de otra (cada tanda se prepara al mandarla: el pasado de muchos
	 * jugadores no se importa todo de golpe); false si algo no ha salido (vuelve a pending)
	 */
	function sendAll( list : Array<String> ) : Promise<Bool> {
		var chunks = [for( i in 0...Math.ceil(list.length / BATCH) ) list.slice(i * BATCH, (i + 1) * BATCH)];
		var ok = true;
		return Lambda.fold(chunks, function( chunk : Array<String>, p : Promise<Bool> ) : Promise<Bool> {
			return p.then(function( good : Bool ) {
				if( !good ) ok = false;
				return sendChunk(chunk);
			});
		}, Promise.resolve(true)).then(function( good : Bool ) return ok && good);
	}

	/** una tanda: los que aun no se han mandado nunca (silent) y los demas, en dos llamadas */
	function sendChunk( uids : Array<String> ) : Promise<Bool> {
		var ps = server.pstats;
		var first = [], again = [];
		for( uid in uids ) {
			if( ps.activityIgnored.exists(uid) ) continue;
			var e = ps.etwinOf(uid), v = ps.publicValues(uid);
			if( e == null || v == null || !v.keys().hasNext() ) continue;
			var stats : haxe.DynamicAccess<Int> = {};
			for( k => n in v ) stats.set(k, n);
			var item = { uid : uid, o : ({ user_id : e, stats : stats } : Dynamic) };
			if( ps.wasSent(uid) ) again.push(item) else first.push(item);
		}
		return postStats(first, true).then(function( a : Bool ) return postStats(again, false).then(b -> a && b));
	}

	function postStats( items : Array<{ uid : String, o : Dynamic }>, silent : Bool ) : Promise<Bool> {
		if( items.length == 0 ) return Promise.resolve(true);
		if( closed || !catalogOk ) {
			for( it in items ) pending.set(it.uid, true);
			return Promise.resolve(false);
		}
		var body : Dynamic = { items : [for( it in items ) it.o] };
		if( silent ) body.silent = true;
		return call("POST", "/stats", body).then(function( r ) {
			if( r.status == 200 ) {
				results(items, r.body);
				return true;
			}
			for( it in items ) pending.set(it.uid, true);
			note("statistics refused", answer(r));
			// una cifra que no esta en el catalogo: se vuelve a mandar el catalogo antes de nada mas
			if( r.status == 422 ) {
				catalogOk = false;
				putCatalog();
			}
			return false;
		}, function( e : Dynamic ) {
			for( it in items ) pending.set(it.uid, true);
			note("cannot send the statistics", e);
			return false;
		});
	}

	/** la respuesta de POST /stats: Ok (ya mandado: los siguientes sin silent) o UnknownUser (nada hasta que vuelva a entrar) */
	function results( items : Array<{ uid : String, o : Dynamic }>, body : Dynamic ) {
		var answers : Array<Dynamic> = body == null || body.items == null ? [] : body.items;
		for( it in items ) {
			var a : Dynamic = Lambda.find(answers, function( x : Dynamic ) return x != null && x.user_id == it.o.user_id);
			var status : String = a == null ? null : a.status;
			if( status == "Ok" ) server.pstats.markSent(it.uid);
			else if( status == "UnknownUser" ) server.pstats.activityIgnored.set(it.uid, true);
			else if( status != null ) note("statistics of " + it.o.user_id, status);
		}
	}

	// ---------------------------------------------------------------- noticias

	/** clave de una noticia: letras, cifras, _, ., : y - (Eternaltwin), NEWS_KEY como mucho */
	public static function newsKey( s : String ) : String {
		var out = new StringBuf();
		for( i in 0...s.length ) {
			var c = s.charAt(i);
			out.add(~/^[A-Za-z0-9_.:\-]$/.match(c) ? c : "-");
		}
		var k = out.toString();
		return k.length > NEWS_KEY ? k.substr(0, NEWS_KEY) : k;
	}

	/** el texto de la noticia de una anomalia muy rara (Eternaltwin pone el nombre del jugador delante) */
	public static function newsText( anomaly : L3, planet : L3 ) : L3 {
		return {
			fr : cut("a découvert l'anomalie « " + anomaly.fr + " » sur la planète " + planet.fr, NEWS_TEXT),
			en : cut("discovered the anomaly \"" + anomaly.en + "\" on the planet " + planet.en, NEWS_TEXT),
			es : cut("descubrió la anomalía «" + anomaly.es + "» en el planeta " + planet.es, NEWS_TEXT),
		};
	}

	/** PlayerStats.onRareFind: la noticia en el nexus del jugador, ya, en segundo plano */
	function rareFind( uid : String, anomaly : String, where : String, planet : L3 ) {
		var e = server.pstats.etwinOf(uid);
		if( closed || e == null || server.pstats.activityIgnored.exists(uid) ) return;
		var name : L3 = null;
		for( a in KubData.get().anomalies ) if( a.id == anomaly ) name = { fr : a.names[2], en : a.names[1], es : a.names[0] };
		if( name == null ) return;
		var body : Dynamic = { key : newsKey("anomaly." + where), user_id : e, text : langs(newsText(name, planet)) };
		if( selfUrl != null ) body.url = selfUrl + "/user/" + e;
		if( iconBase != null ) body.icon = iconBase + PlayerCatalog.ICONS + "rare_first_finds.png";
		call("POST", "/news", body).then(function( r ) {
			if( r.status == 201 || r.status == 200 ) server.files.log("Eternaltwin Activity: news " + body.key + " published");
			else if( r.status == 429 ) server.files.log("Eternaltwin Activity: news " + body.key + " dropped (quota of the day)");
			else note("news refused", answer(r));
			return null;
		}, function( x : Dynamic ) {
			note("cannot publish a news", x);
			return null;
		});
	}
}
