import js.lib.Promise;
import js.node.buffer.Buffer;
import PlayerCatalog.L3;

/**
 * Eternaltwin Activity (ActivitySync, anadido del port) contra un Eternaltwin de mentira dentro de este proceso, que mira cada
 * llamada: la autenticacion Basic, el formato y los limites del catalogo, de las cifras (tandas de 100, silent, claves del
 * catalogo, nunca las de cada anomalia) y de las noticias (clave, textos de 200, url del perfil), los reintentos (catalogo
 * rechazado, 422) y lo que nunca se vuelve a mandar (UnknownUser, 429). Sin Eternaltwin, el juego sigue igual.
 * Con la base de datos de .env (GALAXY55_DATABASE_URL) y un esquema de prueba que se crea si falta:
 *   node port/out/node/activity_test.js <esquema>
 * desde una carpeta de trabajo vacia con ese .env (el servidor de prueba deja ahi sus ficheros). Al terminar, el esquema sobra.
 */
class ActivityTest {

	static inline var CLIENT = "galaxy_test@clients";
	static inline var SECRET = "s3cret:with-colon";
	static inline var SELF = "https://g55.test";
	static var UUID = ~/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

	static var fails = 0;
	static var reqs : Array<{ method : String, path : String, auth : String, body : Dynamic }> = [];
	/** las respuestas del catalogo, en orden (luego 204) */
	static var catalogAnswers : Array<Int> = [];
	/** la respuesta de POST /stats: 200 con Ok para todos salvo unknown (UnknownUser), o failStats una vez */
	static var unknown = new Map<String, Bool>();
	static var failStats = 0;
	static var newsStatus = 201;
	static var catalogKeys = new Map<String, Bool>();

	static var server : GameServer;
	static var act : ActivitySync;
	static var mock : js.node.http.Server;

	static function check( what : String, ok : Bool, ?detail : String ) {
		if( ok ) Sys.println("ok   " + what);
		else {
			fails++;
			Sys.println("FALLO " + what + (detail != null ? " (" + detail + ")" : ""));
		}
	}

	static function wait( ms : Int ) : Promise<Bool> return new Promise((res, _) -> js.Node.setTimeout(() -> res(true), ms));

	/** espera hasta que cond (o ms) */
	static function until( cond : Void -> Bool, ms = 3000 ) : Promise<Bool> {
		return new Promise(function( res, _ ) {
			var t0 = Sys.time();
			function poll() {
				if( cond() ) res(true);
				else if( (Sys.time() - t0) * 1000 > ms ) res(false);
				else js.Node.setTimeout(poll, 10);
			}
			poll();
		});
	}

	static function of( path : String ) return reqs.filter(r -> r.path == "/api/v1/activity" + path);

	// ---------------------------------------------------------------- el Eternaltwin de mentira

	static function l3ok( o : Dynamic, max : Int ) : Bool {
		if( o == null ) return false;
		var keys = Reflect.fields(o);
		keys.sort(Reflect.compare);
		if( keys.join(",") != "en-US,es-SP,fr-FR" ) return false;
		for( k in keys ) {
			var s : Dynamic = Reflect.field(o, k);
			if( !Std.isOfType(s, String) || s == "" || (s : String).length > max ) return false;
		}
		return true;
	}

	static function catalogErrors( b : Dynamic ) : Array<String> {
		var err = [];
		var stats : Array<Dynamic> = b == null ? null : b.stats;
		if( stats == null || stats.length == 0 || stats.length > 500 ) return ["stats: " + (stats == null ? "none" : "" + stats.length)];
		var seen = new Map<String, Bool>(), goals = 0;
		for( st in stats ) {
			var k : String = st.key;
			if( k == null || !~/^[a-z0-9_.\-]{1,64}$/.match(k) ) err.push("key " + k);
			if( seen.exists(k) ) err.push("twice " + k);
			seen.set(k, true);
			if( StringTools.startsWith(k, PlayerCatalog.ANOMALY) && st.hidden != true ) err.push("anomaly stat not hidden " + k);
			if( !l3ok(st.name, 100) ) err.push("name of " + k);
			if( st.description != null && !l3ok(st.description, 500) ) err.push("description of " + k);
			if( st.hidden != null && st.hidden != true ) err.push("hidden of " + k);
			if( !Std.isOfType(st.rarity, Int) || st.rarity < 0 || st.rarity > 8 ) err.push("rarity of " + k);
			if( st.icon != null && !StringTools.startsWith(st.icon, SELF + "/site/img/") ) err.push("icon of " + k + ": " + st.icon);
			var gs : Array<Dynamic> = st.goals;
			var last = 0;
			for( g in gs ) {
				goals++;
				if( !Std.isOfType(g.score, Int) || g.score <= last ) err.push("score of " + k);
				last = g.score;
				if( g.points != null && (!Std.isOfType(g.points, Int) || g.points < 1 || g.points > 10000) ) err.push("points of " + k);
				if( (g.title != null && !l3ok(g.title, 100)) || (g.description != null && !l3ok(g.description, 500)) ) err.push("texts of " + k + " " + g.score);
				if( g.icon != null && !StringTools.startsWith(g.icon, SELF + "/site/img/") ) err.push("goal icon of " + k);
			}
		}
		if( goals > 2000 ) err.push("goals: " + goals);
		return err;
	}

