import Common;

private typedef Table = #if flash flash.Vector<Block> #else Array<Block> #end;

/** de donde sale la familia de bloques de un bloque (Block.resolveBlockFamily) */
enum BlockFamilyFrom {
	/** la que lleva en DataGen.BLOCKS (blockFamily), o la que le da Block.setBlockFamily */
	FFOwn;
	/** la de su bloque principal (getMain): giros, puertas abiertas, tierra con hierba... */
	FFMain;
	/** FStandard: no lleva ninguna. Un bloque que se mina no debe quedarse aqui (BlockFamiliesTool) */
	FFDefault;
}

enum BlockProp {
	PCanPick;
	PCollide;
	PRequireCharge;
	PLiquid;
	PLava;
	PTrack;
	PContainer;
	/** anadido del port: BFPlaceOver */
	PPlaceOver;
	/** anadido del port: BFSideContact */
	PSideContact;
	/** anadido del port: BFCushion */
	PCushion;
	/** anadido del port: BFSoftLand */
	PSoftLand;
	/** anadido del port: BFUnderwater */
	PUnderwater;
	/** anadido del port: BFWaterproof */
	PWaterproof;
	/** anadido del port: BFFlowproof */
	PFlowproof;
}

class Block {

	public var index : Int;
	var name : String;
	/** anadido del port: nombre propio en cada idioma (Names.ES, EN, FR: DataGen nameEs, nameEn, name); null = sin nombre propio */
	var ownNames : Array<String>;
	/** anadido del port: el nombre que se ve en cada idioma, el propio o el del bloque del que lo toma (baseOf); "-" = interno */
	var shownNames : Array<String>;
	public var type : BlockType;
	public var special : BlockFlag;
	public var flags : Array<BlockFlag>;

	public var k : BlockKind;
	public var tu : Int;
	public var td : Int;
	public var tlr : Int;

	public var shadeX : Float;
	public var shadeY : Float;
	public var shadeUp : Float;
	public var shadeDown : Float;

	public var props : haxe.EnumFlags<BlockProp>;

	public var covered : Block;
	public var uncover : Block;
	public var flip : Block;
	public var toggle : Block;
	public var propagate : Block;

	public var anchors : Int;
	public var magnets : Int;
	/**
	 * Anadido del port: tableau colgado de una pared (BFOnWall): cuartos de vuelta desde el primero de sus 4 bloques seguidos
	 * (-1: no lo es). La pared esta en WALL_DX/WALL_DY[wall] desde su celda
	 */
	public var wall : Int;
	public static var WALL_DX = [0, -1, 0, 1];
	public static var WALL_DY = [1, 0, -1, 0];
	/**
	 * Anadido del port: escalera (BFStair, Stair): cuartos de vuelta desde el primero de sus 4 bloques seguidos (-1: no lo es). Su
	 * respaldo (la parte alta) esta en WALL_DX/WALL_DY[stair] desde el centro de su celda; el escalon, en el lado contrario
	 */
	public var stair : Int;
	/**
	 * Anadido del port: panneau en bois (BFSign, Sign): su puesto entre sus 8 bloques seguidos (-1: no lo es). 0..3 colgado de una
	 * pared (con wall = el mismo giro), 4..7 sobre un pie con la espalda en WALL_DX/WALL_DY[sign - 4]. El primero es el del inventario
	 */
	public var sign : Int;

	/**
	 * dureza resuelta (la de DataGen.BLOCK_FAMILIES o el power propio del bloque, Block.resolveBlockFamily): un bloque se rompe en
	 * requiredPower x 1.25 s (HeroStats.mineSeconds); <= 0 no se rompe nunca. Los que no pasan por initBlocks la reciben de setBlockFamily
	 */
	public var requiredPower : Null<Float>;
	/** anadido del port: familia de bloques resuelta (DataGen.BLOCK_FAMILIES) y de donde sale; la carga que pide (PRequireCharge, quickBreaks) es la suya */
	public var blockFamily : BlockFamilyKind;
	public var blockFamilyFrom : BlockFamilyFrom;
	/** el bloque lleva un power propio en DataGen.BLOCKS: una excepcion a la dureza de su familia */
	public var powerOwn : Bool;
	/** precio base en créditos (los datos originales lo traen; el juego original lo usaba en la tienda ESCorp, web) */
	public var basePrice : Null<Int>;
	public var model : BlockModel;
	public var weight : Float;
	public var charge : ChargeKind;

	public var activable : Where;
	public var quickBreaks : Array<{ c : ChargeKind, v : Float }>;
	public var matter : Block;
	/** anadido del port: la planta que se ve dentro de este cubo de cristal (BFInBox), o null */
	public var inBox : Block;

