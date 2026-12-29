import Common;

private class Puff {
	public var x : Float;
	public var y : Float;
	public var z : Float;
	public var vx : Float;
	public var vy : Float;
	public var vz : Float;
	public var age = 0.;
	public var life : Float;
	public var size0 : Float;
	public var size1 : Float;
	public var alpha : Float;
	public var rot : Float;
	public var vrot : Float;
	public var tile : Int;
	public var light : Float;
	public function new() {}
}

/**
 * Cuatro vertices por bocanada (posicion, normal, uv y color con alfa) en un FloatBuffer y un buffer de la tarjeta que se quedan
 * de una imagen a otra, con los indices de cuadros compartidos de Heaps (como SnowPrim)
 */
private class SmokePrim extends h3d.prim.Primitive {
	public static inline var STRIDE = 12;
	static var format : hxd.BufferFormat;
	public var data = new hxd.FloatBuffer();
	public var quads = 0;
	public var dirty = false;
	public var bounds = new h3d.col.Bounds();
	var maxQuads : Int;

	public function new( maxQuads : Int ) {
		this.maxQuads = maxQuads;
		data.grow(maxQuads * 4 * STRIDE);
	}

	override function alloc( engine : h3d.Engine ) {
		dispose();
		// DirectX exige la entrada 'normal' del shader aunque no se use (OpenGL la descarta)
		if( format == null ) format = hxd.BufferFormat.POS3D.append("normal", DVec3).append("uv", DVec2).append("color", DVec4);
		buffer = new h3d.Buffer(maxQuads * 4, format, [Dynamic]);
		dirty = true;
	}

	override function render( engine : h3d.Engine ) {
		if( quads == 0 ) return;
		if( buffer == null || buffer.isDisposed() ) alloc(engine);
		if( dirty ) {
			buffer.uploadFloats(data, 0, quads * 4);
			dirty = false;
		}
		engine.renderQuadBuffer(buffer, 0, quads * 2);
	}

	override function triCount() return quads * 2;

	override function vertexCount() return quads * 4;

	override function getBounds() return bounds;
}

/**
 * Humo de la Fournaise (anadido del port): bocanadas que suben de los Fumoirs (BEmberSmoker: de vez en cuando una racha de humo
 * blanco, cada uno a su ritmo) y de las Fumerolles (BEmberFumarole: sin parar, gris amarillento). Cada bocanada es un cuadrado de
 * la escena 3D de cara a la camara con la casilla de humo del atlas (fila 50), que sube, se mece, crece y se desvanece; no empuja
 * ni dana. Las fuentes son esos bloques con aire encima a menos de RANGE bloques del jugador, buscadas cada segundo, en cualquier
 * planeta que los tenga (un Fumoir puesto por el jugador tambien echa humo).
 */
class Smoke {

	static inline var MAX = 700;
	static inline var RANGE = 22;
	static inline var RANGE_Z = 16;
	/** casillas del atlas: la bocanada blanca del Fumoir y la amarillenta de la Fumerolle */
	static inline var TILE_SMOKER = 21 + 50 * 64;
	static inline var TILE_FUMAROLE = 22 + 50 * 64;
	/** medio texel: la casilla no toma el borde de la vecina */
	static inline var INSET = 0.5 / 2048;

	var world : World;
	var atlas : h3d.mat.Texture;
	var mesh : h3d.scene.Mesh;
	var prim : SmokePrim;
	var puffs : Array<Puff> = [];
	/** fuentes: x, y, z, tipo (0 Fumoir, 1 Fumerolle) */
	var sources : Array<Int> = [];
	var scanAge = 1e9;
	/** tiempo en tmod (30 por segundo) */
	var t = 0.;

	public function new( world : World, atlas : h3d.mat.Texture ) {
		this.world = world;
		this.atlas = atlas;
	}

	function makeMesh() {
		prim = new SmokePrim(MAX);
		var mat = h3d.mat.Material.create(atlas);
		mat.shadows = false;
		mat.mainPass.enableLights = false;
		mat.mainPass.culling = None;
		mat.mainPass.addShader(new h3d.shader.VertexColorAlpha());
		mat.mainPass.addShader(world.sky.fog);
		mat.blendMode = Alpha;
		mat.mainPass.depthWrite = false;
		mat.mainPass.setPassName("alpha");
		mesh = new h3d.scene.Mesh(prim, mat, world.root);
	}

	/** las fuentes alrededor del jugador (x, y sin envolver: junto a el) */
	function scan( eyeX : Float, eyeY : Float, eyeZ : Float ) {
		sources = [];
		var smoker = world.paletteId(BEmberSmoker), fumarole = world.paletteId(BEmberFumarole);
		if( (smoker < 0 && fumarole < 0) || eyeZ >= World.SHIP_Z - 1 ) return;
		var cx = Math.floor(eyeX), cy = Math.floor(eyeY), cz = Math.floor(eyeZ);
		var z0 = cz - RANGE_Z, z1 = cz + RANGE_Z;
		if( z0 < 1 ) z0 = 1;
		if( z1 > World.HEIGHT - 2 ) z1 = World.HEIGHT - 2;
		for( y in cy - RANGE...cy + RANGE + 1 )
			for( x in cx - RANGE...cx + RANGE + 1 )
				for( z in z0...z1 + 1 ) {
					var id = world.voxel(x, y, z);
					if( (id != smoker && id != fumarole) || world.voxel(x, y, z + 1) != 0 ) continue;
					sources.push(x);
					sources.push(y);
					sources.push(z);
					sources.push(id == smoker ? 0 : 1);
				}
	}

