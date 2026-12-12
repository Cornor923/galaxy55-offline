import Msg;

/**
 * un mensaje guardado (ServerChatLog): t en segundos desde 1970; el uid y el papel del que habla al decirlo; place: el bioma del
 * planeta en CPlanet ("" = el espacio); to, toUid y toRole: a quien va un privado. fName, fTo y fMsg: lo mismo plegado (fold),
 * para buscar, solo en memoria
 */
typedef ChatLogLine = { t : Float, chan : Int, name : String, uid : String, role : Int, place : String, to : String, toUid : String, toRole : Int,
	msg : String, fName : String, fTo : String, fMsg : String };

/**
 * Administracion, Chat (anadido del port): los ultimos mensajes del chat, los publicos (mundo y planeta) y los privados, cada uno en
 * su lista. Los publicos los ven moderadores y administradores, los privados solo los administradores (GameServer.adminQuery, QChat).
 * Como ServerStats, todo va en meta (sin tablas nuevas): cada lista en bloques de BLOCK mensajes que dan la vuelta por SLOTS claves
 * ("chatlog:pub:0".."chatlog:pub:19", lo mismo con "priv"; "chatlog:pub" = el numero del bloque en curso). Lo que cambia se guarda
 * cada minuto y al parar el servidor, solo los bloques tocados (casi siempre el ultimo); cada lista guarda entre (SLOTS - 1) * BLOCK
 * y SLOTS * BLOCK mensajes y olvida los mas viejos.
 */
class ServerChatLog {

	public static inline var BLOCK = 250;
	public static inline var SLOTS = 20;
	static inline var FLUSH = 60.;

	var db : ServerDb;
	var pub : ChatRing;
	var priv : ChatRing;
	var flushIn = FLUSH;

	public function new( db : ServerDb ) {
		this.db = db;
		pub = new ChatRing("chatlog:pub");
		priv = new ChatRing("chatlog:priv");
		for( r in [pub, priv] ) r.load(db);
	}

	/** mensajes guardados de una lista (pruebas) */
	public function size( isPrivate : Bool ) : Int {
		var n = 0;
		for( b in (isPrivate ? priv : pub).blocks ) n += b.length;
		return n;
	}

	/** un mensaje dicho: de s a todos (CWorld), a los de su planeta (CPlanet, place = su bioma) o en privado a t (CPrivate) */
	public function add( chan : Int, name : String, uid : String, role : Int, place : String, msg : String, ?to : String, ?toUid : String, toRole = 0 ) {
		var l : ChatLogLine = { t : Sys.time(), chan : chan, name : name, uid : uid, role : role, place : place == null ? "" : place,
			to : to == null ? "" : to, toUid : toUid == null ? "" : toUid, toRole : toRole, msg : msg, fName : null, fTo : null, fMsg : null };
		folded(l);
		(chan == (CPrivate : Int) ? priv : pub).add(l);
	}

	static function folded( l : ChatLogLine ) {
		l.fName = ServerStats.fold(l.name);
		l.fTo = ServerStats.fold(l.to);
		l.fMsg = ServerStats.fold(l.msg);
	}

	/**
	 * Chat de la Administracion: los mensajes de la lista (privados o publicos) que cumplen el filtro, del mas nuevo; total = cuantos
	 * lo cumplen. player: parte del nombre del que habla o, en los privados, del que lo recibe; text: parte del mensaje ("" = todo)
	 */
	public function query( isPrivate : Bool, player : String, text : String ) : { total : Int, list : Array<NetChatLine> } {
		var who = ServerStats.fold(StringTools.trim(player)), what = ServerStats.fold(StringTools.trim(text));
		var total = 0, out = new Array<NetChatLine>();
		var blocks = (isPrivate ? priv : pub).blocks;
		var bi = blocks.length;
		while( --bi >= 0 ) {
			var b = blocks[bi];
			var i = b.length;
			while( --i >= 0 ) {
				var l = b[i];
				if( who != "" && l.fName.indexOf(who) < 0 && (l.fTo == "" || l.fTo.indexOf(who) < 0) ) continue;
				if( what != "" && l.fMsg.indexOf(what) < 0 ) continue;
				total++;
				if( out.length < Msg.ADMIN_CHAT )
					out.push({ t : l.t, chan : l.chan, name : l.name, role : l.role, place : l.place, to : l.to, toRole : l.toRole, msg : l.msg });
			}
		}
		return { total : total, list : out };
	}

	/** cada vuelta del servidor: lo cambiado se guarda cada minuto */
	public function tick( dt : Float ) {
		if( (flushIn -= dt) <= 0 ) flush();
	}

