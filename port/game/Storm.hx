import Common;

/**
 * Cuadros con posicion, normal, uv y color con alfa en un FloatBuffer que crece (la cortina de lluvia, que se queda de una imagen
 * a otra, y las chispas, que cambian en cada una), con los indices de cuadros compartidos de Heaps
 */
private class QuadPrim extends h3d.prim.Primitive {
	public static inline var STRIDE = 12;
	static var format : hxd.BufferFormat;
	public var data = new hxd.FloatBuffer();
	public var quads = 0;
	public var dirty = false;
	public var bounds = new h3d.col.Bounds();
	var room = 0;

	public function new() {}

	/** sitio para n cuadros: el buffer de la tarjeta se vuelve a crear si no caben */
	public function reserve( n : Int ) {
		if( n <= room ) return;
		room = n + (n >> 1) + 16;
		data.grow(room * 4 * STRIDE);
		if( buffer != null ) buffer.dispose();
		buffer = null;
	}

	/** un vertice en la posicion o de data; devuelve la siguiente */
	public inline function vertex( o : Int, x : Float, y : Float, z : Float, nx : Float, ny : Float, u : Float, v : Float, r : Float, g : Float,
			b : Float, a : Float ) : Int {
		var d = data;
		d[o] = x;
		d[o + 1] = y;
		d[o + 2] = z;
		d[o + 3] = nx;
		d[o + 4] = ny;
		d[o + 5] = 0;
		d[o + 6] = u;
		d[o + 7] = v;
		d[o + 8] = r;
		d[o + 9] = g;
		d[o + 10] = b;
		d[o + 11] = a;
		bounds.addPos(x, y, z);
		return o + STRIDE;
	}

	override function alloc( engine : h3d.Engine ) {
		if( buffer != null ) buffer.dispose();
		// DirectX exige la entrada 'normal' del shader aunque no se use (OpenGL la descarta)
		if( format == null ) format = hxd.BufferFormat.POS3D.append("normal", DVec3).append("uv", DVec2).append("color", DVec4);
		buffer = new h3d.Buffer(room * 4, format, [Dynamic]);
		dirty = true;
	}

	override function render( engine : h3d.Engine ) {
		if( quads == 0 ) return;
		if( buffer == null || buffer.isDisposed() ) alloc(engine);
		if( dirty ) {
			buffer.uploadFloats(data, 0, quads * 4);
			dirty = false;
		}
		// los indices compartidos llegan a 65535 vertices: por tandas
		var from = 0;
		while( from < quads ) {
			var n = quads - from > MAX_DRAW ? MAX_DRAW : quads - from;
			engine.renderQuadBuffer(buffer, from * 2, n * 2);
			from += n;
		}
	}

	static inline var MAX_DRAW = 16000;

	override function triCount() return quads * 2;

	override function vertexCount() return quads * 4;

	override function getBounds() return bounds;
}

private typedef Spark = { x : Float, y : Float, z : Float, size : Float, rot : Float, age : Float, life : Float };

/**
 * La tormenta de los Montes Azules (anadido del port): llueve debajo de las nubes de tormenta (BAzureStormCloud) que tienen un
 * Corazon de tormenta (BAzureStormHeart) encima o al lado, a REACH columnas como mucho; de vez en cuando salta una chispa. No se
 * guarda nada: los corazones de alrededor se buscan sin parar (unas columnas en cada imagen, WINDOW entera en menos de un
 * segundo) y al acabar cada vuelta se rehacen las columnas de lluvia. Si se quita la nube o el corazon, o si se tapa la lluvia con
 * un bloque, se para sola; con una nube y un corazon puestos por el jugador, llueve igual.
 *
 * Una columna de lluvia (en una de cada dos) va de la nube de tormenta mas baja a la altura del corazon o por debajo, si tiene aire justo debajo,
 * hasta lo primero que la para (un bloque, el agua). Se dibuja con un cuadro en diagonal de la celda y una textura de trazos que
 * corre hacia abajo. Solo la vista: ni moja ni apaga.
 */