	/** un numero fijo por bloque: cada Fumoir tiene su ritmo */
	static inline function hash( x : Int, y : Int, z : Int ) : Int {
		var h = x * 73856093 ^ y * 19349663 ^ z * 83492791;
		return (h ^ (h >>> 13)) & 0x7FFFFFFF;
	}

	function spawn( x : Int, y : Int, z : Int, fumarole : Bool ) {
		if( puffs.length >= MAX ) return;
		var p = new Puff();
		p.x = x + 0.3 + Math.random() * 0.4;
		p.y = y + 0.3 + Math.random() * 0.4;
		p.z = z + 1.05;
		p.vx = (Math.random() - 0.5) * 0.012;
		p.vy = (Math.random() - 0.5) * 0.012;
		p.vz = fumarole ? 0.035 + Math.random() * 0.015 : 0.06 + Math.random() * 0.03;
		p.life = fumarole ? 70 + Math.random() * 40 : 55 + Math.random() * 35;
		p.size0 = fumarole ? 0.22 : 0.3;
		p.size1 = fumarole ? 0.75 + Math.random() * 0.3 : 0.9 + Math.random() * 0.4;
		p.alpha = fumarole ? 0.5 : 0.7;
		p.rot = Math.random() * Math.PI * 2;
		p.vrot = (Math.random() - 0.5) * 0.03;
		p.tile = fumarole ? TILE_FUMAROLE : TILE_SMOKER;
		p.light = Math.min(1.2, world.lightAt(x, y, z + 1) / World.LBASE);
		puffs.push(p);
	}

	/** dt en tmod (30 por segundo); (eyeX, eyeY, eyeZ): el jugador */
	public function update( dt : Float, cam : h3d.Camera, eyeX : Float, eyeY : Float, eyeZ : Float ) {
		t += dt;
		scanAge += dt;
		if( scanAge >= 30 ) {
			scanAge = 0;
			scan(eyeX, eyeY, eyeZ);
		}
		// las fuentes: la Fumerolle, unas 3 bocanadas por segundo; el Fumoir, una racha de 1,5 s (unas 10) cada 7 a 13 s
		var i = 0;
		while( i < sources.length ) {
			var x = sources[i], y = sources[i + 1], z = sources[i + 2], kind = sources[i + 3];
			i += 4;
			if( kind == 1 ) {
				if( Math.random() < dt / 10 ) spawn(x, y, z, true);
			} else {
				var h = hash(x, y, z);
				var period = 210 + (h % 180);
				if( (t + h) % period < 45 && Math.random() < dt / 4.5 ) spawn(x, y, z, false);
			}
		}
		var k = 0;
		while( k < puffs.length ) {
			var p = puffs[k];
			p.age += dt;
			if( p.age >= p.life ) {
				puffs[k] = puffs[puffs.length - 1];
				puffs.pop();
				continue;
			}
			// sube cada vez mas despacio y se lo lleva un poco el viento
			p.x += (p.vx + 0.006) * dt;
			p.y += (p.vy + 0.003) * dt;
			p.z += p.vz * dt;
			p.vz *= Math.pow(0.985, dt);
			p.rot += p.vrot * dt;
			k++;
		}
		if( puffs.length == 0 ) {
			if( mesh != null ) mesh.visible = false;
			return;
		}
		if( mesh == null ) makeMesh();
		mesh.visible = true;

		var fwd = cam.target.sub(cam.pos);
		fwd.normalize();
		var right = fwd.cross(new h3d.Vector(0, 0, 1));
		right.normalize();
		var up = right.cross(fwd);
		up.normalize();
		var d = prim.data, o = 0;
		var bounds = prim.bounds;
		bounds.empty();
		var s = world.size;
		for( p in puffs ) {
			var f = p.age / p.life;
			var size = p.size0 + (p.size1 - p.size0) * Math.sqrt(f);
			// aparece en el primer 10 % y se va desvaneciendo
			var a = p.alpha * (f < 0.1 ? f / 0.1 : Math.pow((1 - f) / 0.9, 1.3));
			var x = p.x + s * Math.round((eyeX - p.x) / s), y = p.y + s * Math.round((eyeY - p.y) / s);
			var c = Math.cos(p.rot), sn = Math.sin(p.rot);
			var tu = (p.tile & 63) / 64, tv = (p.tile >> 6) / 64;
			for( q in 0...4 ) {
				var sx = (q & 1) == 0 ? -size : size, sy = (q & 2) == 0 ? -size : size;
				var ox = c * sx - sn * sy, oy = sn * sx + c * sy;
				var vx = x + right.x * ox + up.x * oy, vy = y + right.y * ox + up.y * oy, vz = p.z + right.z * ox + up.z * oy;
				d[o] = vx;
				d[o + 1] = vy;
				d[o + 2] = vz;
				d[o + 3] = -fwd.x;
				d[o + 4] = -fwd.y;
				d[o + 5] = -fwd.z;
				d[o + 6] = tu + ((q & 1) == 0 ? INSET : 1 / 64 - INSET);
				d[o + 7] = tv + ((q & 2) == 0 ? 1 / 64 - INSET : INSET);
				d[o + 8] = p.light;
				d[o + 9] = p.light;
				d[o + 10] = p.light;
				d[o + 11] = a;
				o += SmokePrim.STRIDE;
				bounds.addPos(vx, vy, vz);
			}
		}
		prim.quads = puffs.length;
		// se sube al dibujarla (SmokePrim.render)
		prim.dirty = true;
	}

	/** Dev: cuantas fuentes y bocanadas hay */
	public function devInfo() : String {
		return "smoke sources=" + (sources.length >> 2) + " puffs=" + puffs.length;
	}

	public function dispose() {
		if( mesh != null ) {
			mesh.remove();
			mesh = null;
			prim = null;
		}
		puffs = [];
		sources = [];
	}
}
