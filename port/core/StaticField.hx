import Common;

/**
 * La electricidad estatica de los Corazones de tormenta de los Montes Azules (BFShock, anadido del port): un dano muy leve a quien
 * este a menos de Block.shockDist bloques, tambien a traves de otros bloques. La distancia es la que queda entre el cuerpo del
 * jugador y el bloque: con 2, hay como mucho un bloque en medio. El juego lo aplica cada EVERY ticks (GameView.updateLife) y el
 * servidor lo cuenta igual (ServerAnticheat)
 */
class StaticField {

	/** ticks entre dos descargas */
	public static inline var EVERY = 20.;
	/** el alcance mas grande de un bloque con BFShock (lo que se mira alrededor del cuerpo) */
	static inline var REACH = 2;
	/** medio ancho y alto del cuerpo del jugador */
	static inline var HALF = 0.3;
	static inline var TALL = 1.7;

	/** el dano de una descarga con los pies en (px, py, pz): el del Corazon mas fuerte al alcance, 0 si no hay */
	public static function at( w : WorldData, px : Float, py : Float, pz : Float ) : Float {
		if( pz >= WorldData.SHIP_Z - REACH || w.paletteId(BAzureStormHeart) < 0 ) return 0;
		var x0 = px - HALF, x1 = px + HALF, y0 = py - HALF, y1 = py + HALF, z0 = pz, z1 = pz + TALL;
		var max = 0.;
		for( z in Math.floor(z0) - REACH...Math.floor(z1) + REACH + 1 ) {
			if( z < 0 || z >= WorldData.HEIGHT ) continue;
			var dz = gap(z, z0, z1);
			for( y in Math.floor(y0) - REACH...Math.floor(y1) + REACH + 1 ) {
				var dy = gap(y, y0, y1);
				for( x in Math.floor(x0) - REACH...Math.floor(x1) + REACH + 1 ) {
					var b = w.block(x, y, z);
					if( b == null || b.shock <= max ) continue;
					var dx = gap(x, x0, x1);
					if( dx * dx + dy * dy + dz * dz < b.shockDist * b.shockDist ) max = b.shock;
				}
			}
		}
		return max;
	}

	/** lo que separa la celda c (de c a c + 1) del intervalo a..b */
	static inline function gap( c : Int, a : Float, b : Float ) : Float {
		return c > b ? c - b : (c + 1 < a ? a - c - 1 : 0.);
	}
}