	static function statsErrors( b : Dynamic ) : Array<String> {
		var err = [];
		var items : Array<Dynamic> = b == null ? null : b.items;
		if( items == null || items.length == 0 || items.length > 100 ) return ["items: " + (items == null ? "none" : "" + items.length)];
		if( b.silent != null && b.silent != true ) err.push("silent " + b.silent);
		for( it in items ) {
			if( !UUID.match(it.user_id) ) err.push("user " + it.user_id);
			var n = 0;
			for( k in Reflect.fields(it.stats) ) {
				var v : Dynamic = Reflect.field(it.stats, k);
				n++;
				if( !catalogKeys.exists(k) ) err.push("not in the catalog: " + k);
				if( !Std.isOfType(v, Int) || v <= 0 ) err.push(k + " = " + v);
			}
			if( n == 0 ) err.push("no stats for " + it.user_id);
		}
		return err;
	}

	static function newsErrors( b : Dynamic ) : Array<String> {
		var err = [];
		if( b == null || !~/^[A-Za-z0-9_.:\-]{1,100}$/.match(b.key) ) err.push("key " + (b == null ? null : b.key));
		if( b != null && !UUID.match(b.user_id) ) err.push("user " + b.user_id);
		if( b != null && !l3ok(b.text, 200) ) err.push("text " + haxe.Json.stringify(b.text));
		if( b != null && b.url != null && !StringTools.startsWith(b.url, SELF + "/") ) err.push("url " + b.url);
		if( b != null && b.icon != null && !StringTools.startsWith(b.icon, "https://") ) err.push("icon " + b.icon);
		return err;
	}

	static function startMock() : Promise<Int> {
		var basic = "Basic " + Buffer.from(CLIENT + ":" + SECRET).toString("base64");
		mock = js.node.Http.createServer(function( req : js.node.http.IncomingMessage, res : js.node.http.ServerResponse ) {
			var chunks : Array<Buffer> = [];
			req.on("data", c -> chunks.push(c));
			req.on("end", function() {
				var text = Buffer.concat(chunks).toString("utf8");
				var body : Dynamic = try haxe.Json.parse(text) catch( e : Dynamic ) null;
				var auth : String = cast req.headers.get("authorization");
				reqs.push({ method : req.method, path : req.url, auth : auth, body : body });
				function send( status : Int, ?o : Dynamic ) {
					res.statusCode = status;
					res.setHeader("Content-Type", "application/json");
					res.end(o == null ? "" : haxe.Json.stringify(o));
				}
				if( auth != basic ) return send(401, { error : "Unauthorized" });
				switch( req.method + " " + req.url ) {
				case "PUT /api/v1/activity/catalog":
					var err = catalogErrors(body);
					if( err.length > 0 ) return send(422, { error : "InvalidCatalog", details : err });
					var st = catalogAnswers.length > 0 ? catalogAnswers.shift() : 204;
					if( st == 204 ) {
						catalogKeys = new Map();
						for( s in (body.stats : Array<Dynamic>) ) catalogKeys.set(s.key, true);
					}
					send(st);
				case "POST /api/v1/activity/stats":
					var err = statsErrors(body);
					if( err.length > 0 ) return send(422, { error : "UnknownStat", details : err });
					if( failStats > 0 ) {
						failStats--;
						return send(422, { error : "UnknownStat" });
					}
					send(200, { items : [for( it in (body.items : Array<Dynamic>) ) { user_id : it.user_id, status : unknown.exists(it.user_id) ? "UnknownUser" : "Ok" }] });
				case "POST /api/v1/activity/news":
					var err = newsErrors(body);
					if( err.length > 0 ) return send(422, { error : "InvalidNews", details : err });
					send(newsStatus, newsStatus == 429 ? { error : "QuotaExceeded" } : { id : "n" + reqs.length });
				default:
					send(404, { error : "NotFound" });
				}
			});
		});
		return new Promise(function( res, _ ) {
			mock.listen(0, "127.0.0.1", function() {
				var a : Dynamic = mock.address();
				res(a.port);
			});
		});
	}

