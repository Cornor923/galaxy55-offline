import World.ChunkMesh;

/**
 * Renderer del juego (anadido del port): el de Heaps (h3d.scene.fwd.Renderer) con la pasada opaca ordenada de cerca a lejos.
 * Heaps solo agrupa esa pasada por material (SortByMaterial: capa, shader, textura) y dentro de cada grupo deja el orden de la
 * escena, el de creacion de las mallas: los trozos del planeta (terreno, hojas) salian en un orden cualquiera, y los lejanos que
 * un trozo cercano iba a tapar se pintaban antes y se calculaban enteros (niebla, textura) para nada. Un planeta con muchas hojas
 * (Arboleda: 530 000 triangulos de hojas a la vista, los pixeles de varias capas de hojas encima unos de otros) lo pagaba. Ahora
 * dentro de cada grupo van primero los trozos mas cercanos a la camara (ChunkMesh.key, que calcula World.cullChunks), asi la prueba
 * de profundidad descarta lo de detras antes de pintarlo. Mismas mallas, mismos materiales y mismo resultado: solo cambia el orden.
 * Solo los trozos del mundo tienen clave (ChunkMesh); el resto de los objetos tiene 0 y va primero dentro de su grupo, como antes
 * (orden estable).
 * --nochunksort lo desactiva, para comparar.
 */
class GameRenderer extends h3d.scene.fwd.Renderer {

	/** mas que cualquier distancia (World.VIEW_RADIUS 180, una vuelta entera del planeta) */
	static inline var CUTOUT = 1e6;

	public static var sortChunks = Sys.args().indexOf("--nochunksort") < 0;

	/** los ojos estan dentro del agua (GameView.updateLiquidView) */
	public static var eyesInWater = false;

	override function renderPass( p : h3d.pass.Output, passes : h3d.pass.PassList, ?sort : h3d.pass.PassList -> Void ) {
		if( sort == null && sortChunks && p == defaultPass ) sort = nearToFar;
		else if( sort == backToFront ) sort = farToNear;
		p.draw(passes, sort);
	}

	/** la capa de una malla en la pasada "alpha": las caras de cristal o de hielo que quedan detras del agua, antes que ella (World.ALPHA_BEFORE) */
	static function layerOf( p : h3d.pass.PassObject, m : ChunkMesh ) : Int {
		return m == null || m.side == ChunkMesh.NO_SIDE || (m.side == ChunkMesh.WATER_SIDE) == eyesInWater ? p.pass.layer : p.pass.layer - World.ALPHA_BEFORE;
	}

	/**
	 * La pasada "alpha", por capa y de lejos a cerca, como Heaps (Renderer.depthSort), pero con la distancia de cada trozo del mundo:
	 * todos estan en la misma posicion (sus vertices son absolutos), y para Heaps valian lo mismo
	 */
	function farToNear( passes : h3d.pass.PassList ) {
		var cam = ctx.camera.m;
		for( p in passes ) {
			var m = Std.downcast(p.obj, ChunkMesh), d : Float;
			if( m != null ) d = m.key;
			else {
				// los demas objetos, que nunca comparten capa con los trozos: la misma cuenta que Heaps (z / w, y al reves si su centro queda
				// detras de la camara), para que salgan en el orden de siempre
				var t = p.obj.getAbsPos();
				var z = t._41 * cam._13 + t._42 * cam._23 + t._43 * cam._33 + cam._43;
				var w = t._41 * cam._14 + t._42 * cam._24 + t._43 * cam._34 + cam._44;
				d = Math.max(w > 0 ? z / w : -z / w, -CUTOUT / 4);
			}
			// la clave: la capa y, dentro, lo lejano antes
			p.depth = layerOf(p, m) * CUTOUT - d;
		}
		passes.sort(function( a, b ) return a.depth < b.depth ? -1 : (a.depth > b.depth ? 1 : 0));
	}

	/** SortByMaterial (capa, shader, textura) mas el modo de caras, y dentro de cada grupo de cerca a lejos */
	function nearToFar( passes : h3d.pass.PassList ) {
		for( p in passes ) {
			var m = Std.downcast(p.obj, ChunkMesh);
			// la clave: distancia, mas CUTOUT si descarta pixeles (va despues de lo opaco)
			p.depth = m == null ? 0. : m.key + (m.cutout ? CUTOUT : 0.);
		}
		passes.sort(function( a, b ) {
			if( a.pass.layer != b.pass.layer ) return a.pass.layer - b.pass.layer;
			var ka = a.depth >= CUTOUT, kb = b.depth >= CUTOUT;
			if( ka != kb ) return ka ? 1 : -1;
			if( a.shader.id != b.shader.id ) return a.shader.id - b.shader.id;
			if( a.texture != b.texture ) return a.texture - b.texture;
			var ca = a.pass.culling.getIndex(), cb = b.pass.culling.getIndex();
			if( ca != cb ) return ca - cb;
			return a.depth < b.depth ? -1 : (a.depth > b.depth ? 1 : 0);
		});
	}
}