class Storm {

	/** columnas alrededor de un corazon en las que llueve */
	static inline var REACH = 8;
	/** bloques por debajo de un corazon en los que se busca la nube de la que cae */
	static inline var DEPTH = 6;
	/** celdas a cada lado del jugador en las que se buscan corazones */
	static inline var WINDOW = 80;
	/** columnas miradas en cada imagen */
	static inline var COLUMNS = 600;
	/** alto en bloques de una repeticion de la textura, y lo que baja por tick */
	static inline var TILE_H = 6.;
	static inline var FALL = 0.35;
	static inline var RAIN_ALPHA = 0.7;
	/** trazos de lluvia por repeticion de la textura */
	static inline var DROPS = 5;
	/** casilla del atlas de la chispa (fila 48) */
	static inline var TILE_SPARK = 28;
	static inline var INSET = 0.5 / 2048;
	static inline var MAX_SPARKS = 40;

	var world : World;
	var atlas : h3d.mat.Texture;
	var rain : QuadPrim;
	var rainMesh : h3d.scene.Mesh;
	var scroll : h3d.shader.UVDelta;
	var spark : QuadPrim;
	var sparkMesh : h3d.scene.Mesh;
	var sparks : Array<Spark> = [];

	/** la vuelta en curso: su centro, la columna por la que va y los corazones encontrados (x, y, z sin envolver) */
	var scanX = 0;
	var scanY = 0;
	var scanAt = -1;
	var found : Array<Int> = [];
	/** los de la ultima vuelta, y las columnas de lluvia: x, y, z de abajo y z de la nube */
	var hearts : Array<Int> = [];
	var columns : Array<Int> = [];
	/** el centro de la vuelta que ha hecho las columnas: la malla sigue al jugador al dar la vuelta al planeta */
	var rainX = 0;
	var rainY = 0;
	var fall = 0.;

	public function new( world : World, atlas : h3d.mat.Texture ) {
		this.world = world;
		this.atlas = atlas;
	}

	/** trazos de lluvia de 32 x 96, repetidos: cada uno con su largo y su fuerza */
	static function rainTexture() : h3d.mat.Texture {
		var w = 32, h = 96;
		var px = hxd.Pixels.alloc(w, h, RGBA);
		px.clear(0x00B4CAF6);
		var r = new hxd.Rand(55);
		for( i in 0...DROPS ) {
			var x = r.random(w), y = r.random(h), len = 12 + r.random(16), pow = 110 + r.random(120);
			for( k in 0...len ) {
				// se apaga hacia arriba: la cola del trazo
				var a = Std.int(pow * (1 - k / len));
				px.setPixel(x, (y + h - k) % h, (a << 24) | 0xB4CAF6);
			}
		}
		var t = h3d.mat.Texture.fromPixels(px);
		px.dispose();
		t.wrap = Repeat;
		t.filter = Nearest;
		return t;
	}

	function makeMesh( prim : QuadPrim, tex : h3d.mat.Texture, ?shader : hxsl.Shader ) : h3d.scene.Mesh {
		var mat = h3d.mat.Material.create(tex);
		mat.shadows = false;
		mat.mainPass.enableLights = false;
		mat.mainPass.culling = None;
		if( shader != null ) mat.mainPass.addShader(shader);
		mat.mainPass.addShader(new h3d.shader.VertexColorAlpha());
		mat.mainPass.addShader(world.sky.fog);
		mat.blendMode = Alpha;
		mat.mainPass.depthWrite = false;
		mat.mainPass.setPassName("alpha");
		return new h3d.scene.Mesh(prim, mat, world.root);
	}