	// ---------------------------------------------------------------- jugadores de mentira

	static function uidOf( i : Int ) return "ac7e57" + StringTools.hex(i, 10).toLowerCase();

	static function etwinOf( i : Int ) return "00000000-0000-4000-8000-" + StringTools.hex(0xa0000 + i, 12).toLowerCase();

	/** un jugador con cuenta de Eternaltwin, sin partida (nada que importar), con unas cifras */
	static function player( i : Int ) {
		var ps = server.pstats;
		@:privateAccess ps.etwin.set(uidOf(i), etwinOf(i));
		@:privateAccess ps.addTo(uidOf(i), "blocks_broken", 100 + i);
		@:privateAccess ps.addTo(uidOf(i), "_play_s", 7300);
		@:privateAccess ps.addTo(uidOf(i), PlayerCatalog.ANOMALY + "pyramid", 2);
	}

	static function items( r : { body : Dynamic } ) : Array<Dynamic> return r.body.items;

	// ---------------------------------------------------------------- la prueba

	static function main() {
		NodeServer.loadEnvFile();
		var schema = Sys.args()[0];
		if( schema == null || !~/^[a-z_][a-z0-9_]*$/.match(schema) ) {
			Sys.println("usage: node activity_test.js <test schema>");
			Sys.exit(2);
		}
		var config = @:privateAccess NodeServer.dbConfig();
		PgStore.sync(config, schema, s -> {}).then(_ -> PgStore.open(config, schema, s -> {})).then(function( store : PgStore ) {
			server = new GameServer("serveur", store, null);
			return startMock();
		}).then(function( port : Int ) {
			return run("http://127.0.0.1:" + port + "/");
		}).then(function( _ ) {
			Sys.println(fails == 0 ? "FIN OK" : "FALLOS: " + fails);
			js.Node.process.exit(fails == 0 ? 0 : 1);
			return null;
		}).catchError(function( e : Dynamic ) {
			Sys.println("FALLO " + e + (e != null && e.stack != null ? "\n" + e.stack : ""));
			js.Node.process.exit(1);
			return null;
		});
	}