	/** anadido del port: la unica agua que no lo rompe (BFWaterproof), o null: ninguna lo rompe */
	public var waterproofIn : BlockKind;
	/** anadido del port: la luz que da dentro del mar (BFWaterLight), o null */
	public var waterLight : BlockFlag;

	public var size : { x1 : Float, y1 : Float, z1 : Float, x2 : Float, y2 : Float, z2 : Float };

	var drop : Block;
	public var dropCount : Int;

	#if flash
	public var renderTag : Int;
	#end

	public var collide(get, never) : Bool;

	public function new(k) {
		this.k = k;
		props = new haxe.EnumFlags<BlockProp>();
		props.set(PCanPick);
		props.set(PCollide);
		shadeX = 0.8;
		shadeY = 0.68;
		shadeUp = 1;
		shadeDown = 0.5;
		weight = 1;
		anchors = 0;
		magnets = 7;
		wall = -1;
		stair = -1;
		sign = -1;
		blockFamily = FStandard;
		blockFamilyFrom = FFDefault;
		drop = this;
		dropCount = 1;
	}

	function get_collide() {
		return props.has(PCollide);
	}

	public function getMax(weight) {
		if( this.weight < 0 )
			return 0;
		if( this.weight == 0 )
			return weight;
		return Math.ceil(weight / this.weight);
	}

	public inline function hasProp(p) {
		return props.has(p);
	}

	public function hasFlag(f2) {
		for( f in flags )
			if( f == f2 )
				return true;
		return false;
	}

	public function getDropChance() { // 0-100
		for(f in flags)
			switch(f) {
				case BFDropChance(c) :
					return c;
				default :
			}
		return 100;
	}

	public function isTransparent() {
		return type != BTFull;
	}

	public function canOverride() {
		return hasFlag(BFDetail) || (hasProp(PLiquid) && !hasProp(PCanPick));
	}

	/** anadido del port: se pisa al poner, como canOverride, y suelta lo suyo (BFPlaceOver: hierba alta, sbelelebs) */
	public inline function placeOver() {
		return props.has(PPlaceOver);
	}

	/** anadido del port: planta sumergida (BFUnderwater): su celda cuenta como agua */
	public inline function underwater() {
		return props.has(PUnderwater);
	}

	/** anadido del port: ese liquido no lo rompe: ninguno (BFFlowproof), o el agua y la cascada, no la lava (BFWaterproof) */
	public inline function resists( liquid : Block ) {
		return props.has(PFlowproof) || (props.has(PWaterproof) && !liquid.hasProp(PLava) && (waterproofIn == null || waterproofIn == liquid.k));
	}

	/** anadido del port: la caja de una dalle: lo ancho de la celda y hasta tres cuartos de alto (un kube del editor con esa caja lleva BFFlowproof) */
	public static inline function slabSize( s : { x1 : Float, y1 : Float, z1 : Float, x2 : Float, y2 : Float, z2 : Float } ) {
		return s.x1 <= 0 && s.y1 <= 0 && s.x2 >= 1 && s.y2 >= 1 && s.z2 - s.z1 <= 0.75;
	}

	/** anadido del port: cura o hace dano tambien al tocarlo de lado, no solo al pisarlo (BFSideContact: cajas de plantas) */
	public inline function sideContact() {
		return props.has(PSideContact);
	}

	/**
	 * anadido del port: se atraviesa y amortigua la caida (BFCushion: el Corazon de nube de los Montes Azules). Dentro la caida no
	 * acelera: cada bloque atravesado borra un bloque de altura de caida (HeroStats.cushionFall, ServerAnticheat)
	 */
	public inline function cushion() {
		return props.has(PCushion);
	}

	/** anadido del port: electricidad estatica (BFShock): el dano y a cuantos bloques llega, 0 si no tiene (StaticField) */
	public var shock(default, null) = 0.;
	public var shockDist(default, null) = 0;

	/** anadido del port: el pequeno rebote de una caida fuerte sobre un Amortiguador (BFSoftLand) */
	public var bounce(default, null) = 0.;

	/** anadido del port: caer encima no hace dano (BFSoftLand: el Amortiguador) */
	public inline function softLand() {
		return props.has(PSoftLand);
	}

	public inline function hasAnchor( a : BlockFace ) {
		return anchors & Type.enumIndex(a) != 0;
	}

	public inline function hasMagnet( a : BlockFace ) {
		return magnets & Type.enumIndex(a) != 0;
	}