	/** un trozo de la vuelta: COLUMNS columnas de la ventana alrededor del jugador */
	function scan( eyeX : Float, eyeY : Float ) {
		var heart = world.paletteId(BAzureStormHeart);
		if( heart < 0 ) {
			if( hearts.length > 0 ) {
				hearts = [];
				rebuild();
			}
			scanAt = -1;
			return;
		}
		// en un planeta mas pequeno que la ventana, cada columna una sola vez
		var side = 2 * WINDOW < world.size ? 2 * WINDOW : world.size;
		if( scanAt < 0 ) {
			scanAt = 0;
			scanX = Math.floor(eyeX) - (side >> 1);
			scanY = Math.floor(eyeY) - (side >> 1);
			found = [];
		}
		var end = scanAt + COLUMNS;
		if( end > side * side ) end = side * side;
		for( i in scanAt...end ) {
			var x = scanX + i % side, y = scanY + Std.int(i / side);
			// el mas alto de la columna: los de debajo no cambian la lluvia
			var z = World.HEIGHT - 1, col = @:privateAccess (world.wrapC(x) + world.wrapC(y) * world.size) << WorldData.ZBITS;
			while( z > 0 && @:privateAccess world.cell(col | z) != heart ) z--;
			if( z == 0 ) continue;
			found.push(x);
			found.push(y);
			found.push(z);
		}
		scanAt = end;
		if( end < side * side ) return;
		scanAt = -1;
		hearts = found;
		rainX = scanX + (side >> 1);
		rainY = scanY + (side >> 1);
		rebuild();
	}

	/** las columnas de lluvia de los corazones encontrados; la malla solo si han cambiado */
	function rebuild() {
		var cloud = world.paletteId(BAzureStormCloud);
		var out = [];
		if( cloud >= 0 && hearts.length > 0 ) {
			// por columna, el corazon mas alto que le llega (0: ninguno), en una tabla alrededor de los corazones
			var x0 = hearts[0], x1 = x0, y0 = hearts[1], y1 = y0, i = 0;
			while( i < hearts.length ) {
				if( hearts[i] < x0 ) x0 = hearts[i] else if( hearts[i] > x1 ) x1 = hearts[i];
				if( hearts[i + 1] < y0 ) y0 = hearts[i + 1] else if( hearts[i + 1] > y1 ) y1 = hearts[i + 1];
				i += 3;
			}
			x0 -= REACH;
			y0 -= REACH;
			var wide = x1 + REACH + 1 - x0, tall = y1 + REACH + 1 - y0;
			var top = new haxe.ds.Vector<Int>(wide * tall);
			for( k in 0...top.length ) top[k] = 0;
			i = 0;
			while( i < hearts.length ) {
				var hx = hearts[i], hy = hearts[i + 1], hz = hearts[i + 2];
				i += 3;
				for( dy in -REACH...REACH + 1 )
					for( dx in -REACH...REACH + 1 ) {
						if( dx * dx + dy * dy > REACH * REACH ) continue;
						var key = hx + dx - x0 + (hy + dy - y0) * wide;
						if( top[key] < hz ) top[key] = hz;
					}
			}
			for( key in 0...top.length ) {
				var hz = top[key];
				if( hz == 0 ) continue;
				var x = x0 + key % wide, y = y0 + Std.int(key / wide);
				// la nube de tormenta mas baja, del corazon para abajo
				var z = -1;
				for( dz in 0...DEPTH + 1 )
					if( hz - dz > 0 && world.voxel(x, y, hz - dz) == cloud ) z = hz - dz;
				if( z <= 1 || world.voxel(x, y, z - 1) != 0 ) continue;
				// una columna de cada dos: una lluvia ligera
				if( hash(x, y) >> 12 & 1 == 0 ) continue;
				var low = z - 1;
				while( low > 0 && !stops(x, y, low - 1) ) low--;
				out.push(x);
				out.push(y);
				out.push(low);
				out.push(z);
			}
		}
		var same = out.length == columns.length;
		if( same )
			for( k in 0...out.length )
				if( out[k] != columns[k] ) {
					same = false;
					break;
				}
		if( same ) return;
		columns = out;
		buildRain();
	}