	static function run( url : String ) : Promise<Bool> {
		var ps = server.pstats;
		// apagado: sin configuracion o con GALAXY55_ACTIVITY=0, ninguna llamada
		check("apagado sin secreto", ActivitySync.start(server, url, CLIENT, null, SELF) == null);
		js.Node.process.env.set("GALAXY55_ACTIVITY", "0");
		check("apagado con GALAXY55_ACTIVITY=0", ActivitySync.start(server, url, CLIENT, SECRET, SELF) == null);
		js.Node.process.env.remove("GALAXY55_ACTIVITY");
		check("apagado: nada llega a Eternaltwin", reqs.length == 0);

		for( i in 0...230 ) player(i);
		unknown.set(etwinOf(7), true);
		var today = ServerStats.dayKey(Sys.time());
		catalogAnswers = [503];
		act = ActivitySync.start(server, url, CLIENT, SECRET, SELF + "/");
		return until(() -> of("/catalog").length == 1).then(function( _ ) {
			check("el catalogo sale al arrancar", of("/catalog").length == 1);
			var c = of("/catalog")[0];
			check("catalogo: Basic con client_id y secreto", c.auth == "Basic " + Buffer.from(CLIENT + ":" + SECRET).toString("base64"));
			var err = catalogErrors(c.body);
			check("catalogo: formato, limites, claves, fr-FR/en-US/es-SP", err.length == 0, err.slice(0, 5).join("; "));
			var keys = [for( s in (c.body.stats : Array<Dynamic>) ) (s.key : String)];
			check("catalogo: todas las del PlayerCatalog salvo las de cada anomalia", keys.length == PlayerCatalog.stats().length && keys.indexOf("planets") >= 0 && keys.indexOf("planets.autumn") >= 0);
			var st : Dynamic = Lambda.find((c.body.stats : Array<Dynamic>), s -> s.key == "planets");
			check("catalogo: iconos https del servidor", st.icon == SELF + "/site/img/activity/planets.png", st.icon);
			var all : Array<Dynamic> = c.body.stats, pts = 0;
			for( s in all ) for( g in (s.goals : Array<Dynamic>) ) if( g.points != null ) pts += g.points;
			check("catalogo: los puntos en medios puntos, 1000 en total", pts == Std.int(PlayerCatalog.TOTAL_POINTS * 2), "" + pts);
			var tuto : Dynamic = Lambda.find(all, s -> s.key == "tutorial"), bed : Dynamic = Lambda.find(all, s -> s.key == "bedrock");
			check("catalogo: el tutorial, solo un icono", tuto != null && tuto.goals.length == 1 && tuto.goals[0].title == null && tuto.goals[0].points == null);
			check("catalogo: la roca madre, secreta y sin puntos", bed != null && bed.hidden == true && bed.goals[0].points == null && bed.goals[0].title != null);
			// rechazado: ninguna cifra hasta que se acepte
			@:privateAccess act.tick();
			return wait(100);
		}).then(function( _ ) {
			check("catalogo rechazado: ninguna cifra", of("/stats").length == 0);
			@:privateAccess act.putCatalog();
			return until(() -> of("/stats").length >= 3 && server.db.meta("activity:full") == today);
		}).then(function( _ ) {
			var st = of("/stats");
			check("aceptado: todos (primer dia), de 100 en 100", st.length == 3 && items(st[0]).length == 100 && items(st[1]).length == 100 && items(st[2]).length == 30, [for( r in st ) items(r).length].join(","));
			check("primer envio de cada jugador: silent", Lambda.foreach(st, r -> r.body.silent == true));
			var ids = new Map<String, Bool>();
			for( r in st ) for( it in items(r) ) ids.set(it.user_id, true);
			check("cada jugador una vez", Lambda.count(ids) == 230);
			var one : Dynamic = Lambda.find(items(st[0]), it -> it.user_id == etwinOf(3));
			check("cifras: totales y las de cada anomalia, sin las ocultas", one != null && one.stats.blocks_broken == 103 && one.stats.hours == 2
				&& Reflect.field(one.stats, "anomaly.pyramid") == 2 && Reflect.fields(one.stats).length == 3, one == null ? null : haxe.Json.stringify(one.stats));
			check("el envio de todos se apunta (una vez al dia)", server.db.meta("activity:full") == today);
			check("enviados: los siguientes sin silent", ps.wasSent(uidOf(3)) && !ps.wasSent(uidOf(7)));
			check("UnknownUser: apartado", ps.activityIgnored.exists(uidOf(7)));
			// lo que cambia: solo esos; el nuevo con silent; el desconocido nunca
			reqs = [];
			@:privateAccess ps.addTo(uidOf(3), "blocks_broken", 1);
			@:privateAccess ps.addTo(uidOf(7), "blocks_broken", 1);
			player(500);
			@:privateAccess act.tick();
			return until(() -> of("/stats").length >= 2);
		}).then(function( _ ) {
			var st = of("/stats");
			check("cambios: el nuevo con silent, luego el resto", st.length == 2 && st[0].body.silent == true && items(st[0]).length == 1
				&& items(st[0])[0].user_id == etwinOf(500) && st[1].body.silent == null && items(st[1]).length == 1 && items(st[1])[0].user_id == etwinOf(3),
				haxe.Json.stringify([for( r in st ) r.body]));
			check("cambios: la cifra nueva", st.length == 2 && items(st[1])[0].stats.blocks_broken == 104);
			// nada cambia: ninguna llamada
			reqs = [];
			@:privateAccess act.tick();
			return wait(100);
		}).then(function( _ ) {
			check("sin cambios: ninguna llamada", reqs.length == 0);
			// 422: el catalogo otra vez, y las cifras despues
			failStats = 1;
			@:privateAccess ps.addTo(uidOf(4), "blocks_broken", 1);
			@:privateAccess act.tick();
			return until(() -> of("/stats").length >= 2);
		}).then(function( _ ) {
			var order = [for( r in reqs ) r.path.substr("/api/v1/activity/".length)];
			check("422: catalogo otra vez y las cifras despues", order.join(",") == "stats,catalog,stats", order.join(","));
			var st = of("/stats");
			check("422: las mismas cifras", st.length == 2 && items(st[1]).length == 1 && items(st[1])[0].user_id == etwinOf(4));
			// el jugador desconocido vuelve a entrar: otra vez (login quita la marca)
			ps.activityIgnored.remove(uidOf(7));
			unknown.remove(etwinOf(7));
			reqs = [];
			@:privateAccess ps.addTo(uidOf(7), "blocks_broken", 1);
			@:privateAccess act.tick();
			return until(() -> of("/stats").length >= 1);
		}).then(function( _ ) {
			var st = of("/stats");
			check("de vuelta: sus cifras, silent (nunca enviado)", st.length == 1 && st[0].body.silent == true && items(st[0])[0].user_id == etwinOf(7));
			// noticias
			reqs = [];
			var planet : L3 = { fr : "Arkos-3", en : "Arkos-3", es : "Arkos-3" };
			ps.onRareFind(uidOf(3), "pyramid", "ac7e570000000003:12.4", planet);
			return until(() -> of("/news").length >= 1);
		}).then(function( _ ) {
			var n = of("/news");
			var b = n.length == 1 ? n[0].body : null;
			var err = newsErrors(b);
			check("noticia: formato, clave, url, icono", n.length == 1 && err.length == 0, err.join("; "));
			var name = KubData.get().anomalies.filter(a -> a.id == "pyramid")[0].names;
			check("noticia: clave y textos", b != null && b.key == "anomaly.ac7e570000000003:12.4" && b.user_id == etwinOf(3)
				&& Reflect.field(b.text, "fr-FR") == "a découvert l'anomalie « " + name[2] + " » sur la planète Arkos-3"
				&& Reflect.field(b.text, "en-US") == "discovered the anomaly \"" + name[1] + "\" on the planet Arkos-3"
				&& Reflect.field(b.text, "es-SP") == "descubrió la anomalía «" + name[0] + "» en el planeta Arkos-3",
				b == null ? null : haxe.Json.stringify(b.text));
			check("noticia: el perfil del jugador", b != null && b.url == SELF + "/user/" + etwinOf(3) && b.icon == SELF + "/site/img/activity/rare_first_finds.png");
			// textos largos y claves raras
			reqs = [];
			var long = StringTools.lpad("", "x", 300);
			ps.onRareFind(uidOf(4), "robot", "a b/c?d#é" + long, { fr : long, en : long, es : long });
			return until(() -> of("/news").length >= 1);
		}).then(function( _ ) {
			var n = of("/news");
			var b = n.length == 1 ? n[0].body : null;
			check("noticia: 200 caracteres y clave limpia", b != null && newsErrors(b).length == 0 && (b.key : String).length == 100
				&& StringTools.startsWith(b.key, "anomaly.a-b-c-d--") && (Reflect.field(b.text, "fr-FR") : String).length == 200, b == null ? null : b.key);
			// 429: se deja
			reqs = [];
			newsStatus = 429;
			ps.onRareFind(uidOf(5), "capsule", "ac7e570000000005:3.0", { fr : "X", en : "X", es : "X" });
			return until(() -> of("/news").length >= 1).then(_ -> wait(300));
		}).then(function( _ ) {
			check("429: una sola llamada, nunca otra", of("/news").length == 1);
			// sin cuenta o desconocido: nada
			reqs = [];
			newsStatus = 201;
			ps.activityIgnored.set(uidOf(6), true);
			ps.onRareFind(uidOf(6), "capsule", "x:1.0", { fr : "X", en : "X", es : "X" });
			ps.onRareFind("ffffffffffffffff", "capsule", "x:2.0", { fr : "X", en : "X", es : "X" });
			return wait(200);
		}).then(function( _ ) {
			check("noticia: nada para un desconocido ni sin cuenta", of("/news").length == 0);
			// Eternaltwin caido: el juego sigue, las cifras esperan
			mock.close();
			js.Syntax.code("{0}.closeAllConnections()", mock);
			reqs = [];
			@:privateAccess ps.addTo(uidOf(9), "blocks_broken", 1);
			var threw = false;
			try {
				@:privateAccess act.tick();
				ps.onRareFind(uidOf(9), "capsule", "y:1.0", { fr : "X", en : "X", es : "X" });
				server.pump(0.05);
			} catch( e : Dynamic ) threw = true;
			check("caido: nada lanza", !threw);
			return until(() -> !@:privateAccess act.sending).then(_ -> wait(100));
		}).then(function( _ ) {
			check("caido: las cifras esperan su turno", @:privateAccess act.pending.exists(uidOf(9)));
			act.close();
			check("cerrado: sin noticias", ps.onRareFind == null);
			return true;
		});
	}
}