	public inline function canPut( a : BlockFace ) {
		return (anchors | magnets) & Type.enumIndex(a) != 0;
	}

	public function isSame( b : Block ) {
		if( b == null ) return index == 0;
		if( wall >= 0 && b.wall >= 0 && b.index - b.wall == index - wall ) return true;
		if( stair >= 0 && b.stair >= 0 && b.index - b.stair == index - stair ) return true;
		if( sign >= 0 && b.sign >= 0 && b.index - b.sign == index - sign ) return true;
		return b == this || covered == b || uncover == b || flip == b || toggle == b;
	}

	/** tableau (BFOnWall): el de sus 4 bloques que cuelga de la pared que esta en (dx, dy) desde su celda; null si no hay */
	public function onWall( dx : Int, dy : Int ) : Block {
		if( wall < 0 ) return null;
		for( t in 0...4 )
			if( WALL_DX[t] == dx && WALL_DY[t] == dy ) return all[index - wall + t];
		return null;
	}

	/** escalera (BFStair): el de sus 4 bloques que tiene el respaldo en el giro turn (0..3); null si no es una escalera */
	public function stairTurn( turn : Int ) : Block {
		if( stair < 0 ) return null;
		return all[index - stair + (turn & 3)];
	}

	/** panneau (BFSign): el de sus 8 bloques sobre un pie con la espalda en el giro turn (0..3); null si no es un panneau */
	public function signPost( turn : Int ) : Block {
		if( sign < 0 ) return null;
		return all[index - sign + 4 + (turn & 3)];
	}

	public function toString() {
		return index + "#" + Std.string(k);
	}

	public function getMain() {
		if( sign > 0 ) return all[index - sign].getMain();
		if( wall > 0 ) return all[index - wall].getMain();
		if( stair > 0 ) return all[index - stair].getMain();
		if( uncover != null ) return uncover.getMain();
		if( flip != null && flip.index < index ) return flip.getMain();
		if( toggle != null && toggle.index < index ) return toggle.getMain();
		return this;
	}

	public function getDrop() {
		if( !hasProp(PCanPick) ) return null;
		if( sign > 0 ) return all[index - sign].getDrop();
		if( wall > 0 ) return all[index - wall].getDrop();
		if( stair > 0 ) return all[index - stair].getDrop();
		if( uncover != null ) return uncover.getDrop();
		if( flip != null && flip.index < index ) return flip.getDrop();
		if( toggle != null && toggle.index < index ) return toggle.getDrop();
		if( drop == null ) return null;
		return { b : drop, count : dropCount };
	}

	public function getFlip( angle : Float ) {
		if( flip != null && Math.abs(Math.sin(angle)) > 0.5 )
			return flip;
		return this;
	}

	public function getHeight() {
		if( size != null )
			return size.z2;
		return 1;
	}

	/** anadido del port: nombre propio en ese idioma (Names.ES, EN, FR), sin el del bloque del que lo toma; null si no tiene */
	public function ownName( lang : Int ) : String {
		return ownNames == null ? null : ownNames[lang];
	}

	public function getName() {
		// los kubes del editor y los bloques de remplazo (anadidos despues de initBlocks) no tienen shownNames: su name
		var n = shownNames != null ? shownNames[Names.lang] : null;
		if( n == null || n == "" )
			n = this.name;
		if( n == null || n == "" ) {
			n = "#" + index;
			if( __unprotect__("mi") == "mi_" )
				n = Type.enumConstructor(k).substr(0, -1) + n;
		}
		return n;
	}


	// ------------------------ INIT --------------------------------------------------------------

	public static var all : Table = initBlocks();

	public static function get( b : BlockKind ) : Block return all[Type.enumIndex(b)];

	static function getTexture( b : Block, t : Array<Int> ) {
		if( t == null || t.length != 2 || (t[0] | t[1]) >>> 6 != 0 ) throw "Invalid tex " + Std.string(t) + " for " + b.k;
		return (t[1] << 6) | t[0];
	}