	public function flush() {
		flushIn = FLUSH;
		if( !pub.changed() && !priv.changed() ) return;
		db.begin();
		for( r in [pub, priv] ) r.save(db);
		db.commit();
	}

	/** un mensaje leido de meta ([t, canal, nombre, uid, papel, bioma, a, uid de a, papel de a, texto]); null si no cuadra */
	public static function fromJson( a : Dynamic ) : ChatLogLine {
		if( !Std.isOfType(a, Array) ) return null;
		var v : Array<Dynamic> = a;
		if( v.length < 10 ) return null;
		function num( x : Dynamic ) : Float return Std.isOfType(x, Int) || Std.isOfType(x, Float) ? (x : Float) : Math.NaN;
		function str( x : Dynamic ) : String return Std.isOfType(x, String) ? (x : String) : null;
		var t = num(v[0]), chan = num(v[1]), role = num(v[4]), toRole = num(v[8]);
		var name = str(v[2]), uid = str(v[3]), place = str(v[5]), to = str(v[6]), toUid = str(v[7]), msg = str(v[9]);
		if( !Math.isFinite(t) || name == null || uid == null || place == null || to == null || toUid == null || msg == null ) return null;
		if( !(chan == (CWorld : Int) || chan == (CPlanet : Int) || chan == (CPrivate : Int)) ) return null;
		if( !(role >= 0 && role <= Role.MAX) || !(toRole >= 0 && toRole <= Role.MAX) ) return null;
		var l : ChatLogLine = { t : t, chan : Std.int(chan), name : name, uid : uid, role : Std.int(role), place : place, to : to, toUid : toUid,
			toRole : Std.int(toRole), msg : msg, fName : null, fTo : null, fMsg : null };
		folded(l);
		return l;
	}

	public static function toJson( l : ChatLogLine ) : Array<Dynamic> {
		return [l.t, l.chan, l.name, l.uid, l.role, l.place, l.to, l.toUid, l.toRole, l.msg];
	}
}

/**
 * una lista del chat (ServerChatLog): sus bloques en memoria, del mas viejo (el ultimo es el bloque head, el que se llena) y los
 * numeros de los que han cambiado desde la ultima vez que se guardo. El bloque numero b va en la clave key:(b % SLOTS)
 */
private class ChatRing {

	public var key(default, null) : String;
	public var blocks(default, null) = new Array<Array<ChatLogLine>>();
	/** numero del bloque en curso (-1: ninguno todavia) */
	var head = -1;
	var headChanged = false;
	var dirty = new Map<Int, Bool>();

	public function new( key : String ) {
		this.key = key;
	}

	function slotKey( b : Int ) return key + ":" + (b % ServerChatLog.SLOTS);

	public function load( db : ServerDb ) {
		var h = Std.parseInt(db.meta(key) == null ? "" : db.meta(key));
		if( h == null || h < 0 ) return;
		head = h;
		var b = Std.int(Math.max(0, h - ServerChatLog.SLOTS + 1));
		while( b <= h ) {
			var raw = db.meta(slotKey(b));
			var list : Dynamic = raw == null || raw == "" ? null : try haxe.Json.parse(raw) catch( e : Dynamic ) null;
			var block = [];
			if( Std.isOfType(list, Array) )
				for( a in (list : Array<Dynamic>) ) {
					var l = ServerChatLog.fromJson(a);
					if( l != null ) block.push(l);
				}
			blocks.push(block);
			b++;
		}
	}

	public function add( l : ChatLogLine ) {
		if( head < 0 || blocks.length == 0 || blocks[blocks.length - 1].length >= ServerChatLog.BLOCK ) {
			head++;
			blocks.push([]);
			if( blocks.length > ServerChatLog.SLOTS ) blocks.shift();
			headChanged = true;
		}
		blocks[blocks.length - 1].push(l);
		dirty.set(head, true);
	}

	public function changed() return headChanged || dirty.keys().hasNext();

	/** los bloques cambiados (los que siguen en memoria: uno olvidado ya tiene su clave en otro mas nuevo) y el numero del en curso */
	public function save( db : ServerDb ) {
		var first = head - blocks.length + 1;
		for( b in dirty.keys() )
			if( b >= first ) db.setMeta(slotKey(b), haxe.Json.stringify([for( l in blocks[b - first] ) ServerChatLog.toJson(l)]));
		if( headChanged ) db.setMeta(key, "" + head);
		dirty = new Map();
		headChanged = false;
	}
}