	/** lo que para la lluvia: un bloque lleno o un liquido (las hierbas y las flores, no) */
	function stops( x : Int, y : Int, z : Int ) : Bool {
		var b = world.block(x, y, z);
		return b != null && (b.hasProp(PCollide) || b.hasFlag(BFLiquid) || !b.hasFlag(BFNoCollide));
	}

	static inline function hash( x : Int, y : Int ) : Int {
		var h = x * 73856093 ^ y * 19349663;
		return (h ^ (h >>> 13)) & 0x7FFFFFFF;
	}

	function buildRain() {
		var n = columns.length >> 2;
		if( n == 0 ) {
			if( rainMesh != null ) rainMesh.visible = false;
			if( rain != null ) rain.quads = 0;
			return;
		}
		if( rain == null ) rain = new QuadPrim();
		rain.reserve(n);
		rain.bounds.empty();
		var o = 0, i = 0;
		while( i < columns.length ) {
			var x = columns[i], y = columns[i + 1], z0 = columns[i + 2], z1 = columns[i + 3];
			i += 4;
			var h = hash(x, y);
			// en diagonal, una u otra segun la columna; cada una con su trozo de textura
			var x0 = (h & 1) == 0 ? x + 0. : x + 1., x1 = (h & 1) == 0 ? x + 1. : x + 0.;
			var u = ((h >> 1) & 31) / 32, v0 = ((h >> 6) & 63) / 64;
			var v1 = v0 + (z1 - z0) / TILE_H;
			o = rain.vertex(o, x0, y, z0, 0, 1, u, v1, 1, 1, 1, RAIN_ALPHA);
			o = rain.vertex(o, x1, y + 1, z0, 0, 1, u + 1, v1, 1, 1, 1, RAIN_ALPHA);
			o = rain.vertex(o, x0, y, z1, 0, 1, u, v0, 1, 1, 1, RAIN_ALPHA);
			o = rain.vertex(o, x1, y + 1, z1, 0, 1, u + 1, v0, 1, 1, 1, RAIN_ALPHA);
		}
		rain.quads = n;
		rain.dirty = true;
		if( rainMesh == null ) {
			scroll = new h3d.shader.UVDelta(0, 0);
			rainMesh = makeMesh(rain, rainTexture(), scroll);
		}
		rainMesh.visible = true;
	}

	function addSpark( x : Float, y : Float, z : Float, size : Float ) {
		if( sparks.length >= MAX_SPARKS || world.voxel(Math.floor(x), Math.floor(y), Math.floor(z)) != 0 ) return;
		sparks.push({ x : x, y : y, z : z, size : size, rot : Math.random() * Math.PI * 2, age : 0., life : 3 + Math.random() * 4 });
	}

	static inline function around( r : Float ) return (Math.random() - 0.5) * 2 * r;

	/** una descarga al jugador: chispas a su alrededor */
	public function zap( px : Float, py : Float, pz : Float ) {
		for( i in 0...5 ) addSpark(px + around(1.2), py + around(1.2), pz + 0.3 + Math.random() * 1.6, 0.18 + Math.random() * 0.15);
	}