	static function initBlocks() {
		var blocks = new Table();
		for( c in Type.getEnumConstructs(BlockKind) ) {
			var k = #if flash Reflect.field(BlockKind,c) #else Type.createEnum(BlockKind,c) #end;
			var b = new Block(k);
			b.index = Type.enumIndex(k);
			blocks.push(b);
		}
		all = blocks;
		var fams = Data.getAllBlockFamilies();
		if( fams.length != Type.getEnumConstructs(BlockFamilyKind).length ) throw "DataGen.BLOCK_FAMILIES: una linea por BlockFamilyKind";
		for( i in 0...fams.length )
			if( Type.enumIndex(fams[i].id) != i ) throw "DataGen.BLOCK_FAMILIES: " + fams[i].id + " no esta en el orden de BlockFamilyKind";
		var bdata = Data.getBlocksData();
		for( b in blocks ) {
			var d = bdata[b.index];
			if( d == null ) throw "Missing block #" + b.k + " (" + b.index + ")";
			b.type = d.type;
			b.flags = d.flags;
			if( d.name != "-" )
				b.name = d.name;
			b.ownNames = [for( n in [d.nameEs, d.nameEn, d.name] ) n == null || n == "" || n == "-" ? null : n];
			var tex = if( d.texture.length > 0 ) getTexture(b, d.texture) else 0xFFF;
			b.tlr = b.tu = b.td = tex;
			if( d.texUp.length > 0 )
				b.tu = getTexture(b,d.texUp);
			if( d.texDown.length > 0 )
				b.td = getTexture(b, d.texDown);
			if( d.shadeX != null )
				b.shadeX = d.shadeX;
			if( d.shadeY != null )
				b.shadeY = d.shadeY;
			if( d.shadeUp != null )
				b.shadeUp = d.shadeUp;
			if( d.shadeDown != null )
				b.shadeDown = d.shadeDown;
			b.basePrice = d.basePrice;
			if( d.weight != null )
				b.weight = d.weight;
			if( d.matter != null )
				b.matter = Block.get(d.matter);
			else
				b.matter = b;
			for( f in d.flags )
				switch( f ) {
				case BFNoCollide:
					b.props.unset(PCollide);
				case BFModel(m):
					b.model = m;
				case BFCoverable:
					var next = blocks[b.index + 1];
					b.covered = next;
					next.uncover = b;
				case BFCover(k):
					var c = blocks[Type.enumIndex(k)];
					b.covered = c;
					c.uncover = b;
				case BFLiquid:
					b.props.unset(PCollide);
					b.props.set(PLiquid);
				case BFNoPick:
					b.props.unset(PCanPick);
				case BFDetail:
					// cambio del port: se apuntan y se rompen (hierbas, estalactitas de hielo; lo que dan esta en DataGen). En el
					// original BFDetail tambien quitaba PCanPick
					b.props.unset(PCollide);
				case BFFlip:
					var b2 = blocks[b.index + 1];
					b.flip = b2;
					b2.flip = b;
				case BFNoDrop:
					b.drop = null;
				case BFDropChance(c):
					// nothing
				case BFNoShade:
					// nothing
				case BFCantPut:
					b.anchors = 0;
					b.magnets = 0;
				case BFLight(_):
					b.special = f;
				case BFAnchor(a):
					b.anchors |= Type.enumIndex(a);
				case BFMagnet(m):
					if( b.magnets == 7 ) b.magnets = 0;
					b.magnets |= Type.enumIndex(m);
				case BFDrop(bt, count):
					b.drop = blocks[Type.enumIndex(bt)];
					b.dropCount = count == null ? 1 : count;
				case BFCharge(c):
					b.charge = c;
				case BFSize(x, y, z, x2, y2, z2):
					b.size = { x1 : x, y1 : y, z1 : z, x2 : x2, y2 : y2, z2 : z2 };
				case BFToggle(k):
					var b2 = blocks[Type.enumIndex(k)];
					b.toggle = b2;
					b2.toggle = b;
				case BFTextures(tids):
					var front = tids.length == 0 ? b.tlr : getTexture(b, [tids.shift(),tids.shift()]);
					var back = tids.length == 0 ? b.tlr : getTexture(b, [tids.shift(),tids.shift()]);
					var left = tids.length == 0 ? b.tlr : getTexture(b, [tids.shift(),tids.shift()]);
					var right = tids.length == 0 ? b.tlr : getTexture(b, [tids.shift(), tids.shift()]);
					b.tlr = (front << 12) | back;
					b.tu = (left << 12) | b.tu;
					b.td = (right << 12) | b.td;
				case BFActivable(w):
					b.activable = w;
				case BFTransform(_):
					b.drop = null;
				case BFPropagate(k):
					b.propagate = Block.get(k);
				case BFFallCopy:
					if( b.propagate == null ) b.propagate = b;
				case BFIsLava:
					b.props.set(PLava);
				case BFInBox(k):
					b.inBox = blocks[Type.enumIndex(k)];
				case BFTrack(_):
					b.props.set(PTrack);
				case BFContainer(_):
					b.props.set(PContainer);
				case BFOnWall(t):
					b.wall = t;
				case BFStair(t):
					b.stair = t;
				case BFPlaceOver:
					b.props.set(PPlaceOver);
				case BFSideContact:
					b.props.set(PSideContact);
				case BFCushion:
					b.props.set(PCushion);
				case BFSoftLand(v):
					b.props.set(PSoftLand);
					b.bounce = v;
				case BFShock(v, d):
					b.shock = v;
					b.shockDist = d;
				case BFSign(t):
					b.sign = t;
				case BFUnderwater:
					b.props.set(PUnderwater);
				case BFWaterproof(w):
					b.props.set(PWaterproof);
					b.waterproofIn = w;
				case BFFlowproof:
					b.props.set(PFlowproof);
				case BFWaterLight(_):
					b.waterLight = f;
				case BFAlpha(_), BFColor(_), BFDamage(_), BFSlippy, BFHeal(_), BFJump(_), BFNoOptimize, BFScroll(_):
					// nothing
				}
		}
		// la dureza y la carga, al final: la familia de un bloque puede ser la de su bloque principal (getMain), que necesita todas las banderas
		for( b in blocks ) resolveBlockFamily(b, bdata[b.index]);
		// anadido del port: un bloque sin nombre propio (variantes nevadas, giradas, abiertas; roca rota, lava que corre) lleva el
		// del bloque del que sale; el original solo nombraba lo que cabe en el inventario. Los internos se quedan con "-"
		for( b in blocks ) b.shownNames = [for( n in b.ownNames ) n == null ? "-" : n];
		for( b in blocks ) {
			if( b.k == BKubeEditor ) continue;
			for( l in 0...b.shownNames.length ) {
				var m = b, n = 0;
				while( m != null && m.shownNames[l] == "-" && n++ < 8 ) m = baseOf(m);
				if( m != null && m != b ) b.shownNames[l] = m.shownNames[l];
			}
		}
		return blocks;
	}

