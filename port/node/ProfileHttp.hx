import js.lib.Promise;
import js.node.buffer.Buffer;
import js.node.http.IncomingMessage;
import js.node.http.ServerResponse;
import WebStore;

/**
 * El perfil de los jugadores (anadido del port), en /api/profile, en el mismo proceso que el juego (lee PlayerStats en directo):
 * - GET /api/profile/<cuenta de Eternaltwin>[?lang=fr|en|es]: el perfil (PlayerProfile), para todos; con la sesion de un operador
 *   (GALAXY55_OPERATORS, decidido aqui por la sesion), "staff", las cifras de cada tipo de anomalia y las distinciones con sus
 *   notas ("manual"; para los demas solo son cifras: made_blocks, made_planets, ideas, bugs). 404 { error: "unknown" } si
 *   la cuenta nunca ha jugado en el servidor. lang: el idioma de los nombres de los planetas (fr si no). "last" y "online" solo
 *   con la sesion del mismo jugador.
 * - Operadores: POST /api/profile/<cuenta>/manual { kind: block|planet|idea|bug, note } (NOTE_MAX letras) y DELETE
 *   /api/profile/<cuenta>/manual/<n>: dan y quitan una distincion; contestan { manual: [...] }. 403 a quien no es operador.
 * Los limites de /api por IP (NodeHttp.handle) y, con sesion, los de la cuenta (withSession). Cada GALLERY_MS, los kubes de cada
 * cuenta en la galeria y sus likes pasan a sus estadisticas.
 */
@:access(NodeHttp)
class ProfileHttp {

	static var UUID = ~/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
	static var NUM = ~/^[0-9]{1,9}$/;
	static inline var MAX_BODY = 4096;
	/** cada cuanto se leen los kubes de la galeria y sus likes (ms) */
	static inline var GALLERY_MS = 300000;

	var http : NodeHttp;
	var server : GameServer;
	var isOperator : String -> Bool;
	var gallery : Null<KubeGalleryStore>;
	var galleryTimer : js.node.Timers.Timeout;
	/** las cuentas con kubes en la galeria la ultima vez (las que ya no tienen ninguno vuelven a 0) */
	var galleryAuthors = new Map<String, Bool>();

	public function new( http : NodeHttp, server : GameServer, isOperator : String -> Bool, gallery : Null<KubeGalleryStore> ) {
		this.http = http;
		this.server = server;
		this.isOperator = isOperator;
		this.gallery = gallery;
		if( gallery != null ) {
			js.Node.setTimeout(readGallery, 5000);
			galleryTimer = js.Node.setInterval(readGallery, GALLERY_MS);
			galleryTimer.unref();
		}
	}

	public function close() {
		if( galleryTimer != null ) js.Node.clearInterval(galleryTimer);
	}

	static inline function sendJson( res : ServerResponse, code : Int, o : Dynamic ) NodeHttp.sendJson(res, code, o);

	static function notFound( res : ServerResponse ) {
		NodeHttp.sendError(res, 404, "not_found", "unknown endpoint");
		return null;
	}