	/** dt en tmod (30 por segundo); (eyeX, eyeY, eyeZ): el jugador */
	public function update( dt : Float, cam : h3d.Camera, eyeX : Float, eyeY : Float, eyeZ : Float ) {
		scan(eyeX, eyeY);
		if( rainMesh != null && rainMesh.visible ) {
			fall = (fall + FALL * dt / TILE_H) % 1;
			scroll.uvDelta.set(0, -fall);
			var s = world.size;
			rainMesh.x = s * Math.round((eyeX - rainX) / s);
			rainMesh.y = s * Math.round((eyeY - rainY) / s);
		}
		// chispas: debajo de las nubes (unas 2 por segundo entre todas) y en el aire junto a un corazon a la vista
		if( columns.length > 0 && Math.random() < dt / 14 ) {
			var c = Std.random(columns.length >> 2) << 2;
			addSpark(columns[c] + Math.random(), columns[c + 1] + Math.random(), columns[c + 3] - 0.35, 0.5 + Math.random() * 0.6);
		}
		if( hearts.length > 0 && Math.random() < dt / 3 ) {
			var c = Std.random(Std.int(hearts.length / 3)) * 3;
			addSpark(hearts[c] + 0.5 + around(1.4), hearts[c + 1] + 0.5 + around(1.4), hearts[c + 2] + 0.5 + around(1.4), 0.2 + Math.random() * 0.2);
		}
		var k = 0;
		while( k < sparks.length ) {
			sparks[k].age += dt;
			if( sparks[k].age >= sparks[k].life ) {
				sparks[k] = sparks[sparks.length - 1];
				sparks.pop();
			} else
				k++;
		}
		drawSparks(cam, eyeX, eyeY);
	}

	/** las chispas, de cara a la camara, parpadeando */
	function drawSparks( cam : h3d.Camera, eyeX : Float, eyeY : Float ) {
		if( sparks.length == 0 ) {
			if( sparkMesh != null ) sparkMesh.visible = false;
			return;
		}
		if( spark == null ) {
			spark = new QuadPrim();
			spark.reserve(MAX_SPARKS);
		}
		var fwd = cam.target.sub(cam.pos);
		fwd.normalize();
		var right = fwd.cross(new h3d.Vector(0, 0, 1));
		right.normalize();
		var up = right.cross(fwd);
		up.normalize();
		spark.bounds.empty();
		var o = 0, s = world.size;
		var tu = (TILE_SPARK & 63) / 64, tv = 48 / 64;
		for( p in sparks ) {
			var a = Math.random() < 0.25 ? 0.35 : 1.;
			var x = p.x + s * Math.round((eyeX - p.x) / s), y = p.y + s * Math.round((eyeY - p.y) / s);
			var c = Math.cos(p.rot), sn = Math.sin(p.rot);
			for( q in 0...4 ) {
				var sx = (q & 1) == 0 ? -p.size : p.size, sy = (q & 2) == 0 ? -p.size : p.size;
				var ox = c * sx - sn * sy, oy = sn * sx + c * sy;
				o = spark.vertex(o, x + right.x * ox + up.x * oy, y + right.y * ox + up.y * oy, p.z + right.z * ox + up.z * oy, -fwd.x, -fwd.y,
					tu + ((q & 1) == 0 ? INSET : 1 / 64 - INSET), tv + ((q & 2) == 0 ? 1 / 64 - INSET : INSET), 1.4, 1.4, 1.4, a);
			}
		}
		spark.quads = sparks.length;
		spark.dirty = true;
		if( sparkMesh == null ) sparkMesh = makeMesh(spark, atlas);
		sparkMesh.visible = true;
	}

	/** Dev: corazones encontrados, columnas de lluvia, chispas y lo que cuesta un trozo de vuelta (ms por imagen) */
	public function devInfo() : String {
		var t0 = haxe.Timer.stamp();
		for( _ in 0...100 ) scan(rainX, rainY);
		var ms = Math.round((haxe.Timer.stamp() - t0) * 1000) / 100;
		return "storm hearts=" + Std.int(hearts.length / 3) + " rain=" + (columns.length >> 2) + " sparks=" + sparks.length + " scan=" + ms + "ms";
	}

	public function dispose() {
		if( rainMesh != null ) {
			rainMesh.material.texture.dispose();
			rainMesh.remove();
			rainMesh = null;
		}
		if( sparkMesh != null ) {
			sparkMesh.remove();
			sparkMesh = null;
		}
		if( rain != null ) rain.dispose();
		if( spark != null ) spark.dispose();
		rain = spark = null;
		sparks = [];
		hearts = [];
		columns = [];
	}
}