	/**
	 * Dureza (requiredPower) y carga (PRequireCharge, quickBreaks) de un bloque de DataGen.BLOCKS. Orden: su power propio (una
	 * excepcion: solo la dureza) > su blockFamily > la blockFamily de su bloque principal (getMain; su power no se hereda) > FStandard. matter
	 * no cuenta: es de otras cosas. Ver DataGen.BLOCK_FAMILIES para la tabla y como cambiarla
	 */
	static function resolveBlockFamily( b : Block, d : BlockData ) {
		var f = d.blockFamily, from = FFOwn;
		if( f == null ) {
			var m = b.getMain();
			var md = m == b ? null : Data.getBlocksData()[m.index];
			if( md != null && md.blockFamily != null ) {
				f = md.blockFamily;
				from = FFMain;
			} else {
				f = FStandard;
				from = FFDefault;
			}
		}
		applyBlockFamily(b, f, from, d.power);
	}

	static function applyBlockFamily( b : Block, f : BlockFamilyKind, from : BlockFamilyFrom, power : Null<Float> ) {
		var fd = Data.getBlockFamily(f);
		b.blockFamily = f;
		b.blockFamilyFrom = from;
		b.powerOwn = power != null;
		b.requiredPower = power != null ? power : fd.power;
		if( fd.charge != null ) {
			b.props.set(PRequireCharge);
			b.quickBreaks = [{ c : fd.charge, v : fd.chargeSpeed != null ? fd.chargeSpeed : 1. }];
		} else {
			if( b.hasProp(PRequireCharge) ) b.props.unset(PRequireCharge);
			b.quickBreaks = null;
		}
	}

	/** la familia de un bloque que no sale de DataGen.BLOCKS (kubes del editor, bloques de remplazo de SaveNames), sin power propio */
	public static function setBlockFamily( b : Block, f : BlockFamilyKind ) {
		applyBlockFamily(b, f, FFOwn, null);
	}

	/** anadido del port: bloque del que toma el nombre uno sin nombre propio, o null */
	public static function baseOf( b : Block ) : Block {
		// cubierto (nieve, hierba), girado o puerta abierta: el principal, como en getDrop
		var m = b.getMain();
		if( m != b ) return m;
		// lava que corre (BLava2-5): la fuente (las cascadas no se pueden apuntar)
		if( b.hasProp(PCanPick) )
			for( s in all ) if( s != b && s.propagate == b ) return s;
		// roca rota: lo que suelta siempre, si es un bloque (no las cargas ni las hierbas con suerte)
		var d = b.getDrop();
		if( d != null && d.b != b && d.b.charge == null && b.getDropChance() == 100 ) return d.b;
		// agua de cada planeta (oscura, helada): agua
		if( b.type == BTWater && b.k != BWater ) return get(BWater);
		return null;
	}

}