	/** path: lo que sigue a /api/profile ("/<cuenta>", "/<cuenta>/manual", "/<cuenta>/manual/<n>") */
	public function route( req : IncomingMessage, res : ServerResponse, method : String, path : String, query : String ) : Null<Promise<Dynamic>> {
		var parts = path.split("/");
		parts.shift();
		if( parts.length == 0 || !UUID.match(parts[0].toLowerCase()) ) return notFound(res);
		var id = parts[0].toLowerCase();
		var uid = server.db.findIdentity("etwin", id);
		if( parts.length == 1 ) {
			if( !http.allow(res, method, ["GET"]) ) return null;
			var lang = NodeHttp.queryParams(query).get("lang");
			return http.sessionOf(req).then(function( s : WebSession ) {
				var o = uid == null ? null : PlayerProfile.build(server, uid, id, s != null && isOperator(s.etwinId), s != null && s.etwinId == id, lang);
				if( o == null ) sendJson(res, 404, { error : "unknown" });
				else sendJson(res, 200, o);
				return null;
			});
		}
		if( parts[1] != "manual" || parts.length > 3 ) return notFound(res);
		if( parts.length == 2 ) {
			if( !http.allow(res, method, ["POST"]) ) return null;
			return withStaff(req, res, s -> NodeHttp.readBody(req, MAX_BODY).then(function( body : Null<Buffer> ) : Promise<Dynamic> {
				var o : Dynamic = body == null ? null : try haxe.Json.parse(body.toString("utf8")) catch( e : Dynamic ) null;
				var kind : Dynamic = o == null ? null : o.kind, note : Dynamic = o == null ? null : o.note;
				if( !Std.isOfType(kind, String) || !PlayerCatalog.MANUAL.exists(kind) || (note != null && !Std.isOfType(note, String))
					|| (note != null && (note : String).length > PlayerStats.NOTE_MAX) ) {
					NodeHttp.sendError(res, 400, "bad_request", "expected { kind: block|planet|idea|bug, note }");
					return Promise.resolve(null);
				}
				if( uid == null || server.pstats.addManual(uid, kind, note, byOf(s)) == null ) {
					sendJson(res, 404, { error : "unknown" });
					return Promise.resolve(null);
				}
				sendJson(res, 200, { manual : PlayerProfile.manualList(server, uid) });
				return Promise.resolve(null);
			}));
		}
		if( !http.allow(res, method, ["DELETE"]) ) return null;
		if( !NUM.match(parts[2]) ) return notFound(res);
		var n = Std.parseInt(parts[2]);
		return withStaff(req, res, function( s : WebSession ) : Promise<Dynamic> {
			if( uid == null || !server.pstats.removeManual(uid, n, byOf(s)) ) sendJson(res, 404, { error : "unknown" });
			else sendJson(res, 200, { manual : PlayerProfile.manualList(server, uid) });
			return Promise.resolve(null);
		});
	}

	/** f con la sesion de un operador; 403 a los demas (401 sin sesion) */
	function withStaff( req : IncomingMessage, res : ServerResponse, f : WebSession -> Promise<Dynamic> ) : Promise<Dynamic> {
		return http.withSession(req, res, function( s : WebSession ) : Promise<Dynamic> {
			if( !isOperator(s.etwinId) ) {
				sendJson(res, 403, { error : "forbidden" });
				return Promise.resolve(null);
			}
			return f(s);
		}, true);
	}

	/** quien da o quita una distincion, para el registro: su uid en el juego, o su cuenta */
	function byOf( s : WebSession ) : String {
		var uid = server.db.findIdentity("etwin", s.etwinId);
		return uid != null ? uid : "etwin:" + s.etwinId;
	}

	/** los kubes de cada cuenta en la galeria y sus likes, a sus estadisticas */
	function readGallery() {
		gallery.authorTotals().then(function( l ) {
			var seen = new Map<String, Bool>();
			for( a in l ) {
				var uid = server.db.findIdentity("etwin", a.etwinId);
				if( uid == null ) continue;
				seen.set(uid, true);
				server.pstats.setGauge(uid, "gallery_kubes", a.kubes);
				server.pstats.setGauge(uid, "gallery_likes", a.likes);
			}
			for( uid in galleryAuthors.keys() ) if( !seen.exists(uid) ) {
				server.pstats.setGauge(uid, "gallery_kubes", 0);
				server.pstats.setGauge(uid, "gallery_likes", 0);
			}
			galleryAuthors = seen;
			return null;
		}, function( e : Dynamic ) {
			if( !PgGate.isBusy(e) ) server.files.log("web: cannot read the kube gallery for the profiles (" + NodeHttp.errorText(e) + ")");
			return null;
		});
	}
}
