package gen;

import Common;
import gen.Generator;

/** una bola de un banco de nubes de los Montes Azules (BiomeGenerator.azCloudBalls) */
typedef AzCloudBall = { x : Int, y : Int, z : Int, r : Float, ry : Float, rz : Float, rd : Float };

class BiomeGenerator extends Generator {
	
	static inline var EMPTY = Generator.EMPTY;
	static inline var BEDROCK = Generator.BEDROCK;
	static inline var WATER = Generator.WATER;
	
	static inline var CAVE = Generator.CAVE;
	
	static inline var ROCK = Generator.ROCK;
	static inline var SOIL = Generator.SOIL;
	
	static inline var HBITS = Generator.HBITS;
	static inline var HEIGHT = Generator.HEIGHT;

	override function initBiome(biome) {
		switch( biome ) {
		case BIAutumn:
			waterLevel = 32;
			globalScale = 2;
			
			Macro.generate({
				var t = 0.;
				t += addHeight(1, 1);
				t += addHeight(2, 0.5);
				t += addHeight(3, 0.333);
				t += addHeight(4, 0.25);
				t += addHeight(10, 0.4);
				addMulHeight(t, 0.5 / t);
				adjustHeight(1, 1);
				addMulHeight( -0.5, 2);
				
				fillHeight([ { v : -1., h : -32 }, {v : -0.7, h:0 }, { v : 0.2, h : 5 }, { v : 1.0, h : 92 }]);
				
				smoothHeight();
				smoothHeight();
				fillSoil(0.5);
				addHolesLater(4.5, [{ h : waterLevel, v : -0.8 },{ h : maxHeight, v : 0.5 }]);
				addCaves(1, 1, BBrokenRock);
				saveCaveMask();
				removeBlobs();
				smooth3DLater(smoothAgain);
				
				addHighForest();
				addBunker(BRock, 0.5);
				addSand(BAutumnStraw);
				addHerbs(BAutumnHerbs1, BAutumnHerbs2, 1.0, 1.0);
				addHerbs(BAutumnHerbs1, BAutumnHerbs2, 0.5, 1.5);
				addRandom(BPinkFlower, 10);
				addRandomUnderwater( BWood, 100 );
				addCaveCrystals(1.0, BBlueCrystalLight, BBlueCrystalDense, BBrokenRock);
				addMineralsRocks(1);
				
			});
		case BIMoon:
			waterLevel = 32;
			globalScale = 5;
			Macro.generate({
				addHeight(1, 1);
				addHeight(5, 0.15);
				addMulHeight(1, 0.5);
				fillHeight([ {v:0., h:-32}, {v:0.26, h:0}, {v:0.3, h:4}, {v:0.3, h:16}, {v:0.7, h:20}, {v:0.7, h:60}, {v:0.9, h:60}]);//, {v:0.9, h:50}, {v:1.2, h:52 } ]);
				smoothHeight();
				lowerChunks(70, 25);
				fillSoil(0);
				addHoles(6, [ { h : 20 + waterLevel, v : -0.8 }, { h : 55 + waterLevel, v : -0.5 }, { h : 60 + waterLevel, v : -1. } ]);
				addCaves(0.3, 1.5, BMoonBrokenRock);
				addCavePillars(BMoonRockColumn);
				addCaveChampi(BStainPurple);
				removeBlobs();
				addMoonTrees();
				addCliffBalls(75, BPurpleLeaves, BPinkLeaves);
				addBunker(BMoonRock, 2.5);
				addSand(BMoonSand);
				addHerbs(BMoonHerbs1, BMoonHerbs2, 2.0, 0.5);
				addHerbs(BMoonHerbs1, BMoonHerbs2, 0.5, 1.5);
				addRandomFun(makePilar(1, 5, BMoonLightColumn, BMoonLightDead), 8);
				addRandomFun(makePilar(1, 5, BMoonLightColumn, BMoonLight), 20);
				
				addCaveCrystals(1.0, BBlueCrystalLight, BBlueCrystalDense, BMoonBrokenRock);
				addMineralsRocks(1);

				addRandomUnderwater(BCoral2, 100);
			});
		case BIAcidForest:
			waterLevel = 32;
			globalScale = 3;
			Macro.generate({
				addHeight(1, 1);
				addHeight(4, 0.4);
				addHeight(4, 0.4);
				addHeight(4, 0.4);
				fillHeight([ { v : -1., h : -16 }, { v : 0.1, h : 0 }, { v : 1, h : 8 } ]);
				smoothHeight();
				smoothHeight();
				fillSoil(0);
				smooth3DLater(smoothAgain);
				addAcidTrees();
				
				addHerbs(BAcidHerb1, BAcidHerb2, 0.2, 2);
				replaceSomeBlocksLater(BAcidHerb2, BYellowPlant, 10);
				replaceSomeBlocksLater(BYellowPlant, BBluePlant, 20);
				
				var b = alloc(BCoral1);
				addRandomUnderwaterFun(function(x,y,z) {
					for(h in 0...rnd.random(4)+1)
						set(x,y,z+h, b);
				}, 50);
				
				removeBlobs();
			});
			
		case BIWinterPeaks:
			waterLevel = 32;
			globalScale = 5;
			Macro.generate( {
				var t = 0.;
				t += addHeight(1, 1);
				t += addHeight(2, 0.5);
				t += addHeight(3, 0.333);
				t += addHeight(4, 0.25);
				t += addHeight(10, 0.4);
				addMulHeight(t, 0.5 / t);
				adjustHeight(1, 1);
				addMulHeight( -0.5, 2);
				
				fillHeight([ { v : -1., h : -32 }, { v : -0.5, h : 0 }, { v : 0.7, h : 5 }, { v : 0.8, h : 32 }, { v : 1., h : 70 } ]);
				smoothHeight();
				smoothHeight();
				fillSoil(0);
				
				// los 10 agujeros uno detras de otro, cada uno repartido (anadido del port, ver Generator.jobs): mismo azar y orden
				spread(10, function(_) addHolesLater(2 + rnd.rand() * 2, [ { h : 34, v : -0.9 }, { h : 35, v : -0.7 } ], CAVE));
				addHolesLater(2, [ { h : 22, v : -0.8 }, { h : 24, v : -0.5 }, { h : 31, v : -0.6 }, { h : 33, v : -0.9 }, { h : 37, v : -1 } ], CAVE);
				
				smooth3DLater(smoothAgain);

				addCaves(2, 0.75, BWinterBrokenRock);
				addCaveCrystals(3.0, BBlueCrystalLight, BBlueCrystalDense, BWinterBrokenRock, CAVE);
				// version 6: 11 en vez de 4 (unos 80 de mineral por 10 000 columnas en vez de 30)
				addCaveMinerals(version >= 6 ? 11.0 : 4.0, 30,100);

				addCaveAccesses(30);
				saveCaveMask();
				
				removeBlobs();
				
				addWinterDetails();
				
				addBunker(BBlackIce, 0.15, BBlackIceLight);
				addHerbs(BWinterHerb1, BWinterHerb2, 1.5, 1.5);
				addHerbs(BWinterHerb2, BWinterHerb3, 1.0, 1.0);
				
				addRandomUnderwater(BIce, 5);

				replaceSomeBlocksLater(BWinterHerb2, BFreezerPlant, 12);
			});
		case BIMars:
			waterLevel = 16;
			globalScale = 2;
			Macro.generate( {
				var t = 0.;
				t += addHeight(1, 1);
				t += addHeight(2, 0.5);
				t += addHeight(3, 0.333);
				t += addHeight(4, 0.25);
				t += addHeight(10, 0.4);
				addMulHeight(t, 0.5 / t);
				adjustHeight(1, 1);
				addMulHeight( -0.5, 2);

				fillHeight([ { v : -1., h : -16 }, { v : -0.95, h : 0 }, { v : -0.8, h : 64 }, { v : 1., h : 75 }, { v : 1.12, h : 16 } ]);
				adjustMarsHeight();
				fillSoil(0);
				
				for( i in 0...100 )
					addHoles(3 + rnd.rand() * 3, [ { h : 16, v : -0.7 }, { h : 75, v : -0.8 }, { h : 75, v : -2. } ], EMPTY);
					
				// version 1: como mucho SMOOTH_PASSES * 2 pasadas (antes hasta que no cambiara nada)
				for( i in 0...Generator.SMOOTH_PASSES * 2 ) if( smooth3D(0, 32) == 0 ) break;
				
				addBunker(BMarsQuickSand, 0.5);
				
				addMarsDetails();
				addHerbs(BMarsHerb1, BMarsHerb2, 3.0, 2.0);
				addHerbs(BMarsHerb3, BMarsHerb2, 3.0, 2.0);
				
				addCaveMinerals(2.0, 12, 20, EMPTY);
				addCaveMinerals(1.0, 20, 60, EMPTY);
				addCaveMinerals(0.5, 70, 90, EMPTY);
				
				for(x in 0...size) // un peu lourd non ?
					for(y in 0...size)
						for(z in 0...60)
							if( get(x,y,z)==EMPTY )
								set(x,y,z, CAVE);
				saveCaveMask();
				
				removeBlobs();
			});
		
		case BIGrayHaven:
			// anadido del port: el planeta de los kubes de Gray Haven (agua 15 %, mesetas 15 %, bosque 50 %, llano 20 %)
			waterLevel = 32;
			globalScale = 2;
			Macro.generate({
				var t = 0.;
				t += addHeight(1, 1);
				t += addHeight(2, 0.5);
				t += addHeight(3, 0.333);
				t += addHeight(6, 0.15);
				addMulHeight(t, 0.5 / t);
				ghHeights();
				ghCuesta();
				ghSmooth();
				ghSmooth();
				fillSoil(0);
				ghTopsoil();
				ghLakeBed();
				addCaves(0.6, 1, BGrayHavenRocks);
				ghCaveRoof();
				ghCaveEntrances();
				ghCaveGlow();
				ghEtherium();
				addCaveMinerals(0.3, 5, 60);
				saveCaveMask();
				removeBlobs();
				addMineralsRocks(1);
				addSand(BGrayHavenSand);
				ghForestMask();
				ghSoilCover();
			});

		case BIHollows:
			// anadido del port: los Treefonds, planeta caverna. Superficie suave (mar poco profundo, llanos, monticulos de tierra,
			// colinas bajas) alta (el mar a 57: sitio para dos pisos de salas debajo), grandes salas unidas por galerias en pendiente
			// suave, con 6 bloques de roca como poco bajo el suelo y bajo el fondo del mar, entradas lejos del agua. Sin las galerias
			// del original (addCaves): con el mar a 57 bajaban en pozos de un piso a otro. Lo que vive en las grutas (pilares,
			// Racinieres, concreciones, plantas, tierra en el suelo) va al final, en stageDecor (hoDecor): nada lo corta
			waterLevel = 57;
			globalScale = 2;
			Macro.generate({
				var t = 0.;
				t += addHeight(1, 1);
				t += addHeight(2, 0.5);
				t += addHeight(3, 0.333);
				t += addHeight(6, 0.15);
				addMulHeight(t, 0.5 / t);
				hoHeights();
				smoothHeight();
				smoothHeight();
				fillSoil(0.15);
				hoMounds();
				hoChambers();
				hoRoof();
				hoEntrances();
				// bauxita, pirita y rouge'rosh como en los Sables arides (no mas): un 11 % mas de vetas que con 1,5 y unas vetas de
				// rouge'rosh solo
				addCaveMinerals(1.67, 5, 75);
				addCaveMinerals(0.15, 5, 75, CAVE, false);
				addCaveCrystals(0.3, BHollowsRockEtherium, BBlueCrystalDense, BHollowsRoc, CAVE);
				hoEtheriumRock();
				saveCaveMask();
				removeBlobs();
			});

		case BIEmber:
			// anadido del port: la Fournaise, planeta volcanico. Llanos de ceniza (Terre cendree sobre Tuf) de 34 a 50, mar hirviente
			// en un 25 %, conos volcanicos de Tuf con crater de costra de magma, grutas en el Tuf con los minerales y el eterium de
			// siempre. Lo que va al final (fumaderos, balsas de pomez, escorias sueltas, arboles, plantas) va en stageDecor (emDecor)
			waterLevel = 32;
			globalScale = 2;
			Macro.generate({
				var t = 0.;
				t += addHeight(1, 1);
				t += addHeight(2, 0.5);
				t += addHeight(3, 0.333);
				t += addHeight(6, 0.15);
				addMulHeight(t, 0.5 / t);
				emHeights();
				smoothHeight();
				smoothHeight();
				emCones();
				fillSoil(0);
				emGround();
				emConeRock();
				addCaves(0.6, 1, BEmberTuff);
				ghCaveRoof();
				addCaveMinerals(0.42, 5, 60);
				addCaveCrystals(3.3, BBlueCrystalLight, BBlueCrystalDense, BEmberScoria, CAVE);
				saveCaveMask();
				removeBlobs();
				addMineralsRocks(0.35);
			});

		case BIAzure:
			// anadido del port: los Montes Azules, la Montana Azul de Kube. Colinas de tierra azul (de 34 a 55) con un mar al 32, y de 1
			// a 4 macizos de roca azur (crestas de 2 a 4 picos, cimas de 95 a 110, roca al aire por encima de 80) con un lago en la
			// cima de uno de cada dos. La vegetacion y las nubes solidas van al final, en stageDecor (azDecor): nada las corta
			waterLevel = 32;
			globalScale = 2;
			Macro.generate({
				var t = 0.;
				t += addHeight(1, 1);
				t += addHeight(2, 0.5);
				t += addHeight(3, 0.333);
				t += addHeight(6, 0.15);
				addMulHeight(t, 0.5 / t);
				azHeights();
				smoothHeight();
				smoothHeight();
				azMassifs();
				fillSoil(0);
				azRockCap();
				azSeaBed();
				addCaves(1, 1, BBrokenRock);
				saveCaveMask();
				removeBlobs();
				azLakes();
				azCitronox();
				addSand(BAzureSand);
				addCaveCrystals(1.0, BBlueCrystalLight, BBlueCrystalDense, BBrokenRock);
				azNoRosh();
				// minerales como en los Sables arides (no mas): con 1, como los Terres Rouges, el doble de hierro y de bauxita
				addMineralsRocks(0.45);
			});

		default:
			waterLevel = 64;
			globalScale = 5;
			Macro.generate({
				addHeight(1, 1);
				fillHeight([ { v : -1., h : -64 }, { v : 1., h : 64 } ]);
				smoothHeight();
				smoothHeight();
				fillSoil(0);
				if( smooth3D() > 0 && stepTries[curPosition - 1] < Generator.SMOOTH_PASSES ) stepRetry();
			});
		}
	}
	
	function addRandomUnderwaterFun( f:Int->Int->Int->Void, proba : Int ) {
		for( y in 0...size )
			for( x in 0...size ) {
				if( rnd.random(proba)!=0 )
					continue;
				var h = height(x,y);
				if( h>=waterLevel-2 )
					continue;
				var u = get(x,y,h-1);
				if( get(x, y, h) == WATER && (u==SOIL || u==BEDROCK) )
					f(x,y,h);
			}
	}
	
	function addRandomUnderwater( b:BlockKind, proba : Int ) {
		var b = alloc(b);
		for( y in 0...size )
			for( x in 0...size ) {
				if( rnd.random(proba)!=0 )
					continue;
				var h = height(x,y);
				if( h>=waterLevel-2 )
					continue;
				var u = get(x,y,h-1);
				if( get(x, y, h) == WATER && (u==SOIL || u==BEDROCK) )
					set(x,y,h, b);
			}
	}
	
	function addRandom( k : BlockKind, proba : Int ) {
		var block = alloc(k);
		for( y in 0...size )
			for( x in 0...size ) {
				if( x & 3 != 0 || y & 3 != 0 || hash(x + y * size) % proba != 0 ) continue;
				var h = height(x,y);
				if( get(x, y, h - 1) != SOIL ) continue;
				oset(x, y, h, block);
			}
	}

	function addRandomFun( f : Int -> Int -> Int -> Bool, proba : Int ) {
		for( y in 0...size )
			for( x in 0...size ) {
				if( x & 3 != 0 || y & 3 != 0 || hash(x + y * size) % proba != 0 ) continue;
				var h = height(x,y);
				if( get(x, y, h - 1) != SOIL ) continue;
				f(x, y, h);
			}
	}
	
	function makePilar( zmin : Int, zmax : Int, bcol, btop ) {
		var bcol = alloc(bcol);
		var btop = alloc(btop);
		return function(x, y, z) {
			var size = zmin + rnd.random(zmax - zmin + 1);
			for( i in 1...size )
				if( get(x, y, z + 1) != EMPTY )
					return false;
			for( i in 0...size )
				set(x, y, z + i, bcol);
			set(x, y, z + size, btop);
			return true;
		};
	}
	
	function addCaveCrystals( amount = 1.0, b, bcond, brk, bempty = EMPTY ) {
		var b = alloc(b);
		var bcond = alloc(bcond);
		var brk = alloc(brk);
		for( i in 0...Std.int(size * size * amount / 100) ) {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var zmax = height(x,y);
			var z = rnd.random(zmax);
			while( z < zmax ) {
				if( get(x, y, z) != ROCK )
					break;
				if( get(x - 1, y, z) == bempty || get(x + 1, y, z) == bempty || get(x, y - 1, z) == bempty || get(x, y + 1, z) == bempty ) {
					setBlockRec(x, y, z, ROCK, brk, 10 + rnd.random(10));
					var count = 0, max = 4;
					while( count < max ) {
						for( i in 0...100 ) {
							var x = x + rnd.random(10) - 5;
							var y = y + rnd.random(10) - 5;
							var z = z + rnd.random(10) - 5;
							if( get(x, y, z) == brk ) {
								set(x, y, z, rnd.random(8) == 0 ? bcond : b);
								count++;
							}
						}
						max--;
					}
					z += rnd.random(10) + 1;
				} else
					z++;
			}
		}
	}
	
	
	/** minerals = false (anadido del port, los Treefonds): solo las vetas de rouge'rosh, sin bauxita ni pirita dentro */
	function addCaveMinerals(amount:Float,zmin,zmax,cave=CAVE,minerals=true) {
		var hard = alloc(BHardRock);
		for( i in 0...Math.round(size * size * amount / 4300) ) {
			var ntry = 2000;
			while( ntry-- > 0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var z = height(x, y);
				if( z > zmax ) z = zmax;
				while( z >= zmin ) {
					if( get(x, y, z) == cave )
						break;
					z -= 1 + rnd.random(4);
				}
				if( z < zmin ) continue;
				while( z < zmax && get(x,y,z) == cave )
					z++;
				if( z >= zmax ) continue;
			
				var el = [];
				for( i in 0...4 ) {
					var x = x + rnd.random(6) - 3;
					var y = y + rnd.random(6) - 3;
					var z = z + rnd.random(6) - 3;
					el.push( { x : x, y :y, z : z, sx : 1.5 + rnd.rand()*2, sy : 1.5 + rnd.rand()*2, sz : 1.5 + rnd.rand()*2 } );
				}
			
				var empty = 0, full = 0;
				for( e in el )
					elipse(e.sx, e.sy, e.sz, function(dx, dy, dz) {
						if( get(e.x+dx, e.y+dy, e.z+dz)&127 == EMPTY ) empty++ else full++;
					});
				
				var ratio = (empty + 1) / (empty + full + 1);
				if( ratio < 0.1 || ratio > 0.8 )
					continue;

				var pts = [];
				for( e in el )
					elipse(e.sx, e.sy, e.sz, function(dx, dy, dz) {
						var x = e.x + dx, y = e.y + dy, z = e.z + dz;
						if( get(x, y, z) & 127 == ROCK && (cave == EMPTY || !around(x,y,z,EMPTY)) ) {
							set(x, y, z, hard);
							pts.push( { x : x, y : y, z : z } );
						}
					});
				if( minerals ) fillMinerals(pts);
				break;
			}
		}
	}
	
	function addMineralsRocks( ratio:Float, ?bempty = EMPTY ) {
		var hard = alloc(BHardRock);
		for( i in 0...Math.round(ratio*size*size/4300) ) {
			// version 1: 1000 sitios como mucho (antes sin fin)
			var ntry = 1000;
			while( ntry-- > 0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var zmax = height(x, y);
				var z = -1;
				for( i in rnd.random(zmax)...zmax )
					if( get(x, y, i) == bempty ) {
						z = i;
						break;
					}
				if( z < 0 ) continue;
								
				var el = [];
				for( i in 0...4 ) {
					var x = x + rnd.random(6) - 3;
					var y = y + rnd.random(6) - 3;
					var z = z + rnd.random(6) - 3;
					el.push( { x : x, y :y, z : z, sx : 2 + rnd.random(3), sy : 2 + rnd.random(3), sz : 2 + rnd.random(2) } );
				}
				
				var empty = 0, full = 0;
				for( e in el )
					elipse(e.sx, e.sy, e.sz, function(dx, dy, dz) {
						if( get(e.x+dx, e.y+dy, e.z+dz) == bempty ) empty++ else full++;
					});
				var ratio = (empty + 1) / (empty + full + 1);
				if( ratio < 0.03 || ratio > 0.2 )
					continue;
				var pts = [];
				for( e in el )
					elipse(e.sx, e.sy, e.sz, function(dx, dy, dz) {
						set(e.x + dx, e.y + dy, e.z + dz, hard);
						pts.push( { x : e.x + dx, y : e.y + dy, z : e.z + dz } );
					});
				fillMinerals(pts);
				break;
			}
		}
	}
	
	function density( x, y, z, xx, yy, zz, bempty = EMPTY ) {
		var empty = 0, total = 0;
		elipse(xx, yy, zz, function(dx,dy,dz) {
			if( get(x + dx, y + dy, z + dz) == bempty )
				empty++;
			total++;
		});
		return empty / total;
	}
	
	function fillMinerals( pts : Array<{x:Int,y:Int,z:Int}> )  {
		var min = randMineral();
		function isEmpty(x, y, z) {
			var b = get(x, y, z);
			return b == EMPTY || b == WATER || b == CAVE;
		}
		for( i in 0...Std.int(pts.length / 6) ) {
			var p = pts[rnd.random(pts.length)];
			if( p == null ) break;
			pts.remove(p);
			if( isEmpty(p.x - 1, p.y, p.z) || isEmpty(p.x + 1, p.y, p.z) || isEmpty(p.x, p.y - 1, p.z) || isEmpty(p.x, p.y + 1, p.z) || isEmpty(p.x, p.y, p.z - 1) || isEmpty(p.x, p.y, p.z + 1) ) {
				if( rnd.random(5) != 0 ) continue;
			}
			set(p.x, p.y, p.z, min);
		}
	}
	
	function setBlockRec(x, y, z, old, b, n) {
		for( i in 0...n ) {
			set(x, y, z, b);
			switch( rnd.random(9)>>1 ) {
			case 0: if( get(x - 1, y, z) == old ) x--;
			case 1: if( get(x + 1, y, z) == old ) x++;
			case 2: if( get(x, y - 1, z) == old ) y--;
			case 3: if( get(x, y + 1, z) == old ) y++;
			}
		}
	}

	
	function addHerbs( block, block2, amount:Float, scale : Float) {
		var block = alloc(block), block2 = alloc(block2);
		var count = Std.int((size * size) / 3000);
		var w = waterLevel;
		for( i in 0...count ) {
			var ntry = 100;
			while( ntry-- > 0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var z = height(x,y);
				if( fget(addr(x, y, z-1)) == SOIL && fget(addr(x, y, z)) == EMPTY ) {
					for( i in 0...4 ) {
						var x = real(x + Math.ceil((rnd.random(12) - 6) * scale));
						var y = real(y + Math.ceil((rnd.random(12) - 6) * scale));
						elipse( Math.ceil((4 + rnd.random(6)) * scale), Math.ceil((4 + rnd.random(6))*scale), 0, function(dx, dy, _) {
							var x = real(x + dx);
							var y = real(y + dy);
							if( hash(x + y * size) % 100 < 60 ) return;
							var h = height(x,y);
							// version 1: la variante se tira al ponerla (antes la paridad del mismo hash que decide si se pone)
							if( h - z <= 2 && h - z >= -2 && get(x,y,h-1) == SOIL )
								oset(x, y, h, rnd.random(2) == 0 ? block : block2);
						});
					}
					break;
				}
			}
		}
	}
	
	function addBunker( block, ratio:Float, ?core:BlockKind ) {
		var block = alloc(block);
		var core = if( core!=null ) alloc(core) else null;
		var count = Std.int(ratio * (size * size) / 3000);
		for( i in 0...count ) {
			var ntry = 100;
			while( ntry-- > 0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var z = height(x,y)-1;
				if( fget(addr(x, y, z)) == SOIL ) {
					var n = 4;
					var all = [];
					for( i in 0...n ) {
						var x = real(x + rnd.random(12) - 6);
						var y = real(y + rnd.random(12) - 6);
						elipse(3 + rnd.random(5), 3 + rnd.random(5), 4, function(dx, dy, dz) {
							var a = addr(real(x + dx), real(y + dy), z + dz);
							if( fget(a) == SOIL ) {
								fset(a, block);
								all.push(a);
							}
						});
					}
					if( core!=null )
						for( i in 0...rnd.random(n)+1 )
							if( all.length>0 )
								fset( all.splice(rnd.random(all.length), 1)[0], core );
					break;
				}
			}
		}
	}
	
	function addSand( block ) {
		var block = alloc(block);
		var count = Std.int((size * size) / 3000);
		var w = waterLevel;
		for( i in 0...count ) {
			var ntry = 100;
			while( ntry-- > 0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				if( rnd.random(100) == 0 || (fget(addr(x, y, w)) == WATER && (fget(addr(real(x + 1), y, w)) == SOIL || fget(addr(x, real(y + 1), w)) == SOIL)) ) {
					for( i in 0...4 ) {
						var x = real(x + rnd.random(12) - 6);
						var y = real(y + rnd.random(12) - 6);
						elipse(4 + rnd.random(6), 4 + rnd.random(6), 4, function(dx, dy, dz) {
							var a = addr(real(x + dx), real(y + dy), w + dz);
							if( fget(a) == SOIL ) fset(a, block);
						});
					}
					break;
				}
			}
		}
	}
	
	function addCliffBalls(zmin, mainBlock, secBlock) {
		var mainBlock = alloc(mainBlock);
		var secBlock = alloc(secBlock);
		var crystal = alloc(BYellowCrystalDense);
		var crystalLight = alloc(BYellowCrystalLight);
		var count = Std.int((size*size / 300));
		var delta = 6;
		
		// feuillages
		var balls = new Array();
		for( i in 0...count ) {
			var ntry = 100;
			while( ntry-->0 ) {
				var x = rnd.random(size-2)+1;
				var y = rnd.random(size-2)+1;
				var h = height(x,y);
				if( h>=zmin && ( h-height(x-1,y)>=delta || h-height(x+1,y)>=delta || h-height(x,y-1)>=delta || h-height(x,y+1)>=delta ) ) {
					var z = zmin+rnd.random(h-zmin);
					for( j in 0...4 ) {
						var x = real(x + rnd.random(6) - 3);
						var y = real(y + rnd.random(6) - 3);
						balls.push({x:x,y:y,z:z});
						var sz = 1+rnd.random(2);
						elipse(3 + rnd.random(3), 3 + rnd.random(3), sz, function(dx, dy, dz) {
							var a = addr(real(x + dx), real(y + dy), z + dz);
							if( fget(a) == EMPTY ) {
								if( rnd.random(100)>=20 )
									fset(a, mainBlock);
								else
									fset(a, secBlock);
									
							}
						});
					}
					break;
				}
			}
		}
		
		// crystaux (version 1: sin bolas de follaje no hay donde ponerlos; antes balls[0] era null)
		var count = balls.length == 0 ? 0 : Std.int((size*size / 1000));
		for(i in 0...count) {
			var ntry = 100;
			while( ntry-->0 ) {
				var b = balls[rnd.random(balls.length)];
				var x = real(b.x+rnd.random(3));
				var y = real(b.y+rnd.random(3));
				var z = real(b.z-rnd.random(2));
				if( (get(x,y,z)==mainBlock || get(x,y,z)==secBlock) && get(x,y,z-1)==EMPTY ) {
					set(x,y,z-1, crystal);
					break;
				}
			}
		}
		
		// crystaux morts
		var count = balls.length == 0 ? 0 : Std.int((size*size / 300));
		for(i in 0...count) {
			var ntry = 100;
			while( ntry-->0 ) {
				var b = balls[rnd.random(balls.length)];
				var x = real(b.x+rnd.random(3));
				var y = real(b.y+rnd.random(3));
				var z = real(b.z-rnd.random(2));
				if( (get(x,y,z)==mainBlock || get(x,y,z)==secBlock) && get(x,y,z-1)==EMPTY ) {
					while( get(x,y,z-1)==EMPTY )
						z--;
					var base = get(x,y,z-1);
					if( base==SOIL || base==ROCK )
						set(x,y,z, crystalLight);
					break;
				}
			}
		}
	}

	function addHighForest() {
		initPerlin(2);
		var tree = alloc(BWood), leaves = alloc(BGreenLeaves), champi = alloc(BChampiLight), vines = [alloc(BVines), alloc(BVinesY)];
		var cactus = alloc(BCactus);
		var cactusBase = alloc(BCactusBase);
		var cactusFlower = alloc(BCactusFlower);
		var lightCrystal = alloc(BYellowCrystalLight);
		var denseCrystal = alloc(BYellowCrystalDense);
		for( y in 0...size )
			for( x in 0...size ) {
				if( (x + y) & 1 != 0 ) continue;
				
				var p = x + y * size;
				var h = hval(p);
				if( h == 0 || h > 50 || fget((p << HBITS) + h - 1) != SOIL || fget((p << HBITS) + h) != EMPTY ) continue;
				
				
				var hp = hash(p);
				var g = perlin2D(x, y);
				if( g < 0 ) {
					if( g < -0.25 && x%3 == 0 && y%3==0 && hp % 10 == 0 ) {
						fset((p << HBITS) + h - 1, cactusBase);
						fset((p << HBITS) + h, cactus);
						for(i in 0...rnd.random(5)+1)
							fset((p << HBITS) + h + 1 + i, (rnd.random(100)<20) ? cactusFlower : cactus );
					}
					continue;
				}
				
				if( hp & 7 != 0 ) {
					if( hp & (511-7) == 0 )
						fset((p << HBITS) + h, champi);
					continue;
				}
								
				var size = rnd.random(10) + 15;
				for( i in 1...size+1 ) {
					var z = h + size - i;
					fset((p << HBITS) + z, tree);
				}
				var count = 20;
				for( i in 0...count ) {
					var x : Float = x, y : Float = y, z = h + size;
					var angle = i * 6.28 / count;
					for( i in 0...10 ) {
						var ix = Std.int(x), iy = Std.int(y);
						oset(Std.int(x), Std.int(y), z, leaves);
						if( rnd.random(403) == 0 && get(Std.int(x), Std.int(y), z) == leaves )
							oset(Std.int(x), Std.int(y), z - 1, denseCrystal);
						if( rnd.random(403) == 0 && get(Std.int(x),Std.int(y),h-1) == SOIL )
							oset(Std.int(x), Std.int(y), h, lightCrystal);
						x += Math.cos(angle) * 0.4;
						y += Math.sin(angle) * 0.4;
					}
				}
				for( i in 0...15 ) {
					var x = rnd.random(12) - 6 + x;
					var y = rnd.random(12) - 6 + y;
					var z = h + size - 1;
					var v = vines[rnd.random(2)];
					if( get(x, y, z + 1) == leaves ) {
						var h = (size >> 2) + rnd.random(size >> 2);
						while( h-- > 0 ) {
							if( !oset(x, y, z, v) )
								break;
							z--;
						}
					}
				}
			}
	}

	function addClassicTrees() {
		var tree = alloc(BWood), leaves = alloc(BGreenLeaves);
		for( y in 0...size )
			for( x in 0...size ) {
				if( (x + y) & 1 != 0 ) continue;
				var p = x + y * size;
				var h = hval(p);
				if( h == 0 || h > 40 || fget((p << HBITS) + h - 1) != SOIL || fget((p << HBITS) + h) != EMPTY || hash(p) & 63 != 0 ) continue;
				var size = rnd.random(10) + 6;
				for( i in 0...size-2 )
					fset((p<<HBITS) + i + h, tree);
				var count = 30;
				for( i in 0...count ) {
					var x : Float = x, y : Float = y, z : Float = h + size-1;
					var angle = i * 6.28 / count;
					var gravity = -rnd.rand() * 0.3;
					while( z > h + (size >> 1) ) {
						oset(Std.int(x), Std.int(y), Std.int(z), leaves);
						x += Math.cos(angle) * 0.4;
						y += Math.sin(angle) * 0.4;
						z -= gravity;
						gravity += 0.1;
						if( gravity > 1 ) gravity = 1;
					}
				}
			}
	}
	
	function lowerChunks(zmin:Int, zloss:Int, ?ratio=1.0) {
		var count = ratio * size * size / 300;
		var delta = 10;
		#if genDebug
		{
			var r = rnd.clone();
			var rs = [for( k in 0...6 ) r.random(1000)];
			var hs = [for( k in 0...8 ) height(k * 31, k * 17)];
			Generator.dbg("LC count=" + count + " ceil=" + Math.ceil(count) + " seed=" + rnd.getSeed() + " rnd=" + rs.join(",") + " h=" + hs.join(",") + " zmin=" + zmin + " zloss=" + zloss + " size=" + size);
		}
		var dbgChanged = 0, dbgTry = 0, dbgPass = 0;
		#end
		for( i in 0...Math.ceil(count) ) {
			var ntry = 100;
			while( ntry-->0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var h = height(x, y);
				#if genDebug dbgTry++; #end
				if( h < zmin ) continue;
				#if genDebug dbgPass++; #end
				if( h >= zmin && ( h - height(x - 1, y) >= delta || h - height(x + 1, y) >= delta || h - height(x, y - 1) >= delta || h - height(x, y + 1) >= delta ) ) {
					var z0 = h - max(rnd.random(zloss), rnd.random(zloss));
					var width = 3 + rnd.random(4);
					var height = 3 + rnd.random(4);
					x += rnd.random(width) - (width >> 1);
					y += rnd.random(height) - (height >> 1);
					var ray = 1 + (rnd.rand() - 0.5) * 0.1;
					var count = 0;
					for( dx in -width...width+1 )
						for( dy in -height...height + 1 )
							if( this.height(real(x + dx), real(y + dy)) < z0 && (dx/width) * (dx/width) + (dy/height)*(dy/height) < ray ) {
								count++;
								setHeight(x + dx, y + dy, z0);
								#if genDebug dbgChanged++; #end
							}
					if( count > 10 )
						break;
				}
			}
		}
		#if genDebug
		Generator.dbg("LC end tries=" + dbgTry + " passMin=" + dbgPass + " changed=" + dbgChanged + " seed=" + rnd.getSeed());
		#end
	}
	
	function addMoonTrees() {
		var h0 = 60 + 32;
		var tree = alloc(BWood);
		var blocks = [Generator.MINERAL_RARE, alloc(BMoonLight), alloc(BMoonLight), alloc(BMoonLight), alloc(BMoonLightDead)];
		for( i in 0...Math.ceil(size * size / 2000) ) {
			var ntry = 1000;
			while( ntry-->0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var d = 5;
				if( height(x, y) < h0  || height(real(x+d),y) < h0 || height(real(x-d),y) < h0 || height(x,real(y+d)) < h0 || height(x,real(y-d)) < h0 )
					continue;
				function near() {
					var h = height(x, y) + 5;
					for( dx in -20...20 )
						for( dy in -20...20 )
							if( get(x + dx, y + dy, h) == tree )
								return true;
					return false;
				}
				if( near() )
					continue;
				var h = height(x, y);
				for( i in 0...30 ) {
					var ix = x, iy = y, iz = h;
					var x : Float = x, y : Float = y, z : Float = h;
					var vx = (rnd.rand() - 0.5) * 0.2;
					var vy = (rnd.rand() - 0.5) * 0.2;
					var vz = (rnd.rand() - 0.5) * 0.2 + 0.7;
					var zmax = 0.;
					for( s in 0...rnd.random(50) + 70 ) {
						ix = Std.int(x);
						iy = Std.int(y);
						iz = Std.int(z);
						oset(ix,iy,iz, tree);
						x += vx;
						y += vy;
						z += vz;
						if( z > zmax )
							zmax = z;
						if( z > 125 && vz > 0 )
							vz *= 0.8;
						vz -= 0.01;
						if( z < h + 10 && vz < 0 )
							break;
					}
					if( vz < 0 && z < zmax - 5 ) {
						var leaves = alloc(rnd.random(4) == 0 ? BPinkLeaves : BPurpleLeaves);
						elipse(2, 2, 2, function(dx, dy, dz) set(ix + dx, iy + dy, iz + dz, leaves));
						set(ix,iy,iz, blocks[rnd.random(blocks.length)]);
					}
				}
				break;
			}
		}
	}
	
	function addCavePillars(b) {
		var b = alloc(b);
		for( i in 0...Math.ceil(size * size / 1500) ) {
			var ntry = 100;
			while( --ntry > 0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var z = rnd.random(height(x, y));
				if( get(x, y, z) != CAVE ) continue;
				var z0 = z;
				while( get(x, y, z) == CAVE )
					z++;
				if( get(x, y, z) == EMPTY )
					z = z0;
				else
					z--;
				while( get(x, y, z) == CAVE )
					set(x, y, z--, b);
				break;
			}
		}
	}
	
	function addCaveChampi(b, ratio = 1.0) {
		var b = alloc(b);
		var dead = alloc(BStainEmpty);
		for( i in 0...Math.ceil(ratio * size * size / 10000) ) {
			var ntry = 100;
			while( --ntry > 0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				var z = rnd.random(height(x, y));
				if( get(x, y, z) != CAVE ) continue;
				while( get(x, y, z) == CAVE )
					z--;
				z++;
				elipse(2, 2, 1, function(dx, dy, dz) {
					if( get(x + dx, y + dy, z + dz) == CAVE && get(x + dx, y + dy, z + dz - 1) == ROCK ) {
						set(x + dx, y + dy, z + dz, rnd.random(100)<80 ? b : dead );
					}
				});
				break;
			}
		}
	}
	
	function carveTreeRec(x, y, z, tree, empty) {
		if( get(x, y, z) != tree )
			return;
		if( get(x - 1, y, z)&127 != tree || get(x + 1, y, z)&127 != tree || get(x, y - 1, z)&127 != tree || get(x, y + 1, z)&127 != tree || get(x, y, z - 1)&127 != tree || get(x, y, z + 1)&127 != tree )
			return;
		set(x, y, z, tree | 128 );
		carveTreeRec(x + 1, y, z, tree,empty);
		carveTreeRec(x - 1, y, z, tree,empty);
		carveTreeRec(x, y + 1, z, tree,empty);
		carveTreeRec(x, y - 1, z, tree,empty);
		carveTreeRec(x, y, z - 1, tree,empty);
		set(x, y, z, empty);
	}
	
	function addAcidTrees() {
		var wood = alloc(BAcidWood);
		var woodHole = alloc(BAcidWoodHole);
		var woodBubble = alloc(BAcidWoodBubble);
		var leaves1 = alloc(BAcidLeaves);
		var leaves1Bubble = alloc(BAcidLeavesBubble);
		var leaves2 = alloc(BAcidLeaves2);
		var leaves2Bubble = alloc(BAcidLeaves2Bubble);
		var champi = alloc(BAcidMush);
		var fruit = alloc(BStainGreen);
		
		var trees = new Array<{x:Int,y:Int,z:Int,h:Int}>();
		// anadido del port: los arboles ya puestos tambien por casillas de 16 x 16: uno a menos de 15 solo puede estar en la casilla
		// del sitio o en sus 8 vecinas (dando la vuelta al mapa). Mismo resultado que mirarlos todos (eran dos tercios del paso);
		// con un tamano que no es multiplo de 16, todos como antes
		var gn = size >> 4;
		var grid = size % 16 == 0 ? [for( i in 0...gn * gn ) new Array<{x:Int,y:Int,z:Int,h:Int}>()] : null;
		function near( list : Array<{x:Int,y:Int,z:Int,h:Int}>, x : Int, y : Int ) {
			for( t in list ) {
				var dx = realDist(t.x - x);
				var dy = realDist(t.y - y);
				var d = dx * dx + dy * dy;
				if( d < 15 * 15 )
					return true;
			}
			return false;
		}
		function found( x : Int, y : Int ) {
			if( grid == null ) return near(trees, x, y);
			var cx = x >> 4, cy = y >> 4;
			for( j in -1...2 )
				for( i in -1...2 )
					if( near(grid[(cx + i + gn) % gn + ((cy + j + gn) % gn) * gn], x, y) )
						return true;
			return false;
		}
		for( i in 0...Math.ceil(size * size / 200) ) {
			var ntry = 1000;
			while( ntry-->0 ) {
				var x = rnd.random(size);
				var y = rnd.random(size);
				if( height(x, y) < waterLevel )
					continue;
				var z = height(x, y);
				var h = max(rnd.random(100 - z), rnd.random(100 - z));
				if( h < 30 )
					continue;
				if( found(x, y) )
					continue;
				var t = { x:x, y:y, z : z, h:h };
				trees.push(t);
				if( grid != null ) grid[(x >> 4) + (y >> 4) * gn].push(t);
				break;
			}
		}
		
		// anadido del port: los arboles, la savia y los minerales, repartidos entre varias llamadas a process (ver
		// Generator.jobs) en el mismo orden y con el mismo azar
		spread(trees.length, function(ti) {
			var t = trees[ti];
			var oz = t.z;
			var x = t.x;
			var y = t.y;
			var z = t.z + 20;
			
			var a = rnd.rand() * Math.PI;
			var k = 5;
			var hasChampi = rnd.random(5) == 0;
			for( i in 0...k ) {
				a += Math.PI * 2 / k;
				var len = 5 + rnd.rand() * 5;
				var dx = Math.ceil(Math.cos(a) * len);
				var dy = Math.ceil(Math.sin(a) * len);
				line(x, y, t.z, dx, dy, -5, function(x, y, z) { set(x, y, z, wood); if( hasChampi && rnd.random(2) == 0 ) oset(x, y, z + 1, champi); });
			}
			
			var falloff = 0.15 + (rnd.rand() - 0.5) * 0.1;
			
			while( true ) {
				var rz = z - z % 10;
				var dx = rnd.random(7) - 3;
				var dy = rnd.random(7) - 3;
				if( rz == oz ) {
					dx = 0;
					dy = 0;
				} else {
					line(x, y, oz, dx, dy, rz - oz, function(x, y, z) elipse(1 + rnd.rand() * 1.5, 1 + rnd.rand() * 1.5, 1 + rnd.rand() * 1.5, function(dx, dy, dz) set(x + dx, y + dy, z + dz, wood)));
					x += dx;
					y += dy;
					oz = rz;
				}
				var light = rnd.random(3)==0;
				var w = 10 + rnd.random(6);
				var h = 10 + rnd.random(6);
				for( i in 0...10 ) {
					var cx = x + rnd.random(w) - (w >> 1);
					var cy = y + rnd.random(h) - (h >> 1);
					var cw, ch, ntry = 100;
					do {
						cw = min(rnd.random(w), rnd.random(w));
						ch = min(rnd.random(h), rnd.random(h));
					} while( (cw < 3 || ch < 3) && --ntry > 0 );
					if( cw < 3 ) cw = 3;
					if( ch < 3 ) ch = 3;
					circle(cw,ch, function(dx, dy) {
						var dx = cx + dx - x;
						var dy = cy + dy - y;
						var ray = Math.sqrt(dx * dx + dy * dy);
						var b = light ? ( rnd.random(100)<5 ? leaves2Bubble : leaves2 ) : ( rnd.random(10)==0 ? leaves1Bubble : leaves1 );
						if( oset(x + dx, y + dy, rz - Std.int(ray * falloff), b) && rnd.random(100) == 0 && ray > rnd.rand() * 10 )
							oset(x + dx, y + dy, rz - Std.int(ray * falloff) + 1, fruit);
					});
				}
				
				if( z == t.z + t.h )
					break;
				z += 8 + rnd.random(8);
				if( z > t.z + t.h )
					break;
			}
			if( oz >= 80 && rnd.random(3) == 0 )
				set(x, y, oz + 1, alloc(BAcidFruit));
			for( dx in -1...2 )
				for( dy in -1...2 )
					for( dz in -3...0 )
						carveTreeRec(x+dx, y+dy, oz + dz, wood, CAVE);
		}, function() {
			
			// add parasits leaves
			var parasit = alloc(BBrownLeaves);
			var count = 0;
			for( i in 0...Math.ceil(size * size / 30) ) {
				var ntry = 100;
				while( ntry-->0 ) {
					var x = rnd.random(size);
					var y = rnd.random(size);
					var z = rnd.random(100);
					if( get(x, y, z) != wood )
						continue;
					elipse(2, 2, 1.5, function(dx, dy, dz) oset(x + dx, y + dy, z + dz, parasit));
					count++;
					break;
				}
			}
			
			// replace CAVE by tree content
			var sap = alloc(BAcidTreeSap);
			spread(size, function(y) {
				// anadido del port: de una celda de madera o de CAVE a la siguiente (findCell2), en el mismo orden
				var end = (y + 1) * size * HEIGHT;
				var i = findCell2(y * size * HEIGHT, end, wood, CAVE);
				while( i < end ) {
					if( fget(i) == wood && rnd.random(10)==0 )
						fset(i, rnd.random(100)<30 ? woodBubble : woodHole );
					if( fget(i) == CAVE )
						fset(i, rnd.random(5) == 0 ? sap : EMPTY);
					i = findCell2(i + 1, end, wood, CAVE);
				}
			}, function() {
				
				// add minerals
				// version 6: un filon por vuelta (antes todos los que salian en los 1000 sitios: unos 3400 de rouge'rosh por 10 000
				// columnas), una vuelta por cada 600 columnas, un bloque mas hondo y tambien en el fondo (roca y tierra): unos 870 de
				// rouge'rosh y 130 de mineral por 10 000 columnas
				var rock = alloc(BHardRock);
				var v6 = version >= 6;
				for( i in 0...Math.ceil(size * size / (v6 ? 600 : 3000)) ) {
					var ntry = 1000;
					while( ntry-->0 ) {
						var x = rnd.random(size);
						var y = rnd.random(size);
						var z = waterLevel;
						if( get(x, y, z) != WATER ) continue;
						var s = 5;
						if( get(x + s, y, z) != WATER || get(x - s, y, z) != WATER || get(x, y - s, z) != WATER || get(x, y + s, z) != WATER )
							continue;
						var h = 1;
						while( get(x, y, z - h) == WATER && h < 5 )
							h++;
						if( h >= 3 ) continue;
						var el = [];
						for( i in 0...4 ) {
							var x = x + rnd.random(5) - 2;
							var y = y + rnd.random(5) - 2;
							var z = z - h - (v6 ? 2 : 1);
							var sx = 1.3 + rnd.rand() * 1.5;
							var sy = 1.2 + rnd.rand() * 1.5;
							var sz = 1 + rnd.rand() * 1.3;
							el.push( { x:x, y:y, z:z, sx:sx, sy:sy, sz:sz } );
						}
						var pts = [];
						for( e in el )
							elipse(e.sx, e.sy, e.sz, function(dx, dy, dz) {
								var x = e.x + dx, y = e.y + dy, z = e.z + dz;
								var c = get(x, y, z);
								if( c == EMPTY || c == WATER || (v6 && (c == ROCK || c == SOIL)) ) {
									set(x, y, z, rock);
									pts.push( { x:x, y:y, z:z } );
								}
							});
						fillMinerals(pts);
						if( v6 ) break;
					}
				}
			});
		});
	}
	
	function addCaveAccesses( zchk ) {
		gen(0.2, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = zchk;
			if( get(x, y, z) != CAVE )
				return false;
			while( get(x, y, z) == CAVE )
				z++;
			var zstart = z;
			while( true ) {
				var b = get(x, y, z);
				if( b == WATER )
					return false;
				if( b == EMPTY )
					break;
				z++;
			}
			if( z - zstart > 10 )
				return false;
			eraseCaveRec(x, y, z - 1, 20);
			for( z in zstart...z ) {
				if( rnd.random(5) == 0 )
					elipse(1.5, 1.5, 1.5, function(dx, dy, dz) set(x + dx, y + dy, z + dz, EMPTY));
				else
					set(x, y, z, EMPTY);
			}
			return true;
		});
	}
	
	function eraseCaveRec( x, y, z, rec ) {
		if( get(x, y, z) != CAVE )
			return;
		set(x, y, z, EMPTY);
		rec--;
		if( rec == 0 ) return;
		eraseCaveRec(x - 1, y, z, rec);
		eraseCaveRec(x + 1, y, z, rec);
		eraseCaveRec(x, y - 1, z, rec);
		eraseCaveRec(x, y + 1, z, rec);
		eraseCaveRec(x, y, z - 1, rec);
		eraseCaveRec(x, y, z + 1, rec);
	}
	
	function addWinterDetails() {
		var ice = alloc(BIce);
		for( x in 0...size )
			for( y in 0...size ) {
				var z = waterLevel;
				var p = addr(x,y,z);
				if( fget(p) == WATER && fget(p - 1) != WATER ) {
					if( (get(x,y+1,z-1) != WATER && get(x,y-1,z-1) != WATER && get(x+1,y,z-1) != WATER && get(x-1,y,z-1) != WATER) || rnd.random(5) == 0 )
						fset(p, ice);
				}
			}
		
		// small pitonics
		gen(0.2, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( z > 40 )
				return false;
			for( dx in -1...2 )
				for( dy in -1...2 )
					if( get(x + dx, y + dy, z) != EMPTY || get(x + dx, y + dy, z - 1) != SOIL )
						return false;
			var h = 2 + rnd.random(8);
			var isIce = rnd.random(5) == 0;
			for( i in 0...h )
				set(x, y, z + i, isIce ? ice : rnd.random(2) == 0 ? ROCK : SOIL);
			for( d in [[ -1, 0], [1, 0], [0, 1], [0, -1]] ) {
				var dx = d[0], dy = d[1];
				for( i in 0...Math.ceil(h/4) + rnd.random(h >> 1) )
					oset(x + dx, y + dy, z + i, isIce ? ice : rnd.random(2) == 0 ? ROCK : SOIL);
			}
			return true;
		});
		
		// cascades
		var source = alloc(BCascadeSource);
		var fall = alloc(BCascadeFall);
		gen(0.2, 1000, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( z < 80 || get(x,y,z) == EMPTY )
				return false;
			z = 70 + rnd.random((z - 80) >> 1);
			var dx = rnd.random(2) == 0 ? -1 : 1;
			var dy = rnd.random(2) == 0 ? -1 : 1;
			if( rnd.random(2) == 0 ) dx = 0 else dy = 0;
			// version 1: como mucho una vuelta al planeta (antes sin fin si la fila no tenia hueco)
			var steps = 0;
			while( true ) {
				var b = get(x, y, z);
				if( b == EMPTY ) break;
				if( b == source || b == fall || ++steps > size ) return false;
				x += dx;
				y += dy;
			}
			var len = 3 + rnd.random(3);
			for( i in 0...len+1 )
				if( get(x + dx * i, y + dy * i, z) != EMPTY )
					return false;
			var nfall = 0;
			while( get(x + dx * len, y + dy * len, z - nfall) == EMPTY )
				nfall++;
			if( nfall < 10 )
				return false;
			for( i in 0...len ) {
				set(x, y, z, SOIL);
				x += dx;
				y += dy;
			}
			set(x, y, z, source);
			z--;
			while( get(x, y, z) == EMPTY ) {
				set(x, y, z, fall);
				z--;
			}
			return true;
		});
		
		// hidden flowers
		var hidden = alloc(BWinterHidden);
		gen(0.3, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( z <= waterLevel || z > 40 || get(x,y,z) != EMPTY || get(x,y,z-1) != SOIL ) return false;
			set(x, y, z, hidden);
			return true;
		});
		
		// teintures
		var stain = alloc(BStainWhite);
		var empty = alloc(BStainEmpty);
		gen(0.45,1000,function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x,y);
			if( z>=60 && get(x, y, z)==EMPTY && (get(x,y,z-1)==ROCK || get(x,y,z-1)==SOIL) ) {
				set(x, y, z, rnd.random(100)<75 ? stain : empty);
				return true;
			}
			return false;
		});
		
		// sapins
		var tree = alloc(BWinterWood);
		var leaves = alloc(BWinterLeaves);
		var stalag1 = alloc(BIceStalactite1);
		var stalag2 = alloc(BIceStalactite2);
		gen(0.1, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( get(x, y, z) != EMPTY || get(x, y, z - 1) != SOIL )
				return false;
			var trees = new Array();
			for( i in 0...10 ) {
				var ntry = 20;
				var px, py, pz, h;
				do {
					px = x + rnd.random(17) - 8;
					py = y + rnd.random(17) - 8;
					pz = height(px, py);
					h = 8 + rnd.random(8);
				} while( --ntry > 0 && (get(px, py, pz) != EMPTY || get(px, py, pz - 1) != SOIL || !free(px-4,py-4,pz+1,8,8,h) || pz > 40) );
				if( ntry <= 0 ) break;
				set(px, py, pz, tree);
				trees.push( { x:px, y:py, z:pz, h:h } );
			}
			
			var all = [];
			function addLeaves(x,y,z) {
				oset(x, y, z, leaves);
				all.push( {x:x, y:y, z:z} );
			}
			for( t in trees ) {
				var x = t.x, y = t.y, z = t.z, h = t.h;
				for( i in 0...h )
					set(x, y, z + i, tree);
				set(x, y, z + h, leaves);
				var size = 1;
				var dz = h - 1;
				while( dz > h >> 2 ) {
					for( i in -size...size+1 ) {
						addLeaves(x - size, y + i, z + dz);
						addLeaves(x + size, y + i, z + dz);
						addLeaves(x + i, y - size, z + dz);
						addLeaves(x + i, y + size, z + dz);
					}
					if( size < 4 && rnd.random(3+size*size) == 0 )
						size++;
					dz--;
				}
			}
			var n = 15;
			while( n>0 && all.length>0 ) {
				var c = all.splice(rnd.random(all.length), 1)[0];
				if( get(c.x, c.y, c.z-1)==EMPTY) {
					oset(c.x, c.y, c.z-1, rnd.random(2)==0 ? stalag1 : stalag2 );
					n--;
				}
			}
			return true;
		});
	}
	
	function adjustMarsHeight() {
		gen(0.05, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( z < 80 ) return false;
			var h = 3 + rnd.rand() * 10;
			circle(5 + rnd.rand() * 5, 5 + rnd.rand() * 5, function(dx, dy) {
				var x = x + dx, y = y + dy;
				var r = 30 / (dx * dx + dy * dy + 30);
				setHeight(x, y, height(x, y) + Math.ceil(r * h));
			});
			return true;
		});
	}
	
	function addMarsDetails() {
		// soil2
		var soil2 = alloc(BMarsSoil2);
		initPerlin(3);
		for( x in 0...size )
			for( y in 0...size ) {
				var p = ((perlin2D(x, y) + 1) * 4) % 1;
				if( p < 0.3 ) {
					var z = height(x, y) - 1;
					if( get(x, y, z) == SOIL )
						set(x, y, z, soil2);
				}
			}
					
		
		// rocks
		var rock = alloc(BMarsHardRock);
		gen(1, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( z < 80 ) return false;
			set(x, y, z, rock);
			return true;
		});
		
		// craters
		var crock = alloc(BMarsCraterRock);
		var bluerock = alloc(BMarsBlueRock);
		gen(0.1, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( z < 50 ) return false;
			var size = 4 + rnd.rand() * 8;
			elipse(size, size, size * 0.5, function(dx, dy, dz) {
				var x = x + dx, y = y + dy, z = z + dz;
				if( get(x, y, z - 1) == ROCK && (dx*dx+dy*dy) / (size*size) < 0.33 )
					set(x, y, z - 1, rnd.random(10) == 0 && !around(x,y,z-1,bluerock) ? bluerock : crock);
				while( get(x,y,z) != EMPTY )
					set(x, y, z++, EMPTY);
			});
			return true;
		});
		
		// cactus
		var cactus = alloc(BMarsCactus);
		var bones = alloc(BMarsCactusFossil);
		var flower = alloc(BMarsCactusFlower);
		gen(0.03, 100, function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = height(x, y);
			if( z < 83 ) return false;
			
			for( i in 0...10 ) {
				var x = x + rnd.random(21) - 10;
				var y = y + rnd.random(21) - 10;
				var z = height(x, y);
				if( z < 83 || get(x, y, z - 1) != SOIL )
					continue;
				var h = 3 + rnd.random(3);
				for( i in 0...h )
					oset(x, y, z++, rnd.random(100)<10 ? bones : cactus);
				for( i in 0...2 ) {
					var z = z -1, x = x, y = y;
					var dx = 0, dy = 0;
					switch( rnd.random(4) ) {
					case 0: dx++;
					case 1: dy++;
					case 2: dx--;
					case 3: dy--;
					}
					function rndCactus() {
						return rnd.random(5) == 0 ? flower : rnd.random(100)<10 ? bones : cactus;
					}
					for( i in 0...min(rnd.random(3), rnd.random(3)) ) {
						x += dx;
						y += dy;
						oset(x, y, z, rndCactus());
					}
					for( i in 0...max(rnd.random(h)+1,rnd.random(h)+1) ) {
						oset(x + dx, y + dy, z, rndCactus());
						z++;
					}
				}
			}
			return true;
		});
		
		// hidden caves
		var qsand = alloc(BMarsQuickSand);
		for( x in 0...size )
			for( y in 0...size ) {
				if( realHeight(x + y * size) > 1.02 ) {
					for( z in 0...2 )
						oset(x, y, 75 + z, qsand);
				}
			}
		
		// fossils
		var fossil = alloc(BMarsRockFossil);
		gen(0.1,1000,function() {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = 32 + rnd.random(height(x, y) - 32);
			if( get(x, y, z) == ROCK && around(x, y, z, EMPTY) ) {
				set(x, y, z, fossil);
				return true;
			}
			return false;
		});
		
		// teintures
		var stain = alloc(BStainOrange);
		var empty = alloc(BStainEmpty);
		var n = 30;
		var tries = n*50;
		while(n>0 && tries-->0) {
			var x = rnd.random(size);
			var y = rnd.random(size);
			var z = rnd.random(24)+12;
			if( get(x,y,z)==EMPTY ) {
				while( !isSolidAt(x,y,z-1) )
					z--;
				elipse(4,4,5, function(dx,dy,dz) {
					var x=x+dx, y=y+dy, z=z+dz;
					if( rnd.random(100)<30 && get(x,y,z)==EMPTY && isSolidAt(x,y,z-1) )
						set(x,y,z, rnd.random(100)<60 ? stain : empty);
				});
				n--;
			}
		}
	}

	// ---------------------------------------------------------------- Gray Haven (anadido del port)

	/** primera altura de las mesetas (lo de debajo y por encima del agua son las tierras bajas) */
	var ghFoot : Int;
	/** bosque de cada columna: 0 = llano o meseta, 1..255 = cada vez mas espeso */
	var ghForest : haxe.io.Bytes;
	/** troncos y tallos de cactus puestos, para dejar sitio entre ellos */
	var ghTaken : haxe.io.Bytes;

	static function ghSorted( v : Array<Float> ) {
		v.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		return v;
	}

	/**
	 * Alturas por cuantiles del ruido, asi cada planeta tiene las mismas proporciones: el 15 % mas bajo bajo el agua, las tierras
	 * bajas onduladas y una cuesta suave hasta el pie de las mesetas; el 15 % mas alto se queda en ese pie y ghCuesta lo levanta
	 */
	function ghHeights() {
		var n = size * size;
		var v = ghSorted([for( p in 0...n ) realHeight(p)]);
		inline function q( f : Float ) return v[Std.int(f * (n - 1))];
		var lo = v[0] - 0.001, hi = v[n - 1] + 0.001;
		var levels = [
			{ v : lo, h : -14 }, { v : q(0.07), h : -5 }, { v : q(0.15), h : 1 }, { v : q(0.55), h : 4 }, { v : q(0.80), h : 8 },
			{ v : q(0.845), h : 12 }, { v : hi, h : 12 },
		];
		// cuantiles iguales (planeta muy liso): cada nivel un poco por encima del anterior
		for( i in 1...levels.length )
			if( levels[i].v <= levels[i - 1].v ) levels[i].v = levels[i - 1].v + 1e-6;
		fillHeight(levels);
		ghFoot = waterLevel + 12;
	}

	/** la roca que fillSoil deja arriba (sobre todo en las mesetas) se tapa con 1 a 3 de tierra; las paredes y el borde de las mesetas se quedan en roca */
	function ghTopsoil() {
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( h <= waterLevel ) continue;
				var a = (p << HBITS) + h - 1;
				var low = height(x - 1, y);
				for( d in [height(x + 1, y), height(x, y - 1), height(x, y + 1)] ) if( d < low ) low = d;
				if( h - low >= 4 ) {
					for( i in 0...8 )
						if( fget(a - i) == SOIL ) fset(a - i, ROCK);
					continue;
				}
				if( fget(a) != ROCK ) continue;
				for( i in 0...1 + rnd.random(3) )
					if( fget(a - i) == ROCK ) fset(a - i, SOIL);
			}
	}

	/**
	 * Las mesetas: por un lado suben suave (0,8 por bloque) y arriba son llanas del todo hasta el otro lado, que cae de golpe. Cada
	 * meseta (un trozo de montana unido) tiene su lado suave, de una direccion que cambia despacio por el planeta, y la altura de su
	 * llano sale de su fondo en esa direccion: la subida ocupa un 40 % y el llano el resto (24 por encima del pie como mucho; las
	 * pequenas, mas bajas), donde se puede construir. La subida se mide hacia atras en tres direcciones (de frente y a 29 grados)
	 * y se toma la mas corta: los lados tambien bajan
	 */
	function ghCuesta() {
		var n = size * size;
		var foot = ghFoot;
		var mount = haxe.io.Bytes.alloc(n);
		for( p in 0...n ) if( hval(p) >= foot ) mount.set(p, 1);
		// trozos de montana unidos (4 vecinas, dando la vuelta al mundo) y la direccion de su lado suave, la del ruido en su centro
		var comp = [for( p in 0...n ) -1];
		var compAng = new Array<Float>();
		initPerlin(0.4);
		var stack = new Array<Int>();
		for( p0 in 0...n ) {
			if( mount.get(p0) == 0 || comp[p0] >= 0 ) continue;
			var c = compAng.length;
			var x0 = p0 % size, y0 = Std.int(p0 / size);
			var sx = 0., sy = 0., cnt = 0;
			comp[p0] = c;
			stack.push(p0);
			while( stack.length > 0 ) {
				var p = stack.pop();
				var x = p % size, y = Std.int(p / size);
				sx += realDist(x - x0);
				sy += realDist(y - y0);
				cnt++;
				for( q in [real(x + 1) + y * size, real(x - 1) + y * size, x + real(y + 1) * size, x + real(y - 1) * size] )
					if( mount.get(q) != 0 && comp[q] < 0 ) {
						comp[q] = c;
						stack.push(q);
					}
			}
			var cx = real(x0 + Math.round(sx / cnt)), cy = real(y0 + Math.round(sy / cnt));
			compAng.push((perlin2D(cx, cy) + 1) * Math.PI * 1.5);
		}
		// lo que se avanza en el mismo trozo desde p en la direccion a (como mucho max)
		inline function run( x : Int, y : Int, a : Float, c : Int, max : Int ) {
			var dx = Math.cos(a), dy = Math.sin(a), k = 1;
			while( k <= max ) {
				var q = real(x + Math.round(dx * k)) + real(y + Math.round(dy * k)) * size;
				if( comp[q] != c ) break;
				k++;
			}
			return k - 1;
		}
		var back = [for( p in 0...n ) 0], depth = [for( c in compAng ) 0];
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size, c = comp[p];
				if( c < 0 ) continue;
				var a = compAng[c] + Math.PI;
				var b0 = run(x, y, a, c, 128);
				var b = b0;
				for( da in [0.5, -0.5] ) {
					var r = run(x, y, a + da, c, b);
					if( r < b ) b = r;
				}
				back[p] = b;
				var d = b0 + run(x, y, compAng[c], c, 128) + 1;
				if( d > depth[c] ) depth[c] = d;
			}
		for( p in 0...n ) {
			var c = comp[p];
			if( c < 0 ) continue;
			var top = Math.min(24., depth[c] * 0.4 * 0.8);
			setHeight(p % size, Std.int(p / size), foot + Std.int(Math.min(top, back[p] * 0.8)));
		}
	}

	/** el fondo del agua: 2 bloques de arena y 3 de tierra por encima de la roca (fillSoil dejaba roca al aire bajo el agua) */
	function ghLakeBed() {
		var sand = alloc(BGrayHavenSand);
		for( p in 0...size * size ) {
			var h = hval(p);
			if( h > waterLevel ) continue;
			var a = (p << HBITS) + h - 1;
			for( i in 0...5 )
				if( h - 1 - i > 0 && fget(a - i) != EMPTY && fget(a - i) != WATER ) fset(a - i, i < 2 ? sand : SOIL);
		}
	}

	/** smoothHeight solo lejos de las mesetas: su corte se queda brusco */
	function ghSmooth() {
		var n = size * size;
		var src = haxe.io.Bytes.alloc(n);
		for( p in 0...n ) src.set(p, hval(p));
		for( y in 0...size )
			for( x in 0...size ) {
				inline function at( dx : Int, dy : Int ) return src.get(real(x + dx) + real(y + dy) * size);
				var h = at(0, 0), a = at(-1, 0), b = at(1, 0), c = at(0, -1), d = at(0, 1);
				if( h >= ghFoot || a >= ghFoot || b >= ghFoot || c >= ghFoot || d >= ghFoot ) continue;
				perlin.setByte(outHeight + x + y * size, ((h << 2) + (a + b + c + d) * 3 + 7) >> 4);
			}
	}

	inline function ghLowland( h : Int ) return h > waterLevel && h < ghFoot;

	/** bosque y llano: un ruido grande con algo de detalle; el llano es 2/7 de las tierras bajas (20 % del planeta frente a 50 %) */
	function ghForestMask() {
		var n = size * size;
		initPerlin(1.5);
		var f = [for( p in 0...n ) perlin2D(p % size, Std.int(p / size))];
		initPerlin(5);
		for( p in 0...n ) f[p] += 0.35 * perlin2D(p % size, Std.int(p / size));
		var low = ghSorted([for( p in 0...n ) if( ghLowland(hval(p)) ) f[p]]);
		ghForest = haxe.io.Bytes.alloc(n);
		if( low.length == 0 ) return;
		var t = low[Std.int(low.length * 2 / 7)];
		var dense = low[Std.int((low.length - 1) * 0.97)];
		var spread = dense > t ? dense - t : 1.;
		for( p in 0...n ) {
			if( !ghLowland(hval(p)) || f[p] <= t ) continue;
			var k = 1 + Std.int((f[p] - t) / spread * 254);
			ghForest.set(p, k > 255 ? 255 : k);
		}
	}

	/** columnas de las anomalias de la superficie (stageDecor): la vegetacion no se pone en ellas */
	var ghBlocked : haxe.io.Bytes;

	/**
	 * La vegetacion, despues de las anomalias (DetailsGenerator.stageDecor) y fuera de sus cajas: arboles, cactus, corales,
	 * plantas y champiteintes, cada uno con su azar
	 */
	function ghDecor( blocked : haxe.io.Bytes ) {
		ghBlocked = blocked;
		// coverAll ya ha cubierto la tierra al aire: el suelo de arriba es el suelo de Gray Haven
		ghCovered = alloc(BGrayHavenSoil);
		rnd = stream(biomeName + "/decor/trees");
		ghTrees();
		rnd = stream(biomeName + "/decor/cacti");
		ghCacti();
		rnd = stream(biomeName + "/decor/corals");
		ghCorals();
		rnd = stream(biomeName + "/decor/plants");
		ghPlants();
		rnd = stream(biomeName + "/decor/stains");
		ghStains();
		ghBlocked = null;
	}

	/** la tierra cubierta (suelo de Gray Haven) en stageDecor, que va despues de coverAll; -1 antes */
	var ghCovered = -1;

	/** una columna de suelo libre: tierra (o suelo) arriba, aire encima y fuera de las anomalias */
	inline function ghGround( p : Int, h : Int ) {
		var g = fget((p << HBITS) + h - 1);
		return h > waterLevel && (g == SOIL || g == ghCovered) && fget((p << HBITS) + h) == EMPTY && (ghBlocked == null || ghBlocked.get(p) == 0);
	}

	/** algo puesto en ghTaken a menos de d columnas */
	function ghNear( x : Int, y : Int, d : Int ) {
		for( dy in -d...d + 1 )
			for( dx in -d...d + 1 )
				if( ghTaken.get(real(x + dx) + real(y + dy) * size) != 0 )
					return true;
		return false;
	}

	/** suelo casi llano alrededor (los arboles no se ponen al borde de una meseta) */
	function ghFlat( x : Int, y : Int, h : Int ) {
		for( d in [[1, 0], [-1, 0], [0, 1], [0, -1]] ) {
			var dh = height(x + d[0], y + d[1]) - h;
			if( dh > 2 || dh < -2 ) return false;
		}
		return true;
	}

	/** arboles cerca unos de otros en el bosque (mas en lo espeso, con huecos en el borde); en el llano y las mesetas, alguno suelto */
	function ghTrees() {
		var trunk = alloc(BGrayHavenTreeTrunk), leaves = alloc(BGrayHavenLeaves), easy = alloc(BGrayHavenLeavesEasy);
		ghTaken = haxe.io.Bytes.alloc(size * size);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( !ghGround(p, h) ) continue;
				var f = ghForest.get(p);
				var chance = f == 0 ? 0.0015 : 0.02 + 0.05 * f / 255;
				if( rnd.rand() >= chance ) continue;
				if( ghNear(x, y, f == 0 ? 6 : (f > 150 ? 3 : 4)) || !ghFlat(x, y, h) ) continue;
				ghTaken.set(p, 1);
				if( rnd.random(4) == 0 )
					ghRoundTree(x, y, h, trunk, leaves);
				else
					ghCrossTree(x, y, h, trunk, easy);
			}
	}

	/**
	 * El arbol recto de Gray Haven, de hojas simples y sin huecos: alrededor del tronco, capas de 3 x 3 llenas que alternan con
	 * capas en cruz (con brazos de 2 en la mitad de abajo); arriba una cruz y la punta
	 */
	function ghCrossTree( x : Int, y : Int, h : Int, trunk : Int, easy : Int ) {
		var height = 10 + rnd.random(4);
		var top = h + height;
		for( z in h...top ) set(x, y, z, trunk);
		inline function leaf( dx : Int, dy : Int, z : Int ) oset(x + dx, y + dy, z, easy);
		var start = h + 3 + rnd.random(2);
		for( z in start...top ) {
			var wide = z < start + ((top - start) >> 1);
			if( (top - 1 - z) & 1 == 0 ) {
				for( dx in -1...2 )
					for( dy in -1...2 )
						if( dx != 0 || dy != 0 ) leaf(dx, dy, z);
			} else
				for( d in [[1, 0], [-1, 0], [0, 1], [0, -1]] ) {
					leaf(d[0], d[1], z);
					if( wide ) leaf(d[0] * 2, d[1] * 2, z);
				}
		}
		for( d in [[1, 0], [-1, 0], [0, 1], [0, -1]] ) leaf(d[0], d[1], top);
		leaf(0, 0, top);
		leaf(0, 0, top + 1);
	}

	/** el arbol redondo: tronco algo mas bajo y una copa en bola llena de hojas que caen (las de Gray Haven) */
	function ghRoundTree( x : Int, y : Int, h : Int, trunk : Int, leaves : Int ) {
		var height = 8 + rnd.random(3);
		var top = h + height;
		for( z in h...top ) set(x, y, z, trunk);
		var r = 2.4 + rnd.rand() * 0.8, rz = 2.0 + rnd.rand() * 0.5;
		var cz = top - 1;
		elipse(r, r, rz, function(dx, dy, dz) {
			if( dx == 0 && dy == 0 && dz < 1 ) return;
			oset(x + dx, y + dy, cz + dz, leaves);
		});
	}

	/** columnas de cactus de 3 a 5 de alto (tallos y un fruto que alumbra arriba): muchas en el bosque, pocas fuera */
	function ghCacti() {
		var stem = alloc(BGrayHavenCactiStem), fruit = alloc(BGrayHavenCactiFruit);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( !ghGround(p, h) ) continue;
				var f = ghForest.get(p);
				if( rnd.rand() >= (f == 0 ? 0.0008 : 0.008) ) continue;
				if( ghNear(x, y, 2) ) continue;
				var n = 2 + rnd.random(3);
				var ok = true;
				for( z in h...h + n + 1 )
					if( get(x, y, z) != EMPTY ) ok = false;
				if( !ok ) continue;
				ghTaken.set(p, 2);
				for( z in h...h + n ) set(x, y, z, stem);
				set(x, y, h + n, fruit);
			}
	}

	/**
	 * corales en los sitios abiertos (llano y mesetas): grupos de 1 a 4 bloques, alguno de dos de alto; casi ninguno en el bosque.
	 * En cada grupo, de 0 a 2 bloques de citronox de mas (ghCitronox), puestos despues de todos los corales: no quitan ninguno
	 */
	function ghCorals() {
		var coral = alloc(BGrayHavenLandCoral);
		var heaps = [];
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( !ghGround(p, h) ) continue;
				if( rnd.rand() >= (ghForest.get(p) == 0 ? 0.0025 : 0.0001) ) continue;
				var placed = false;
				for( i in 0...1 + rnd.random(3) ) {
					var cx = real(x + rnd.random(3) - 1), cy = real(y + rnd.random(3) - 1);
					var cp = cx + cy * size, ch = hval(cp);
					if( ch != h || !ghGround(cp, ch) ) continue;
					set(cx, cy, ch, coral);
					placed = true;
					if( rnd.random(6) == 0 ) oset(cx, cy, ch + 1, coral);
				}
				if( placed ) heaps.push(p);
			}
		var cit = stream(biomeName + "/decor/citronox");
		for( p in heaps ) ghCitronox(cit, coral, p % size, Std.int(p / size), hval(p));
	}

	/**
	 * El citronox de Gray Haven de un grupo de corales: la mitad de los grupos ninguno, un tercio uno y un sexto dos, junto a los
	 * corales (en el suelo libre de su cuadro de 3 x 3) o encima de uno. Con su propio azar: los corales salen igual que sin el
	 */
	function ghCitronox( cit : gen.Rng, coral : Int, x : Int, y : Int, h : Int ) {
		var r = cit.random(6);
		var n = r < 3 ? 0 : r < 5 ? 1 : 2;
		if( n == 0 ) return;
		var citronox = alloc(BGrayHavenCitronox);
		for( k in 0...12 ) {
			if( n == 0 ) break;
			var cx = real(x + cit.random(3) - 1), cy = real(y + cit.random(3) - 1);
			var cp = cx + cy * size, ch = hval(cp);
			if( ch != h ) continue;
			if( ghGround(cp, ch) ) {
				set(cx, cy, ch, citronox);
				n--;
			} else if( get(cx, cy, ch) == coral && get(cx, cy, ch + 1) == EMPTY ) {
				set(cx, cy, ch + 1, citronox);
				n--;
			}
		}
	}

	/**
	 * Las plantas repartidas un poco por todas partes, mas en unos sitios que en otros (un ruido): las pequenas sobre todo en el
	 * llano y las altas sobre todo en el bosque; de cada una, la variante con flor de vez en cuando
	 */
	function ghPlants() {
		var plant = alloc(BGrayHavenBasicPlant), plantF = alloc(BGrayHavenBasicPlantFlowering);
		var tall = alloc(BGrayHavenTallPlant), tallF = alloc(BGrayHavenTallPlantFlowering);
		initPerlin(6);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( !ghGround(p, h) ) continue;
				var patch = perlin2D(x, y);
				var forest = ghForest.get(p) != 0;
				var pTall = forest ? 0.045 + 0.03 * patch : 0.01 + 0.008 * patch;
				var pShort = forest ? 0.06 + 0.04 * patch : 0.12 + 0.06 * patch;
				var r = rnd.rand();
				if( r < pTall )
					set(x, y, h, rnd.random(100) < 35 ? tallF : tall);
				else if( r < pTall + pShort )
					set(x, y, h, rnd.random(100) < 30 ? plantF : plant);
			}
	}

	/** matas de champiteintes rosas en un planeta normal (ghStains) */
	static inline var GH_STAINS = 4;

	/**
	 * Champiteintes rosas en lo alto de las mesetas, en matas como las naranjas de los Sables arides (addMarsDetails): el centro
	 * de una mata, en el llano de arriba (sus 4 vecinas a la misma altura, a 4 del pie como poco); en un disco de radio 4, una
	 * columna de suelo libre de cada tres, a 2 de altura del centro como mucho, lleva una, rosa 6 veces de cada 10 y muerta si no.
	 * GH_STAINS matas en un planeta normal (por superficie: 1 en uno pequeno, 9 en uno grande): unas 25 rosas en uno normal (5 y
	 * 60 en uno pequeno y uno grande), menos que las naranjas de los Sables arides (85). Despues de las plantas y con su azar: lo
	 * demas sale igual que sin ellas
	 */
	function ghStains() {
		var stain = alloc(BStainPink), empty = alloc(BStainEmpty);
		var n = Math.round(GH_STAINS * size * size / (256 * 256)), tries = n * 200;
		while( n > 0 && tries-- > 0 ) {
			var x = rnd.random(size), y = rnd.random(size);
			var p = x + y * size, h = hval(p);
			if( h < ghFoot + 4 || !ghGround(p, h) ) continue;
			if( height(x + 1, y) != h || height(x - 1, y) != h || height(x, y + 1) != h || height(x, y - 1) != h ) continue;
			elipse(4, 4, 0, function(dx, dy, dz) {
				var px = real(x + dx), py = real(y + dy);
				var pp = px + py * size, ph = hval(pp);
				if( rnd.random(100) < 30 && ph - h <= 2 && h - ph <= 2 && ghGround(pp, ph) )
					set(px, py, ph, rnd.random(100) < 60 ? stain : empty);
			});
			n--;
		}
	}

	/**
	 * SOIL es la tierra de Gray Haven: al aire se cubre de hierba (BFCover: el suelo de Gray Haven) en coverAll, como la tierra roja.
	 * Aqui solo el suelo con flores, bloque a bloque (de 2 a 8 % segun un ruido, sin manchas), en la tierra de la superficie (lo
	 * primero desde arriba sin contar las plantas, los arboles, los cactus y los corales)
	 */
	function ghSoilCover() {
		var flowers = alloc(BGrayHavenFloweringSoil);
		var skip = [for( id in 0...blocks.length ) id == EMPTY || (btrans[id] && id != WATER)];
		for( k in [BGrayHavenLeaves, BGrayHavenLeavesEasy, BGrayHavenTreeTrunk, BGrayHavenLandCoral, BGrayHavenCitronox, BGrayHavenCactiStem, BGrayHavenCactiFruit] ) {
			var id = alloc(k);
			while( skip.length <= id ) skip.push(false);
			skip[id] = true;
		}
		initPerlin(5);
		for( y in 0...size )
			for( x in 0...size ) {
				var base = (x + y * size) << HBITS;
				var z = HEIGHT - 1;
				while( z > 0 && skip[fget(base + z)] ) z--;
				if( fget(base + z) == SOIL && rnd.rand() < 0.05 + 0.03 * perlin2D(x, y) ) fset(base + z, flowers);
			}
	}

	/**
	 * Las grutas de addCaves se quedan a 5 bloques del aire como poco: por arriba (llegaban a la superficie de las tierras bajas) y
	 * de lado (si no, abrian ranuras en las paredes de las mesetas). Lo que salia por encima de la superficie se queda en aire
	 */
	function ghCaveRoof() {
		var n = size * size;
		var low = haxe.io.Bytes.alloc(n);
		for( y in 0...size )
			for( x in 0...size ) {
				var m = 255;
				for( dy in -2...3 )
					for( dx in -2...3 ) {
						var v = height(x + dx, y + dy);
						if( v < m ) m = v;
					}
				low.set(x + y * size, m);
			}
		for( p in 0...n ) {
			var h = hval(p);
			var a = p << HBITS;
			var limit = low.get(p) - 5;
			if( limit < 1 ) limit = 1;
			for( z in limit...h )
				if( fget(a + z) == CAVE ) fset(a + z, z >= h - 4 ? SOIL : ROCK);
			for( z in h...HEIGHT )
				if( fget(a + z) == CAVE ) fset(a + z, EMPTY);
		}
	}

	/**
	 * Entradas a las grutas, una cada 6400 columnas (24 en un planeta grande): desde el suelo llano de las tierras bajas, una rampa ancha (5 de ancho)
	 * que baja hasta una gruta que pase de 6 a 14 bloques por debajo, con alguna phosphomousse en sus paredes
	 */
	function ghCaveEntrances() {
		for( i in 0...Math.ceil(size * size / 6400) ) {
			var ntry = 600;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				var h = height(x, y);
				if( !ghLowland(h) || !ghFlat(x, y, h) ) continue;
				var cz = -1;
				var z = h - 6;
				while( z > h - 15 && z > 1 ) {
					if( get(x, y, z) == CAVE ) {
						cz = z;
						break;
					}
					z--;
				}
				if( cz < 0 ) continue;
				var a = rnd.rand() * Math.PI * 2, dx = Math.cos(a), dy = Math.sin(a);
				var len = h - cz + 3;
				// la boca (donde la rampa sale al aire): tierra baja y llana, sin agua a menos de 10 columnas
				var ox = Math.round(x + dx * (h - cz) * 1.6), oy = Math.round(y + dy * (h - cz) * 1.6), oh = height(ox, oy);
				if( oh < waterLevel + 3 || !ghLowland(oh) || !ghFlat(ox, oy, oh) ) continue;
				var wet = false;
				for( wy in -10...11 )
					for( wx in -10...11 )
						if( get(ox + wx, oy + wy, waterLevel) == WATER ) wet = true;
				if( wet ) continue;
				for( k in 0...len ) {
					var px = Math.round(x + dx * k * 1.6), py = Math.round(y + dy * k * 1.6), pz = cz + k;
					elipse(2.5, 2.5, 1.7, function(ex, ey, ez) {
						var c = get(px + ex, py + ey, pz + ez);
						if( c == ROCK || c == SOIL ) set(px + ex, py + ey, pz + ez, CAVE);
					});
				}
				// unas phosphomousses sobre las paredes de la rampa: se ve de lejos que hay una gruta
				var glow = alloc(BGrayHavenPhosphomoss);
				var left = 3;
				for( t in 0...60 ) {
					if( left == 0 ) break;
					var k = 1 + rnd.random(len - 2);
					var gx = Math.round(x + dx * k * 1.6) + rnd.random(7) - 3, gy = Math.round(y + dy * k * 1.6) + rnd.random(7) - 3, gz = cz + k + rnd.random(3) - 1;
					if( get(gx, gy, gz) == CAVE && ghTouchesRock(gx, gy, gz) ) {
						set(gx, gy, gz, glow);
						left--;
					}
				}
				break;
			}
		}
	}

	/**
	 * La phosphomousse violeta sobre las paredes, el suelo y el techo de las grutas (en el aire, pegada a la roca: sale de ella), en
	 * grupitos de 1 a 3 bloques repartidos
	 */
	/** una de las 6 vecinas es roca o tierra (la phosphomousse crece sobre ella) */
	function ghTouchesRock( x : Int, y : Int, z : Int ) {
		for( d in [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]] ) {
			var c = get(x + d[0], y + d[1], z + d[2]);
			if( c == ROCK || c == SOIL ) return true;
		}
		return false;
	}

	function ghCaveGlow() {
		var purple = alloc(BGrayHavenPhosphomoss);
		for( i in 0...Math.ceil(size * size / 600) ) {
			var ntry = 200;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				var zmax = height(x, y);
				if( zmax <= 2 ) continue;
				var z = rnd.random(zmax);
				if( get(x, y, z) != CAVE ) continue;
				var left = 1 + rnd.random(3);
				for( k in 0...24 ) {
					if( left == 0 ) break;
					var cx = x + rnd.random(5) - 2, cy = y + rnd.random(5) - 2, cz = z + rnd.random(5) - 2;
					// en el aire de la gruta, pegada a la roca (suelo, techo o pared): sale de ella, no esta dentro
					if( get(cx, cy, cz) == CAVE && ghTouchesRock(cx, cy, cz) ) {
						set(cx, cy, cz, purple);
						left--;
					}
				}
				break;
			}
		}
	}

	/**
	 * vetas de eterium de Gray Haven por 10 000 columnas (ghEtherium): unas 900 cargas azules por planeta de media (200, 810 y
	 * 1820 en uno pequeno, normal y grande), como las Terres Rouges (970) y las Sables arides (1010)
	 */
	static inline var GH_ETHERIUM = 8.8;

	/** una de las 6 vecinas es aire (de la superficie o de una gruta): el bloque se ve */
	function ghTouchesAir( x : Int, y : Int, z : Int ) {
		for( d in [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]] ) {
			var c = get(x + d[0], y + d[1], z + d[2]);
			if( c == EMPTY || c == CAVE ) return true;
		}
		return false;
	}

	/**
	 * El eterium de Gray Haven (anadido del port): vetas de 2 a 5 bloques en la roca al aire (paredes, techos y suelos de las
	 * grutas, acantilados y cimas de las mesetas), por todo el planeta, con un bloque de eterium puro de vez en cuando (1 de cada 8,
	 * como addCaveCrystals). Cada veta empieza en la primera roca al aire de una columna al azar, desde una altura al azar
	 */
	function ghEtherium() {
		var ore = alloc(BGrayHavenEtherium), pure = alloc(BBlueCrystalDense);
		for( i in 0...Math.round(size * size * GH_ETHERIUM / 10000) ) {
			var ntry = 50;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				var zmax = height(x, y);
				var z = rnd.random(zmax + 1);
				while( z <= zmax && (get(x, y, z) != ROCK || !ghTouchesAir(x, y, z)) )
					z++;
				if( z > zmax ) continue;
				var left = 2 + rnd.random(4);
				for( k in 0...40 ) {
					if( left == 0 ) break;
					var cx = k == 0 ? x : x + rnd.random(3) - 1, cy = k == 0 ? y : y + rnd.random(3) - 1, cz = k == 0 ? z : z + rnd.random(3) - 1;
					if( get(cx, cy, cz) != ROCK || !ghTouchesAir(cx, cy, cz) ) continue;
					set(cx, cy, cz, rnd.random(8) == 0 ? pure : ore);
					left--;
				}
				break;
			}
		}
	}

	// ---------------------------------------------------------------- los Treefonds (BIHollows), anadido del port

	/** salas de las cavernas (hoChambers), para unirlas con galerias */
	var hoRooms : Array<{ x : Int, y : Int, z : Int }>;
	/** las entradas puestas (hoEntrances: x, y y suelo del monticulo, direccion de salida de la rampa en grados), para GenMain */
	public var hoEntranceList : Array<Array<Int>> = [];
	/** columnas en las que hoDecor no pone nada (las cajas de las anomalias de las grutas) */
	var hoBlocked : haxe.io.Bytes;

	/**
	 * Alturas por cuantiles del ruido, como Gray Haven: el 17 % mas bajo bajo el agua (10 de fondo como mucho, para que las salas
	 * pasen por debajo con su techo de roca), llanos ondulados y unas colinas bajas (24 sobre el mar como mucho)
	 */
	function hoHeights() {
		var n = size * size;
		var v = ghSorted([for( p in 0...n ) realHeight(p)]);
		inline function q( f : Float ) return v[Std.int(f * (n - 1))];
		var levels = [
			{ v : v[0] - 0.001, h : -10 }, { v : q(0.09), h : -4 }, { v : q(0.17), h : 1 }, { v : q(0.55), h : 4 },
			{ v : q(0.85), h : 9 }, { v : q(0.97), h : 18 }, { v : v[n - 1] + 0.001, h : 24 },
		];
		for( i in 1...levels.length )
			if( levels[i].v <= levels[i - 1].v ) levels[i].v = levels[i - 1].v + 1e-6;
		fillHeight(levels);
	}

	/**
	 * Monticulos de tierra redondos (radio 4 a 8, de 2 a 4 de alto), uno cada 2500 columnas, en tierra firme lejos del agua: pocos,
	 * para que un monticulo haga pensar en una entrada (hoEntrances)
	 */
	function hoMounds() {
		for( i in 0...Math.ceil(size * size / 2500) ) {
			var ntry = 50;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				if( height(x, y) < waterLevel + 3 ) continue;
				var r = 4 + rnd.random(5), top = 2 + rnd.random(3);
				var wet = false;
				for( dy in -r - 2...r + 3 )
					for( dx in -r - 2...r + 3 )
						if( height(x + dx, y + dy) <= waterLevel + 1 ) wet = true;
				if( wet ) continue;
				for( dy in -r...r + 1 )
					for( dx in -r...r + 1 ) {
						var d = Math.sqrt(dx * dx + dy * dy) / r;
						if( d > 1 ) continue;
						var up = Math.round(top * (1 - d * d));
						if( up <= 0 ) continue;
						var h = height(x + dx, y + dy);
						for( z in h...h + up ) set(x + dx, y + dy, z, SOIL);
						setHeight(x + dx, y + dy, h + up);
					}
				break;
			}
		}
	}

	/**
	 * Las salas, en dos pisos que no se tocan: una cada 1400 columnas, la mitad abajo (elipsoides de 20 a 42 de ancho y 10 a 16
	 * de alto, centro entre z 8 y 16) y la otra arriba (18 a 36 de ancho, 8 a 16 de alto, centro entre z 35 y 43), el suelo mas
	 * llano que la boveda y el borde deformado por un perlin. Cada sala unida a las dos mas cercanas a las que se llega en
	 * pendiente suave (4 de alto por cada 10 de largo como mucho) por una galeria de 4 a 5 de ancho, de suelo a suelo: entre los
	 * dos pisos, galerias largas que suben poco a poco, nunca un pozo. Lo que suba demasiado cerca de la superficie lo tapa hoRoof
	 */
	function hoChambers() {
		hoRooms = [];
		initPerlin(3);
		for( i in 0...Math.ceil(size * size / 1400) ) {
			var x = rnd.random(size), y = rnd.random(size);
			var deep = rnd.random(2) == 0;
			var rx = deep ? 10 + rnd.random(12) : 9 + rnd.random(10), ry = deep ? 10 + rnd.random(12) : 9 + rnd.random(10);
			var rz = deep ? 5 + rnd.random(4) : 4 + rnd.random(5);
			var z = deep ? 8 + rnd.random(9) : 35 + rnd.random(9);
			// la galeria entra a ras del suelo de la sala (su centro, 1 por encima del suelo)
			hoRooms.push({ x : x, y : y, z : z - Std.int(rz * 0.6) + 1 });
			for( dz in -rz...rz + 1 ) {
				var zz = z + dz;
				if( zz < 3 ) continue;
				var fz = dz < 0 ? dz / (rz * 0.6) : dz / rz;
				for( dy in -ry...ry + 1 )
					for( dx in -rx...rx + 1 ) {
						var fx = dx / rx, fy = dy / ry;
						var d = fx * fx + fy * fy + fz * fz;
						if( d > 1.3 || d > 1 + 0.3 * perlin3D(x + dx, y + dy, zz) ) continue;
						var c = get(x + dx, y + dy, zz);
						if( c == ROCK || c == SOIL ) set(x + dx, y + dy, zz, CAVE);
					}
			}
		}
		for( a in hoRooms ) {
			var near = [for( b in hoRooms ) if( b != a && hoDist(a, b) < 90 * 90 && hoGentle(a, b) ) b];
			near.sort(function(p, q) return hoDist(a, p) - hoDist(a, q));
			for( k in 0...(near.length < 2 ? near.length : 2) )
				hoTunnel(a, near[k]);
		}
	}

	/** de a a b se sube o se baja 4 bloques por cada 10 de largo como mucho */
	function hoGentle( a : { x : Int, y : Int, z : Int }, b : { x : Int, y : Int, z : Int } ) {
		var dx = realDist(b.x - a.x), dy = realDist(b.y - a.y), dz = b.z - a.z;
		return dz * dz * 100 <= (dx * dx + dy * dy) * 16;
	}

	function hoDist( a : { x : Int, y : Int, z : Int }, b : { x : Int, y : Int, z : Int } ) {
		var dx = realDist(b.x - a.x), dy = realDist(b.y - a.y), dz = b.z - a.z;
		return dx * dx + dy * dy + dz * dz;
	}

	/** una galeria de a hasta b, que ondula un poco */
	function hoTunnel( a : { x : Int, y : Int, z : Int }, b : { x : Int, y : Int, z : Int } ) {
		var dx = realDist(b.x - a.x), dy = realDist(b.y - a.y), dz = b.z - a.z;
		var n = Std.int(Math.max(Math.abs(dx), Math.max(Math.abs(dy), Math.abs(dz))));
		if( n == 0 ) return;
		var len = Math.sqrt(dx * dx + dy * dy);
		var px = len > 0 ? -dy / len : 0., py = len > 0 ? dx / len : 0.;
		var ph = rnd.rand() * Math.PI * 2, w = 1 + rnd.random(3);
		var r = 2 + rnd.rand() * 0.6;
		for( k in 0...n + 1 ) {
			var t = k / n;
			var o = Math.sin(t * Math.PI * w + ph) * 3;
			var x = Math.round(a.x + dx * t + px * o), y = Math.round(a.y + dy * t + py * o), z = Math.round(a.z + dz * t);
			elipse(r, r, 1.8, function(ex, ey, ez) {
				var c = get(x + ex, y + ey, z + ez);
				if( c == ROCK || c == SOIL ) set(x + ex, y + ey, z + ez, CAVE);
			});
		}
	}

	/**
	 * Nada hueco a menos de 6 bloques de lo mas bajo del suelo o del fondo del mar en 5 x 5 columnas: lo que sube tanto se vuelve a
	 * llenar (tierra cerca de la superficie, roca debajo). El mar no puede entrar en las grutas al generar ni al cargar el planeta.
	 * Lo que las galerias de addCaves abrieron por encima del suelo vuelve a ser agua (hasta el nivel del mar) o aire
	 */
	function hoRoof() {
		var n = size * size;
		var low = haxe.io.Bytes.alloc(n);
		for( y in 0...size )
			for( x in 0...size ) {
				var m = 255;
				for( dy in -2...3 )
					for( dx in -2...3 ) {
						var v = height(x + dx, y + dy);
						if( v < m ) m = v;
					}
				low.set(x + y * size, m);
			}
		for( p in 0...n ) {
			var h = hval(p);
			var a = p << HBITS;
			var limit = low.get(p) - 6;
			if( limit < 1 ) limit = 1;
			for( z in limit...h )
				if( fget(a + z) == CAVE ) fset(a + z, z >= h - 4 ? SOIL : ROCK);
			for( z in h...HEIGHT )
				if( fget(a + z) == CAVE ) fset(a + z, z <= waterLevel ? WATER : EMPTY);
		}
	}

	/**
	 * Entradas, una cada 2500 columnas buscadas (7, 27 y 59 en un planeta pequeno, normal y grande): en tierra firme y llana, sin
	 * agua a menos de 12 columnas, sobre una gruta de 7 a 34 bloques por debajo. Un monticulo de tierra redondo (5 de alto en
	 * medio) con una puerta de 5 de ancho y 3 de alto a ras de suelo en un lado, enmarcada de Roc (se ve de lejos); detras, una
	 * rampa que baja hasta la gruta
	 */
	function hoEntrances() {
		var roc = alloc(BHollowsRoc);
		for( i in 0...Math.ceil(size * size / 2500) ) {
			var ntry = 600;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				var h = height(x, y);
				if( h < waterLevel + 3 || !hoFlat(x, y, h) ) continue;
				var cz = -1;
				var z = h - 7;
				while( z > h - 35 && z > 2 ) {
					if( get(x, y, z) == CAVE ) {
						cz = z;
						break;
					}
					z--;
				}
				if( cz < 0 ) continue;
				var a = rnd.rand() * Math.PI * 2, dx = Math.cos(a), dy = Math.sin(a);
				var mk = h - cz;
				var mx = Math.round(x + dx * mk * 1.4), my = Math.round(y + dy * mk * 1.4), mh = height(mx, my);
				if( mh < waterLevel + 3 || !hoFlat(mx, my, mh) || mh > h + 3 || mh < h - 3 ) continue;
				var wet = false;
				for( wy in -12...13 )
					for( wx in -12...13 )
						if( height(mx + wx, my + wy) <= waterLevel || height(x + wx, y + wy) <= waterLevel ) wet = true;
				if( wet ) continue;
				// le monticule autour de la bouche
				var r = 6 + rnd.random(2);
				for( ry in -r...r + 1 )
					for( rx in -r...r + 1 ) {
						var d = Math.sqrt(rx * rx + ry * ry) / r;
						if( d > 1 ) continue;
						var up = Math.round(5.5 * (1 - d * d));
						if( up <= 0 ) continue;
						var hh = height(mx + rx, my + ry);
						for( zz in hh...hh + up ) set(mx + rx, my + ry, zz, SOIL);
						setHeight(mx + rx, my + ry, hh + up);
					}
				// la rampe : de la salle jusqu'au sol sous le monticule, puis a plat (une porte a ras de suelo) jusqu'a en sortir
				for( k in 0...mk + Std.int((r + 3) / 1.4) + 1 ) {
					var px = Math.round(x + dx * k * 1.4), py = Math.round(y + dy * k * 1.4);
					var pz = k <= mk ? cz + Math.round(k * (mh - cz) / mk) : mh + 1;
					elipse(2.5, 2.5, 1.7, function(ex, ey, ez) {
						var c = get(px + ex, py + ey, pz + ez);
						if( c == ROCK || c == SOIL ) set(px + ex, py + ey, pz + ez, CAVE);
					});
				}
				// le cadre de la bouche : la terre du monticule et du sol qui borde la rampe devient du Roc
				for( ry in -r - 1...r + 2 )
					for( rx in -r - 1...r + 2 )
						for( zz in mh - 2...mh + 7 ) {
							var px = mx + rx, py = my + ry;
							if( get(px, py, zz) != SOIL ) continue;
							if( get(px + 1, py, zz) == CAVE || get(px - 1, py, zz) == CAVE || get(px, py + 1, zz) == CAVE || get(px, py - 1, zz) == CAVE
								|| get(px, py, zz - 1) == CAVE ) set(px, py, zz, roc);
						}
				hoEntranceList.push([real(mx), real(my), mh, Math.round(a * 180 / Math.PI)]);
				break;
			}
		}
	}

	/** las 8 columnas de alrededor a 1 de altura como mucho */
	function hoFlat( x : Int, y : Int, h : Int ) {
		for( dy in -1...2 )
			for( dx in -1...2 ) {
				var d = height(x + dx, y + dy) - h;
				if( d > 1 || d < -1 ) return false;
			}
		return true;
	}

	/**
	 * Pilares de las grutas, al final (hoDecor: nada los corta despues), entre suelo y techo de roca (de 5 a 30 de alto, en una
	 * sala ancha: gruta a 4 bloques en las cuatro direcciones a media altura), a 7 columnas uno de otro como poco: de 1 x 1 hasta
	 * 8 de alto, 2 x 2 hasta 16, 3 x 3 por encima. Cada columna del pilar va de su suelo a su techo (3 bloques mas abajo o mas
	 * arriba que el centro como mucho): siempre toca los dos. Uno de cada ocho es luminoso entero y la mitad lleva una banda
	 * luminosa hacia el 40 % de su altura (las grutas son muy oscuras: sol 6); zocalo y capitel de Roc alrededor
	 */
	function hoPillars() {
		var pil = alloc(BHollowsPillar), glow = alloc(BHollowsPillarGlow), roc = alloc(BHollowsRoc);
		var placed = [];
		for( i in 0...Math.ceil(size * size / 50) ) {
			var x = rnd.random(size), y = rnd.random(size);
			var h = height(x, y);
			if( h < 10 ) continue;
			var z = 3 + rnd.random(h - 9);
			if( !hoCave(x, y, z) ) continue;
			while( hoCave(x, y, z - 1) ) z--;
			var z0 = z, z1 = z;
			while( hoCave(x, y, z1 + 1) ) z1++;
			if( !hoRockAt(x, y, z0 - 1) || !hoRockAt(x, y, z1 + 1) ) continue;
			var gap = z1 - z0 + 1;
			if( gap < 5 || gap > 30 ) continue;
			var zm = z0 + (gap >> 1);
			if( !hoCave(x + 4, y, zm) || !hoCave(x - 4, y, zm) || !hoCave(x, y + 4, zm) || !hoCave(x, y - 4, zm) ) continue;
			var far = true;
			for( p in placed ) {
				var dx = realDist(p.x - x), dy = realDist(p.y - y);
				if( dx * dx + dy * dy < 49 ) far = false;
			}
			if( !far ) continue;
			var w = gap <= 8 ? 1 : gap <= 16 ? 2 : 3;
			var cols = [], ok = true;
			for( dy in -1...w + 1 )
				for( dx in -1...w + 1 )
					if( !hoFree(x + dx, y + dy) ) ok = false;
			for( dy in 0...w )
				for( dx in 0...w ) {
					var px = x + dx, py = y + dy;
					if( !hoCave(px, py, zm) ) {
						ok = false;
						continue;
					}
					var lo = zm, hi = zm;
					while( lo > z0 - 4 && hoCave(px, py, lo - 1) ) lo--;
					while( hi < z1 + 4 && hoCave(px, py, hi + 1) ) hi++;
					if( !hoRockAt(px, py, lo - 1) || !hoRockAt(px, py, hi + 1) ) ok = false;
					cols.push([px, py, lo, hi]);
				}
			if( !ok ) continue;
			var kind = rnd.random(8);
			var band0 = z0 + Std.int(gap * 0.4), band1 = band0 + (gap > 10 ? 1 : 0);
			for( c in cols )
				for( zz in c[2]...c[3] + 1 )
					set(c[0], c[1], zz, kind == 0 || (kind <= 4 && zz >= band0 && zz <= band1) ? glow : pil);
			for( dy in -1...w + 1 )
				for( dx in -1...w + 1 ) {
					if( dx >= 0 && dx < w && dy >= 0 && dy < w ) continue;
					if( hoCave(x + dx, y + dy, z0) && hoRockAt(x + dx, y + dy, z0 - 1) ) set(x + dx, y + dy, z0, roc);
					if( hoCave(x + dx, y + dy, z1) && hoRockAt(x + dx, y + dy, z1 + 1) ) set(x + dx, y + dy, z1, roc);
				}
			placed.push({ x : x, y : y });
		}
	}

	/** un bloque lleno en el que un pilar puede apoyarse (ni aire, ni agua, ni planta, ni cristal) */
	inline function hoRockAt( x : Int, y : Int, z : Int ) {
		return z > 0 && isSolidAt(x, y, z) && get(x, y, z) != WATER;
	}

	/** roca a eterium en las paredes de las grutas: unas 15 cada 10 000 columnas, sueltas o de dos en dos */
	function hoEtheriumRock() {
		var eth = alloc(BHollowsRockEtherium);
		for( i in 0...Math.ceil(size * size * 15 / 10000) ) {
			var ntry = 200;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				var h = height(x, y);
				if( h < 10 ) continue;
				var z = 2 + rnd.random(h - 9);
				if( get(x, y, z) != ROCK || !around(x, y, z, CAVE) ) continue;
				set(x, y, z, eth);
				if( rnd.random(3) == 0 )
					for( d in [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]] ) {
						var nx = x + d[0], ny = y + d[1], nz = z + d[2];
						if( get(nx, ny, nz) == ROCK && around(nx, ny, nz, CAVE) ) {
							set(nx, ny, nz, eth);
							break;
						}
					}
				break;
			}
		}
	}

	/** el aire de una gruta: vacio y por debajo de la superficie de su columna */
	inline function hoCave( x : Int, y : Int, z : Int ) {
		return z > 1 && z < height(x, y) - 1 && get(x, y, z) == EMPTY;
	}

	inline function hoFree( x : Int, y : Int ) {
		return hoBlocked == null || hoBlocked.get(real(x) + real(y) * size) == 0;
	}

	/**
	 * Lo que vive en las grutas, al final (DetailsGenerator.stageDecor, despues de las anomalias, del agua y de lo que cubre: la
	 * tierra del suelo de las salas se queda sin musgo), fuera de las cajas de las anomalias de las grutas: pilares, tierra en el
	 * suelo, Racinieres, campanillas, concreciones y helechos
	 */
	function hoDecor( blocked : haxe.io.Bytes ) {
		hoBlocked = blocked;
		hoPillars();
		hoFloorDirt();
		hoTrees();
		hoBells();
		hoCitronox();
		hoStains();
		hoConcretions();
		hoFerns();
		hoBlocked = null;
	}

	/** placas de tierra en el suelo de las grutas (un 40 %), de 1 a 2 de grueso */
	function hoFloorDirt() {
		var dirt = alloc(BHollowsDirt);
		initPerlin(4);
		for( y in 0...size )
			for( x in 0...size ) {
				if( !hoFree(x, y) || perlin2D(x, y) < 0.08 ) continue;
				var h = height(x, y);
				var base = (x + y * size) << HBITS;
				for( z in 3...h - 2 ) {
					if( fget(base + z) != EMPTY || fget(base + z - 1) != ROCK ) continue;
					fset(base + z - 1, dirt);
					if( fget(base + z - 2) == ROCK && rnd.random(2) == 0 ) fset(base + z - 2, dirt);
				}
			}
	}

	/**
	 * Racinieres, uno cada 1500 columnas a 12 columnas uno de otro, donde el techo de una gruta esta de 5 a 30 bloques por
	 * debajo de la superficie y la gruta tiene 6 de alto como poco: el tronco va del techo hasta la superficie (atravesando el
	 * agua si la hay) y sale 2 bloques, con un pico de hojas; las raices cuelgan del techo alrededor (radio 2 a 4), de 2 a 7 de
	 * largo y siempre a 3 bloques del suelo como poco, una de cada cinco con la punta luminosa
	 */
	function hoTrees() {
		var trunk = alloc(BHollowsTrunk), leaves = alloc(BHollowsLeaves), roots = alloc(BHollowsRoots), glow = alloc(BHollowsRootsGlow);
		var placed = [];
		for( i in 0...Math.ceil(size * size / 1500) ) {
			var ntry = 100;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				if( !hoFree(x, y) ) continue;
				var h = height(x, y);
				var zc = -1, z = h - 1;
				while( z > 2 && isSolidAt(x, y, z) ) z--;
				if( !hoCave(x, y, z) ) continue;
				zc = z;
				var thick = h - 1 - zc;
				if( thick < 5 || thick > 30 ) continue;
				var gap = 0;
				while( gap < 30 && get(x, y, zc - gap) == EMPTY ) gap++;
				if( gap < 6 ) continue;
				var far = true;
				for( p in placed ) {
					var dx = realDist(p.x - x), dy = realDist(p.y - y);
					if( dx * dx + dy * dy < 144 ) far = false;
				}
				if( !far ) continue;
				placed.push({ x : x, y : y });
				// tronco : du noeud sous le plafond jusqu'a la surface, a travers l'eau, et 2 au-dessus
				var top = h <= waterLevel ? waterLevel + 1 : h;
				for( zz in zc...top + 2 ) set(x, y, zz, trunk);
				var tt = top + 1;
				var sides = [[1, 0], [-1, 0], [0, 1], [0, -1]];
				for( s in 0...2 ) {
					var d = sides[rnd.random(4)];
					if( get(x + d[0], y + d[1], tt) == EMPTY ) set(x + d[0], y + d[1], tt, leaves);
				}
				for( d in sides )
					if( get(x + d[0], y + d[1], tt + 1) == EMPTY ) set(x + d[0], y + d[1], tt + 1, leaves);
				for( k in 1...(rnd.random(5) < 3 ? 4 : 3) )
					if( get(x, y, tt + k) == EMPTY ) set(x, y, tt + k, leaves);
				// racines
				var r = 2 + rnd.random(3);
				for( dy in -r...r + 1 )
					for( dx in -r...r + 1 ) {
						var d = Math.sqrt(dx * dx + dy * dy);
						if( d > r + 0.5 ) continue;
						if( rnd.rand() > 0.8 - d / (r + 1) * 0.55 ) continue;
						var rx = x + dx, ry = y + dy;
						// la case d'air juste sous le plafond de cette colonne, pres du noeud
						var zt = -1;
						for( zz in zc - 3...zc + 4 )
							if( get(rx, ry, zz) == EMPTY && isSolidAt(rx, ry, zz + 1) ) zt = zz;
						if( zt < 0 || (dx == 0 && dy == 0 && zt != zc - 1 && zt != zc) ) continue;
						if( dx == 0 && dy == 0 ) zt = zc - 1;
						var floor = 0;
						while( floor < 30 && get(rx, ry, zt - floor) == EMPTY ) floor++;
						var len = 2 + rnd.random(6);
						if( len > floor - 3 ) len = floor - 3;
						// 1 de cada 5 (1 de cada 6 antes: un 20 % mas)
						var lit = rnd.random(5) == 0;
						for( k in 0...len )
							if( get(rx, ry, zt - k) == EMPTY ) set(rx, ry, zt - k, lit && k == len - 1 ? glow : roots);
					}
				break;
			}
		}
	}

	/** campanillas palidas, en ramilletes de 2 a 5 contra el techo de una gruta, uno cada 2667 columnas (1,5 cada 4000) */
	function hoBells() {
		var bell = alloc(BHollowsBells);
		for( i in 0...Math.ceil(size * size * 1.5 / 4000) ) {
			var ntry = 100;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				if( !hoFree(x, y) ) continue;
				var h = height(x, y);
				if( h < 10 ) continue;
				var z = 3 + rnd.random(h - 9);
				if( !hoCave(x, y, z) ) continue;
				while( hoCave(x, y, z + 1) ) z++;
				if( !isSolidAt(x, y, z + 1) ) continue;
				var n = 2 + rnd.random(4);
				for( k in 0...20 ) {
					if( n == 0 ) break;
					var bx = x + rnd.random(5) - 2, by = y + rnd.random(5) - 2;
					for( zz in z - 2...z + 3 )
						if( hoCave(bx, by, zz) && isSolidAt(bx, by, zz + 1) ) {
							set(bx, by, zz, bell);
							n--;
							break;
						}
				}
				break;
			}
		}
	}

	/**
	 * Estalactitas de citronox (12 cargas amarillas), sueltas contra el techo de roca de una gruta con 3 de aire debajo como poco,
	 * una cada 1000 columnas buscadas (16, 66 y 147 en un planeta pequeno, normal y grande)
	 */
	function hoCitronox() {
		var ceil = alloc(BYellowCeil), roc = alloc(BHollowsRoc);
		for( i in 0...Math.ceil(size * size / 1000) ) {
			var ntry = 100;
			while( ntry-- > 0 ) {
				var x = rnd.random(size), y = rnd.random(size);
				if( !hoFree(x, y) ) continue;
				var h = height(x, y);
				if( h < 10 ) continue;
				var z = 3 + rnd.random(h - 9);
				if( !hoCave(x, y, z) ) continue;
				while( hoCave(x, y, z + 1) ) z++;
				var up = get(x, y, z + 1);
				if( (up != ROCK && up != roc) || !hoCave(x, y, z - 1) || !hoCave(x, y, z - 2) || !hoCave(x, y, z - 3) ) continue;
				set(x, y, z, ceil);
				break;
			}
		}
	}

	/**
	 * Champiteintes marron, en matas como las naranjas de los Sables arides (addMarsDetails): en una elipse de 4 x 4 x 5, una
	 * celda libre sobre suelo de cada tres lleva una, marron 6 veces de cada 10 y muerta si no. Una mata cada 5958 columnas
	 * buscadas (3, 11 y 25 en un planeta pequeno, normal y grande), en el suelo de una gruta: el suelo de las grutas es llano y
	 * cada mata da casi el triple que en el desierto, asi que salen tantas como las naranjas de un planeta normal (unas 85)
	 */
	function hoStains() {
		var stain = alloc(BStainBrown), empty = alloc(BStainEmpty);
		var n = Math.round(11 * size * size / (256 * 256)), tries = n * 50;
		while( n > 0 && tries-- > 0 ) {
			var x = rnd.random(size), y = rnd.random(size);
			if( !hoFree(x, y) ) continue;
			var h = height(x, y);
			if( h < 10 ) continue;
			var z = 3 + rnd.random(h - 9);
			if( !hoCave(x, y, z) ) continue;
			while( hoCave(x, y, z - 1) ) z--;
			if( !isSolidAt(x, y, z - 1) ) continue;
			elipse(4, 4, 5, function(dx, dy, dz) {
				var px = x + dx, py = y + dy, pz = z + dz;
				if( rnd.random(100) < 30 && hoFree(px, py) && hoCave(px, py, pz) && isSolidAt(px, py, pz - 1) )
					set(px, py, pz, rnd.random(100) < 60 ? stain : empty);
			});
			n--;
		}
	}

	/**
	 * Concreciones: estalactitas en un 6 % de las celdas pegadas al techo de roca con 3 de aire debajo, estalagmitas en un 4 %
	 * del suelo; una u otra variante al azar; nunca contra un pilar, un tronco o una raiz
	 */
	function hoConcretions() {
		var tite = [alloc(BHollowsStalactite), alloc(BHollowsStalactite2)], mite = [alloc(BHollowsStalagmite), alloc(BHollowsStalagmite2)];
		var roc = alloc(BHollowsRoc), dirt = alloc(BHollowsDirt);
		var avoid = [for( k in [BHollowsPillar, BHollowsPillarGlow, BHollowsTrunk, BHollowsRoots, BHollowsRootsGlow] ) alloc(k)];
		inline function natural( b : Int ) return b == ROCK || b == roc || b == dirt;
		inline function near( x : Int, y : Int, z : Int ) {
			var bad = false;
			for( d in [[1, 0], [-1, 0], [0, 1], [0, -1]] )
				if( avoid.indexOf(get(x + d[0], y + d[1], z)) >= 0 ) bad = true;
			return bad;
		}
		for( y in 0...size )
			for( x in 0...size ) {
				if( !hoFree(x, y) ) continue;
				var h = height(x, y);
				for( z in 3...h - 2 ) {
					if( get(x, y, z) != EMPTY ) continue;
					var up = get(x, y, z + 1), down = get(x, y, z - 1);
					if( natural(up) && get(x, y, z - 1) == EMPTY && get(x, y, z - 2) == EMPTY && get(x, y, z - 3) == EMPTY ) {
						if( rnd.random(100) < 6 && !near(x, y, z) ) set(x, y, z, tite[rnd.random(2)]);
					} else if( natural(down) && get(x, y, z + 1) == EMPTY ) {
						if( rnd.random(100) < 4 && !near(x, y, z) ) set(x, y, z, mite[rnd.random(2)]);
					}
				}
			}
	}

	/** helechos cenicientos sobre la tierra del suelo de las grutas (un 15 %) */
	function hoFerns() {
		var fern = alloc(BHollowsFern), dirt = alloc(BHollowsDirt);
		for( y in 0...size )
			for( x in 0...size ) {
				if( !hoFree(x, y) ) continue;
				var h = height(x, y);
				for( z in 3...h - 2 )
					if( get(x, y, z) == EMPTY && get(x, y, z - 1) == dirt && rnd.random(100) < 15 ) set(x, y, z, fern);
			}
	}

	// ---------------------------------------------------------------- la Fournaise (BIEmber), anadido del port

	/** los conos del planeta: centro, radio de la base, cumbre (el borde del crater), radio y fondo del crater, tunel */
	var emConeList : Array<{ x : Int, y : Int, r : Float, top : Int, cr : Float, floor : Int, tunnel : Bool, ang : Float, k : Int, ph : Float }>;
	/** cono de cada columna (indice + 1; 0 = ninguno) */
	var emConeOf : haxe.io.Bytes;
	/** columnas de las anomalias de la superficie (stageDecor): el decor no se pone en ellas */
	var emBlocked : haxe.io.Bytes;

	/**
	 * Alturas por cuantiles del ruido, como Gray Haven: el 25 % mas bajo bajo el mar hirviente (hasta 16 de fondo), una orilla
	 * baja y llanos de ceniza ondulados de 34 a 50
	 */
	function emHeights() {
		var n = size * size;
		var v = ghSorted([for( p in 0...n ) realHeight(p)]);
		inline function q( f : Float ) return v[Std.int(f * (n - 1))];
		var lo = v[0] - 0.001, hi = v[n - 1] + 0.001;
		var levels = [
			{ v : lo, h : -16 }, { v : q(0.10), h : -7 }, { v : q(0.25), h : 0 }, { v : q(0.28), h : 2 }, { v : q(0.60), h : 6 },
			{ v : q(0.92), h : 14 }, { v : hi, h : 18 },
		];
		for( i in 1...levels.length )
			if( levels[i].v <= levels[i - 1].v ) levels[i].v = levels[i - 1].v + 1e-6;
		fillHeight(levels);
	}

	/**
	 * Los conos volcanicos (relieve del planeta, no la anomalia del volcan): 1, 3 o 6 segun el tamano, centrados en tierra y
	 * separados, base de 25 a 45 de radio (de 22 a 30 en uno pequeno; los anchos, mas altos), cumbre de 80 a 105 con un borde algo
	 * irregular y un reborde llano de 2 bloques alrededor del crater (sin el, la cresta era una fila de almenas), crater de 5 a 10
	 * de radio y de 6 a 12 de hondo. Solo sube las alturas: los bloques van en emConeRock, despues de fillSoil
	 */
	function emCones() {
		emConeList = [];
		emConeOf = haxe.io.Bytes.alloc(size * size);
		var want = size <= 128 ? 1 : (size <= 256 ? 3 : 6);
		var small = size <= 128;
		var tries = 600;
		while( emConeList.length < want && tries-- > 0 ) {
			var x = rnd.random(size), y = rnd.random(size);
			if( height(x, y) <= waterLevel + 2 ) continue;
			var r = small ? 22 + rnd.random(9) : 25 + rnd.random(21);
			var ok = true;
			for( c in emConeList ) {
				var dx = realDist(c.x - x), dy = realDist(c.y - y);
				if( Math.sqrt(dx * dx + dy * dy) < (c.r + r) * 0.9 ) ok = false;
			}
			if( !ok ) continue;
			var cr = 5 + rnd.random(6);
			var top = 80 + Std.int((r - 22) * 0.6) + rnd.random(8);
			if( top > 105 ) top = 105;
			emConeList.push({ x : x, y : y, r : r * 1., top : top, cr : cr * 1., floor : top - 6 - rnd.random(7), tunnel : rnd.random(2) == 0,
				ang : rnd.rand() * Math.PI * 2, k : 7 + rnd.random(5), ph : rnd.rand() * Math.PI * 2 });
		}
		initPerlin(3);
		for( i in 0...emConeList.length ) {
			var c = emConeList[i];
			var ir = Math.ceil(c.r * 1.15);
			var base = waterLevel + 3;
			for( dy in -ir...ir + 1 )
				for( dx in -ir...ir + 1 ) {
					var x = real(c.x + dx), y = real(c.y + dy);
					var d = Math.sqrt(dx * dx + dy * dy);
					// borde irregular: el radio cambia un 12 % con el ruido
					var R = c.r * (1 + 0.12 * perlin2D(x, y));
					if( d >= R ) continue;
					var h : Float;
					if( d <= c.cr ) {
						var t = d / c.cr;
						h = c.floor + (c.top - c.floor) * t * t;
					} else if( d <= c.cr + 2 )
						h = c.top;
					else {
						var t = 1 - (d - c.cr - 2) / (R - c.cr - 2);
						h = base + (c.top - base) * Math.pow(t, 1.2);
					}
					var p = x + y * size;
					if( d > c.cr && h <= hval(p) ) continue;
					setHeight(x, y, Std.int(h));
					emConeOf.set(p, i + 1);
				}
		}
	}

	/**
	 * El suelo despues de fillSoil: de 3 a 5 de Terre cendree sobre el Tuf en la tierra, Tuf en el fondo del mar, Pierre ponce en
	 * la orilla (tierra baja junto al agua), campos de escorias por manchas en los llanos y algo de sal: costras en la orilla y
	 * manchas en el fondo, pocas
	 */
	function emGround() {
		var pumice = alloc(BEmberPumice), scoria = alloc(BEmberScoria), salt = alloc(BEmberSalt);
		initPerlin(2.5);
		var field = [for( p in 0...size * size ) perlin2D(p % size, Std.int(p / size))];
		initPerlin(6);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				if( emConeOf.get(p) != 0 ) continue;
				var h = hval(p);
				var a = (p << HBITS) + h - 1;
				if( h <= waterLevel ) {
					// fondo del mar: Tuf, alguna mancha de sal
					for( i in 0...4 )
						if( h - 1 - i > 0 && fget(a - i) == SOIL ) fset(a - i, ROCK);
					if( rnd.random(400) == 0 ) setBlockRec(x, y, h - 1, ROCK, salt, 2 + rnd.random(5));
					continue;
				}
				var depth = 3 + rnd.random(3);
				for( i in 0...8 ) {
					var c = fget(a - i);
					if( c != ROCK && c != SOIL ) continue;
					fset(a - i, i < depth ? SOIL : ROCK);
				}
				// orilla: tierra baja a 2 columnas del agua
				var shore = false;
				if( h <= waterLevel + 3 )
					for( d in [[2, 0], [-2, 0], [0, 2], [0, -2], [1, 1], [-1, -1], [1, -1], [-1, 1]] )
						if( height(x + d[0], y + d[1]) <= waterLevel ) shore = true;
				if( shore ) {
					fset(a, pumice);
					if( rnd.random(2) == 0 ) fset(a - 1, pumice);
					if( rnd.random(60) == 0 ) setBlockRec(x, y, h - 1, pumice, salt, 3 + rnd.random(6));
					continue;
				}
				// campos de escorias: manchas grandes (un 15 % de los llanos), el borde deshilachado
				var f = field[p] + 0.15 * perlin2D(x, y);
				if( f > 0.42 || (f > 0.36 && rnd.random(3) == 0) ) {
					fset(a, scoria);
					if( f > 0.5 && rnd.random(2) == 0 ) fset(a - 1, scoria);
				}
			}
	}

	/**
	 * Los bloques de los conos: Tuf al aire (sin ceniza, salvo al pie), rayas de Scories que bajan por los flancos, vetas de
	 * Obsidienne junto al borde, el fondo del crater de Croute de magma con Fumerolles y Soufre alrededor, y un cono de cada dos
	 * atravesado por un tunel vacio (paredes de Tuf con alguna mancha de Obsidienne y de Croute de magma, sin lava) del crater al
	 * flanco
	 */
	function emConeRock() {
		var scoria = alloc(BEmberScoria), obsidian = alloc(BEmberObsidian), magma = alloc(BEmberMagma);
		var fumarole = alloc(BEmberFumarole), sulfur = alloc(BEmberSulfur);
		for( i in 0...emConeList.length ) {
			var c = emConeList[i];
			var ir = Math.ceil(c.r * 1.15);
			for( dy in -ir...ir + 1 )
				for( dx in -ir...ir + 1 ) {
					var x = real(c.x + dx), y = real(c.y + dy), p = x + y * size;
					if( emConeOf.get(p) != i + 1 ) continue;
					var h = hval(p);
					var a = (p << HBITS) + h - 1;
					var d = Math.sqrt(dx * dx + dy * dy);
					if( h <= waterLevel ) continue;
					// al pie (el ultimo 15 %) se queda la ceniza
					if( d > c.cr && d > c.r * 0.85 ) continue;
					for( k in 0...6 )
						if( fget(a - k) == SOIL ) fset(a - k, ROCK);
					if( d <= c.cr * 0.75 ) {
						// fondo del crater
						fset(a, magma);
						continue;
					}
					var ang = Math.atan2(dy, dx);
					if( d > c.cr && Math.sin(ang * c.k + c.ph + d * 0.12) > 0.8 ) {
						fset(a, scoria);
						if( rnd.random(2) == 0 ) fset(a - 1, scoria);
					}
				}
			// vetas de obsidiana: arcos junto al borde, por fuera y en el borde mismo
			for( v in 0...6 + rnd.random(5) ) {
				var a0 = rnd.rand() * Math.PI * 2, len = 6 + rnd.random(10), rr = c.cr + rnd.rand() * 4;
				var da = (rnd.random(2) * 2 - 1) / rr;
				for( s in 0...len ) {
					var ang = a0 + s * da;
					var x = real(c.x + Math.round(Math.cos(ang) * rr)), y = real(c.y + Math.round(Math.sin(ang) * rr));
					var h = hval(x + y * size);
					if( emConeOf.get(x + y * size) != i + 1 || h <= waterLevel ) continue;
					var base = ((x + y * size) << HBITS) + h - 1;
					fset(base, obsidian);
					if( rnd.random(3) == 0 ) fset(base - 1, obsidian);
					rr += (rnd.rand() - 0.5) * 0.6;
				}
			}
			// fumarolas al pie de la pared del crater, con costras de azufre alrededor
			for( f in 0...2 + rnd.random(3) ) {
				var ang = rnd.rand() * Math.PI * 2, rr = c.cr * (0.75 + rnd.rand() * 0.2);
				var x = real(c.x + Math.round(Math.cos(ang) * rr)), y = real(c.y + Math.round(Math.sin(ang) * rr));
				var h = hval(x + y * size);
				if( emConeOf.get(x + y * size) != i + 1 ) continue;
				set(x, y, h - 1, fumarole);
				for( s in 0...3 + rnd.random(4) ) {
					var sx = x + rnd.random(5) - 2, sy = y + rnd.random(5) - 2;
					var sh = height(sx, sy);
					var b = get(sx, sy, sh - 1);
					if( b == ROCK || b == magma || b == scoria ) set(sx, sy, sh - 1, sulfur);
				}
			}
			if( c.tunnel ) emTunnel(c, obsidian, magma);
		}
	}

	/**
	 * El tunel de un cono: del fondo del crater, bajando, hasta salir por el flanco; 3 a 5 de ancho, vacio. Las paredes son las del
	 * cono (Tuf), con una mancha pequena de Obsidienne cada ~8 bloques de largo y algo de Croute de magma que alumbra
	 */
	function emTunnel( c : { x : Int, y : Int, r : Float, top : Int, cr : Float, floor : Int, tunnel : Bool, ang : Float, k : Int, ph : Float }, obsidian : Int, magma : Int ) {
		var w = 1.5 + rnd.rand();
		var cosA = Math.cos(c.ang), sinA = Math.sin(c.ang);
		// la salida: donde el flanco baja a unos 20 por encima del pie
		var d1 = c.cr + 2.;
		while( d1 < c.r * 0.9 && height(c.x + Math.round(cosA * d1), c.y + Math.round(sinA * d1)) > waterLevel + 22 ) d1 += 1;
		var x1 = c.x + cosA * d1, y1 = c.y + sinA * d1;
		var z1 = height(Math.round(x1), Math.round(y1)) + 1.;
		var x0 = c.x + cosA * c.cr * 0.3, y0 = c.y + sinA * c.cr * 0.3, z0 = c.floor + 1.;
		var len = Math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0) + (z1 - z0) * (z1 - z0));
		var steps = Std.int(len * 2) + 1;
		var iw = Math.ceil(w);
		for( s in 0...steps + 1 ) {
			var t = s / steps;
			var ix = Math.round(x0 + (x1 - x0) * t), iy = Math.round(y0 + (y1 - y0) * t), iz = Math.round(z0 + (z1 - z0) * t);
			elipse(iw, iw, iw, function(dx, dy, dz) {
				if( iz + dz <= 1 || Math.sqrt(dx * dx + dy * dy + dz * dz) > w ) return;
				var b = get(ix + dx, iy + dy, iz + dz);
				if( b != EMPTY && b != WATER ) set(ix + dx, iy + dy, iz + dz, EMPTY);
			});
		}
		// una mancha en la pared: desde el eje, en una direccion al azar, hasta dar con ella; la costra de magma nunca en el suelo
		// del tunel (quemaria al andar)
		function spot( b : Int, r : Float, up : Bool ) {
			var t = 0.08 + rnd.rand() * 0.84;
			var a = rnd.rand() * Math.PI * 2, dz = up ? rnd.rand() * 0.9 : rnd.rand() * 1.6 - 0.8;
			var x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, z = z0 + (z1 - z0) * t;
			for( k in 0...8 ) {
				var cx = Math.round(x), cy = Math.round(y), cz = Math.round(z);
				var c = get(cx, cy, cz);
				if( c != EMPTY ) {
					elipse(r, r, r, function(ex, ey, ez) {
						var o = get(cx + ex, cy + ey, cz + ez);
						if( o == ROCK || o == SOIL ) {
							if( up && get(cx + ex, cy + ey, cz + ez + 1) == EMPTY ) return;
							set(cx + ex, cy + ey, cz + ez, b);
						}
					});
					return;
				}
				x += Math.cos(a);
				y += Math.sin(a);
				z += dz;
			}
		}
		for( i in 0...Math.round(len / 8) ) spot(obsidian, 1 + rnd.rand() * 0.6, false);
		for( i in 0...Math.round(len / 6) ) spot(magma, 1, true);
	}

	/** columna de suelo libre en la superficie: Terre cendree arriba, aire encima, fuera de las anomalias */
	inline function emGround2( p : Int, h : Int ) {
		return h > waterLevel && fget((p << HBITS) + h - 1) == SOIL && fget((p << HBITS) + h) == EMPTY && (emBlocked == null || emBlocked.get(p) == 0);
	}

	/**
	 * Lo de la Fournaise que va despues de las anomalias (DetailsGenerator.stageDecor) y fuera de sus cajas, cada cosa con su
	 * azar: campos de fumaderos, balsas de piedra pomez en el mar, escorias sueltas, arboles calcinados y plantas
	 */
	function emDecor( blocked : haxe.io.Bytes ) {
		emBlocked = blocked;
		rnd = stream(biomeName + "/decor/smokers");
		emSmokerFields();
		rnd = stream(biomeName + "/decor/rafts");
		emRafts();
		rnd = stream(biomeName + "/decor/debris");
		emDebris();
		rnd = stream(biomeName + "/decor/trees");
		emTrees();
		rnd = stream(biomeName + "/decor/plants");
		emPlants();
		emBlocked = null;
	}

	/**
	 * Campos de fumaderos junto a la costa: 1, 3 o 6 segun el tamano (por superficie), en tierra llana a menos de 8 del mar; una
	 * costra de sal en un disco de radio 4 a 6 y de 5 a 10 fumaderos en ella
	 */
	function emSmokerFields() {
		var smoker = alloc(BEmberSmoker), salt = alloc(BEmberSalt);
		var n = Math.round(3 * size * size / (256 * 256)), tries = 3000;
		if( n < 1 ) n = 1;
		while( n > 0 && tries-- > 0 ) {
			var x = rnd.random(size), y = rnd.random(size);
			var p = x + y * size, h = hval(p);
			if( !emGround2(p, h) || h > waterLevel + 4 ) continue;
			var coast = false;
			for( d in [[8, 0], [-8, 0], [0, 8], [0, -8], [5, 5], [-5, -5], [5, -5], [-5, 5]] )
				if( height(x + d[0], y + d[1]) <= waterLevel ) coast = true;
			if( !coast ) continue;
			var r = 4 + rnd.random(3);
			var cells = [];
			circle(r, r, function(dx, dy) {
				var px = real(x + dx), py = real(y + dy), pp = px + py * size, ph = hval(pp);
				if( ph - h > 1 || h - ph > 1 || ph <= waterLevel ) return;
				var b = fget((pp << HBITS) + ph - 1);
				if( (b == SOIL || b == ROCK) && fget((pp << HBITS) + ph) == EMPTY && (emBlocked == null || emBlocked.get(pp) == 0) ) {
					if( rnd.random(100) < 80 ) fset((pp << HBITS) + ph - 1, salt);
					cells.push(pp);
				}
			});
			if( cells.length < 12 ) continue;
			for( k in 0...5 + rnd.random(6) ) {
				var pp = cells[rnd.random(cells.length)];
				fset((pp << HBITS) + hval(pp) - 1, smoker);
			}
			n--;
		}
	}

	/** balsas de piedra pomez que flotan en el mar hirviente: grupos de 2 a 7 bloques en la capa de arriba del agua */
	function emRafts() {
		var pumice = alloc(BEmberPumice);
		for( i in 0...Math.round(size * size / 1800) ) {
			var x = rnd.random(size), y = rnd.random(size);
			if( get(x, y, waterLevel) != WATER || get(x, y, waterLevel + 1) != EMPTY ) continue;
			for( k in 0...2 + rnd.random(6) ) {
				if( get(x, y, waterLevel) == WATER && get(x, y, waterLevel + 1) == EMPTY ) set(x, y, waterLevel, pumice);
				if( rnd.random(2) == 0 ) x += rnd.random(2) * 2 - 1 else y += rnd.random(2) * 2 - 1;
			}
		}
	}

	/** escorias sueltas en los llanos de ceniza: de vez en cuando un bloque solo, nunca dos juntos ni pegado a un campo de escorias */
	function emDebris() {
		var scoria = alloc(BEmberScoria);
		for( i in 0...Math.round(size * size / 400) ) {
			var x = rnd.random(size), y = rnd.random(size);
			var p = x + y * size, h = hval(p);
			if( !emGround2(p, h) ) continue;
			var alone = true;
			for( dy in -2...3 )
				for( dx in -2...3 ) {
					var nh = height(x + dx, y + dy);
					if( get(x + dx, y + dy, nh - 1) == scoria || get(x + dx, y + dy, nh) == scoria ) alone = false;
				}
			if( alone ) oset(x, y, h, scoria);
		}
	}

	/**
	 * Arboles, menos que en los otros planetas: troncos de Bois calcine muertos (una sola columna de 3 a 6, sin ramas), uno cada
	 * ~600 columnas y lejos de los otros, y de vez en cuando uno vivo con una copa redonda de Feuilles de braise
	 */
	function emTrees() {
		var wood = alloc(BEmberWood), leaves = alloc(BEmberLeaves);
		for( i in 0...Math.round(size * size / 600) ) {
			var x = rnd.random(size), y = rnd.random(size);
			var p = x + y * size, h = hval(p);
			if( !emGround2(p, h) || !ghFlat(x, y, h) ) continue;
			var alive = rnd.random(5) == 0;
			var n = alive ? 5 + rnd.random(3) : 3 + rnd.random(4);
			var ok = true;
			for( z in h...h + n + 3 ) if( get(x, y, z) != EMPTY ) ok = false;
			// aislado: ningun otro tronco a menos de 4
			for( dy in -3...4 )
				for( dx in -3...4 )
					if( get(x + dx, y + dy, height(x + dx, y + dy)) == wood ) ok = false;
			if( !ok ) continue;
			for( z in h...h + n ) set(x, y, z, wood);
			if( alive ) {
				var r = 2.0 + rnd.rand() * 0.8, cz = h + n - 1;
				elipse(r, r, 1.8, function(dx, dy, dz) {
					if( dx == 0 && dy == 0 && dz < 1 ) return;
					oset(x + dx, y + dy, cz + dz, leaves);
				});
			}
		}
	}

	/** Herbe de cendre en touffes clairsemees (un ruido), Fleurs de braise rares */
	function emPlants() {
		var grass = alloc(BEmberGrass), flower = alloc(BEmberFlower);
		initPerlin(5);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size, h = hval(p);
				if( !emGround2(p, h) ) continue;
				var r = rnd.rand();
				var pg = 0.03 + 0.04 * perlin2D(x, y);
				if( r < 0.003 ) set(x, y, h, flower);
				else if( r < 0.003 + pg ) set(x, y, h, grass);
			}
	}

	// ---------------------------------------------------------------- los Montes Azules (anadido del port)

	/** altura del pie de los macizos (lo alto de las colinas, mas o menos) */
	static inline var AZ_FOOT = 40;
	/** desde esta altura (con +-3 de ruido) la roca azur se queda al aire: ni tierra ni arboles */
	static inline var AZ_BARE = 80;
	/** columnas por banco de nubes (un planeta normal: 52 bancos) */
	static inline var AZ_CLOUD = 1250;
	/** matas de champiteintes azules en un planeta normal (como las rosas de Gray Haven: unas 25 azules) */
	static inline var AZ_STAINS = 4;

	/** los picos de los macizos: centro, radio de la base, altura de la cima y numero de su macizo */
	var azPeaks : Array<{ x : Int, y : Int, r : Float, h : Int, m : Int }>;
	/** los lagos de las cimas: centro y radio (azLakes) */
	var azLakeList : Array<{ x : Int, y : Int, r : Int }>;
	/** bosque de cada columna: 0 = prado, 1..255 = cada vez mas espeso */
	var azForest : haxe.io.Bytes;
	/** columnas de las anomalias (stageDecor): ni plantas ni arboles */
	var azBlocked : haxe.io.Bytes;
	/** la tierra azul cubierta (BAzureSoilCover) en stageDecor, que va despues de coverAll; -1 antes */
	var azCovered = -1;

	/**
	 * Las colinas por cuantiles del ruido, como Gray Haven: el 12 % mas bajo bajo el agua (hasta 12 de hondo), luego de 33 a 55
	 * con la mayor parte entre 35 y 47
	 */
	function azHeights() {
		var n = size * size;
		var v = ghSorted([for( p in 0...n ) realHeight(p)]);
		inline function q( f : Float ) return v[Std.int(f * (n - 1))];
		var lo = v[0] - 0.001, hi = v[n - 1] + 0.001;
		var levels = [
			{ v : lo, h : -12 }, { v : q(0.05), h : -4 }, { v : q(0.12), h : 1 }, { v : q(0.2), h : 3 }, { v : q(0.55), h : 8 },
			{ v : q(0.85), h : 15 }, { v : q(0.97), h : 21 }, { v : hi, h : 23 },
		];
		for( i in 1...levels.length )
			if( levels[i].v <= levels[i - 1].v ) levels[i].v = levels[i - 1].v + 1e-6;
		fillHeight(levels);
	}

	/**
	 * Los macizos: 1 en un planeta pequeno, 2 en uno normal, 3 o 4 en uno grande, lejos unos de otros. Cada uno es una cresta de 2
	 * a 4 picos que se solapan (base de 36 a 64 de radio, 46 como mucho en uno pequeno; cima de 95 a 110): cada pico sube del pie
	 * en (1 - t)^1,4 * (1 + 0,7 t) (la cima algo redondeada), con el borde de la base movido por un ruido y algo de rugosidad a media ladera. Se queda lo mas alto de los
	 * picos y de las colinas
	 */
	function azMassifs() {
		var n = size * size;
		var count = size <= 128 ? 1 : (size <= 256 ? 2 : 3 + rnd.random(2));
		var rmin = 36., rmax = size <= 128 ? 46. : 64.;
		var sep = size / Math.sqrt(count) * 0.7;
		azPeaks = [];
		var centers = [];
		var tries = 0;
		while( centers.length < count && tries < 2000 ) {
			tries++;
			var x = rnd.random(size), y = rnd.random(size);
			var d = sep * (1 - tries / 2000);
			var ok = true;
			for( c in centers ) {
				var dx = realDist(x - c[0]), dy = realDist(y - c[1]);
				if( dx * dx + dy * dy < d * d ) ok = false;
			}
			if( ok ) centers.push([x, y]);
		}
		for( m in 0...centers.length ) {
			var c = centers[m];
			var np = 2 + rnd.random(3);
			var a = rnd.rand() * Math.PI;
			var radii = [for( i in 0...np ) rmin + rnd.rand() * (rmax - rmin)];
			var mean = 0.;
			for( r in radii ) mean += r / np;
			var step = (0.45 + 0.2 * rnd.rand()) * mean;
			for( i in 0...np ) {
				var along = (i - (np - 1) / 2) * step, side = (rnd.rand() - 0.5) * 0.3 * step;
				var x = real(c[0] + Math.round(Math.cos(a) * along - Math.sin(a) * side));
				var y = real(c[1] + Math.round(Math.sin(a) * along + Math.cos(a) * side));
				azPeaks.push({ x : x, y : y, r : radii[i], h : 95 + rnd.random(16), m : m });
			}
		}
		initPerlin(3);
		var warp = [for( p in 0...n ) 1 + 0.18 * perlin2D(p % size, Std.int(p / size))];
		initPerlin(10);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var best = 0., bestT = 1.;
				for( k in azPeaks ) {
					var r = k.r * warp[p];
					var dx = realDist(x - k.x), dy = realDist(y - k.y);
					if( dx > r || dx < -r || dy > r || dy < -r ) continue;
					var t = Math.sqrt(dx * dx + dy * dy) / r;
					if( t >= 1 ) continue;
					var z = AZ_FOOT + (k.h - AZ_FOOT) * Math.pow(1 - t, 1.4) * (1 + 0.7 * t);
					if( z > best ) {
						best = z;
						bestT = t;
					}
				}
				if( best <= 0 ) continue;
				best += 3 * perlin2D(x, y) * (1 - Math.abs(2 * bestT - 1));
				var h = Math.round(best);
				if( h > HEIGHT - 12 ) h = HEIGHT - 12;
				if( h > hval(p) ) setHeight(x, y, h);
			}
	}

	/**
	 * Por encima de AZ_BARE (con +-3 de ruido) y en las paredes (4 de desnivel o mas con una vecina), la roca azur al aire: sin la
	 * tierra que fillSoil pone arriba. Mas abajo, la roca que se quedaba arriba se tapa con 1 a 3 de tierra
	 */
	function azRockCap() {
		initPerlin(4);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( h <= waterLevel ) continue;
				var a = (p << HBITS) + h - 1;
				var low = height(x - 1, y);
				for( d in [height(x + 1, y), height(x, y - 1), height(x, y + 1)] ) if( d < low ) low = d;
				if( h >= AZ_BARE + Math.round(3 * perlin2D(x, y)) || h - low >= 4 ) {
					for( i in 0...10 )
						if( fget(a - i) == SOIL ) fset(a - i, ROCK);
					continue;
				}
				if( fget(a) != ROCK ) continue;
				for( i in 0...1 + rnd.random(3) )
					if( fget(a - i) == ROCK ) fset(a - i, SOIL);
			}
	}

	/** el fondo del mar: 2 bloques de arena palida y 3 de tierra azul sobre la roca */
	function azSeaBed() {
		var sand = alloc(BAzureSand);
		for( p in 0...size * size ) {
			var h = hval(p);
			if( h > waterLevel ) continue;
			var a = (p << HBITS) + h - 1;
			for( i in 0...5 )
				if( h - 1 - i > 0 && fget(a - i) != EMPTY && fget(a - i) != WATER ) fset(a - i, i < 2 ? sand : SOIL);
		}
	}

	/**
	 * Los lagos de las cimas, como los picos coronados de agua de la Montana Azul de Kube: un macizo de cada dos (uno si o uno no,
	 * empezando al azar). En la cima de su pico mas alto, un disco de 4 a 6 de radio se vacia hasta el borde mas bajo de alrededor
	 * y se llena de agua (de 1 a 3 de hondo, sobre arena palida); lo que no es roca alrededor del agua (una gruta) se tapa con roca
	 */
	function azLakes() {
		var sand = alloc(BAzureSand);
		var massifs = 0;
		azLakeList = [];
		for( k in azPeaks ) if( k.m + 1 > massifs ) massifs = k.m + 1;
		var first = rnd.random(2);
		for( m in 0...massifs ) {
			if( (m + first) & 1 != 0 ) continue;
			var best = null;
			for( k in azPeaks ) if( k.m == m && (best == null || k.h > best.h) ) best = k;
			var cx = best.x, cy = best.y, top = height(cx, cy);
			for( dy in -4...5 )
				for( dx in -4...5 ) {
					var h = height(best.x + dx, best.y + dy);
					if( h > top ) {
						top = h;
						cx = real(best.x + dx);
						cy = real(best.y + dy);
					}
				}
			var r = 4 + rnd.random(3), depth = 1 + rnd.random(3);
			var rim = HEIGHT;
			for( dy in -r - 2...r + 3 )
				for( dx in -r - 2...r + 3 ) {
					var d = Math.sqrt(dx * dx + dy * dy);
					if( d < r || d > r + 1.5 ) continue;
					var h = height(cx + dx, cy + dy);
					if( h < rim ) rim = h;
				}
			if( rim <= waterLevel + 2 ) continue;
			azLakeList.push({ x : cx, y : cy, r : r });
			var cells = [];
			for( dy in -r...r + 1 )
				for( dx in -r...r + 1 ) {
					var d = Math.sqrt(dx * dx + dy * dy);
					if( d >= r ) continue;
					var x = real(cx + dx), y = real(cy + dy);
					var deep = Math.round(depth * (1 - (d / r) * (d / r)));
					var bottom = rim - 1 - (deep < 1 ? 1 : deep);
					for( z in bottom...height(x, y) ) set(x, y, z, EMPTY);
					for( z in bottom...rim ) {
						set(x, y, z, WATER);
						cells.push([x, y, z]);
					}
					set(x, y, bottom - 1, sand);
					setHeight(x, y, bottom);
				}
			for( c in cells )
				for( d in [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, -1]] ) {
					var x = c[0] + d[0], y = c[1] + d[1], z = c[2] + d[2];
					if( get(x, y, z) & 127 == EMPTY ) set(x, y, z, ROCK);
				}
		}
	}

	/** la rosh rota de las grutas (addCaves y addCaveCrystals la necesitan para poner el eterium) pasa a Roche azur: aqui no hay rosh */
	function azNoRosh() {
		var broken = alloc(BBrokenRock);
		for( p in 0...size * size << HBITS )
			if( fget(p) == broken ) fset(p, ROCK);
	}

	/** grupos de citronox viejos en las cimas de un planeta normal (azCitronox) */
	static inline var AZ_CITRONOX = 16;
	/** un arbol de cada AZ_TREE_CITRONOX lleva citronox colgados de su copa (azTreeCitronox) */
	static inline var AZ_TREE_CITRONOX = 30;

	/**
	 * Parte de las cargas amarillas de los Montes Azules: grupos de citronox viejos (BYellowCrystalLight, secos) en la roca al aire
	 * de las cimas (por encima de AZ_BARE). AZ_CITRONOX grupos en un planeta normal (por superficie); cada uno, de 2 a 5 sobre la
	 * roca en un disco de radio 3. Los citronox vivos cuelgan de algunos arboles (azTreeCitronox)
	 */
	function azCitronox() {
		var light = alloc(BYellowCrystalLight);
		var n = Math.round(AZ_CITRONOX * size * size / (256 * 256)), tries = n * 400;
		inline function bare( x : Int, y : Int ) {
			var h = height(x, y);
			return h >= AZ_BARE && get(x, y, h - 1) == ROCK && get(x, y, h) == EMPTY;
		}
		while( n > 0 && tries-- > 0 ) {
			var x = rnd.random(size), y = rnd.random(size);
			if( !bare(x, y) ) continue;
			var k = 2 + rnd.random(4);
			for( i in 0...40 ) {
				if( k <= 0 ) break;
				var px = real(x + rnd.random(7) - 3), py = real(y + rnd.random(7) - 3);
				if( !bare(px, py) ) continue;
				set(px, py, height(px, py), light);
				k--;
			}
			n--;
		}
	}

	/**
	 * La vegetacion y las nubes, despues de las anomalias (DetailsGenerator.stageDecor) y fuera de sus cajas, cada una con su azar:
	 * bosque, arboles, plantas, champiteintes y nubes
	 */
	function azDecor( blocked : haxe.io.Bytes, air : haxe.io.Bytes ) {
		azBlocked = blocked;
		azCovered = alloc(BAzureSoilCover);
		initStep(biomeName + "/decor/forest");
		azForestMask();
		initStep(biomeName + "/decor/trees");
		azTrees();
		initStep(biomeName + "/decor/plants");
		azPlants();
		initStep(biomeName + "/decor/stains");
		azStains();
		initStep(biomeName + "/decor/clouds");
		azClouds(air);
		initStep(biomeName + "/decor/cloudflowers");
		azCloudFlowers(air);
		azBlocked = null;
	}

	/** una columna de suelo libre: tierra azul arriba, aire encima, por debajo de la roca al aire y fuera de las anomalias */
	inline function azGround( p : Int, h : Int ) {
		var g = fget((p << HBITS) + h - 1);
		return h > waterLevel && h < AZ_BARE && (g == SOIL || g == azCovered) && fget((p << HBITS) + h) == EMPTY
			&& (azBlocked == null || azBlocked.get(p) == 0);
	}

	/** el mayor desnivel con las 4 vecinas */
	function azSlope( x : Int, y : Int, h : Int ) {
		var s = 0;
		for( d in [[1, 0], [-1, 0], [0, 1], [0, -1]] ) {
			var dh = height(x + d[0], y + d[1]) - h;
			if( dh < 0 ) dh = -dh;
			if( dh > s ) s = dh;
		}
		return s;
	}

	/** bosque y prado: un ruido grande con algo de detalle; el bosque es un 40 % de la tierra por debajo de la roca */
	function azForestMask() {
		var n = size * size;
		initPerlin(1.5);
		var f = [for( p in 0...n ) perlin2D(p % size, Std.int(p / size))];
		initPerlin(5);
		for( p in 0...n ) f[p] += 0.35 * perlin2D(p % size, Std.int(p / size));
		inline function land( h : Int ) return h > waterLevel && h < AZ_BARE;
		var low = ghSorted([for( p in 0...n ) if( land(hval(p)) ) f[p]]);
		azForest = haxe.io.Bytes.alloc(n);
		if( low.length == 0 ) return;
		var t = low[Std.int(low.length * 0.6)];
		var dense = low[Std.int((low.length - 1) * 0.97)];
		var spread = dense > t ? dense - t : 1.;
		for( p in 0...n ) {
			if( !land(hval(p)) || f[p] <= t ) continue;
			var k = 1 + Std.int((f[p] - t) / spread * 254);
			azForest.set(p, k > 255 ? 255 : k);
		}
	}

	/**
	 * Arboles cerca unos de otros en el bosque, alguno suelto en el prado: en las colinas bajas sobre todo arboles de algodon
	 * (copa redonda de hojas algodonosas), en las laderas y por encima de 52 sobre todo pinos esbeltos de agujas azules
	 */
	function azTrees() {
		var trunk = alloc(BAzureTrunk), pine = alloc(BAzureLeaves), cotton = alloc(BAzureCottonLeaves);
		var citronox = alloc(BYellowCrystalDense);
		ghTaken = haxe.io.Bytes.alloc(size * size);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( h >= AZ_BARE - 4 || !azGround(p, h) ) continue;
				var f = azForest.get(p);
				var chance = f == 0 ? 0.002 : 0.02 + 0.05 * f / 255;
				if( rnd.rand() >= chance ) continue;
				var slope = azSlope(x, y, h);
				if( slope > 2 || ghNear(x, y, f == 0 ? 6 : (f > 150 ? 3 : 4)) ) continue;
				ghTaken.set(p, 1);
				var high = h >= waterLevel + 20 || slope > 0;
				var leaves = high ? (rnd.random(5) != 0 ? pine : cotton) : (rnd.random(3) == 0 ? pine : cotton);
				if( leaves == pine )
					azPine(x, y, h, trunk, pine);
				else
					azCottonTree(x, y, h, trunk, cotton);
				if( rnd.random(AZ_TREE_CITRONOX) == 0 ) azTreeCitronox(x, y, h, leaves, citronox);
			}
	}

	/**
	 * 1 o 2 citronox (BYellowCrystalDense: cuelgan, BFAnchor(Up), y dan luz) bajo las hojas de la copa del arbol de x, y (pie en
	 * h): en las celdas vacias justo debajo de una hoja
	 */
	function azTreeCitronox( x : Int, y : Int, h : Int, leaves : Int, citronox : Int ) {
		var spots = [];
		for( dz in 1...16 )
			for( dy in -3...4 )
				for( dx in -3...4 )
					if( get(x + dx, y + dy, h + dz) == leaves && get(x + dx, y + dy, h + dz - 1) == EMPTY ) spots.push([dx, dy, dz - 1]);
		var k = 1 + rnd.random(2);
		while( k-- > 0 && spots.length > 0 ) {
			var c = spots.splice(rnd.random(spots.length), 1)[0];
			set(x + c[0], y + c[1], h + c[2], citronox);
		}
	}

	/** el pino esbelto: tronco de 9 a 12, capas de hojas de radio 2 abajo y 1 arriba, una de cada dos algo mas estrecha */
	function azPine( x : Int, y : Int, h : Int, trunk : Int, leaves : Int ) {
		var height = 9 + rnd.random(4);
		var top = h + height;
		for( z in h...top ) set(x, y, z, trunk);
		var start = h + 2 + rnd.random(2);
		for( z in start...top ) {
			var k = (top - z) / (top - start);
			var r = k > 0.55 ? 2.5 : 1.5;
			if( (top - z) & 1 == 1 ) r -= 0.6;
			circle(r, r, function(dx, dy) if( dx != 0 || dy != 0 ) oset(x + dx, y + dy, z, leaves));
		}
		for( d in [[1, 0], [-1, 0], [0, 1], [0, -1]] ) oset(x + d[0], y + d[1], top, leaves);
		oset(x, y, top, leaves);
		oset(x, y, top + 1, leaves);
	}

	/** el arbol de algodon: tronco de 5 a 7 y una copa en bola de hojas algodonosas, como una nube */
	function azCottonTree( x : Int, y : Int, h : Int, trunk : Int, leaves : Int ) {
		var height = 5 + rnd.random(3);
		var top = h + height;
		for( z in h...top ) set(x, y, z, trunk);
		var r = 2.4 + rnd.rand() * 0.8, rz = 2.0 + rnd.rand() * 0.5;
		var cz = top;
		elipse(r, r, rz, function(dx, dy, dz) {
			if( dx == 0 && dy == 0 && dz < 0 ) return;
			oset(x + dx, y + dy, cz + dz, leaves);
		});
	}

	/** herbe bleue en manchas (mas en el prado), campanulas en el prado y touffes cotonneuses sobre todo en lo alto */
	function azPlants() {
		var grass = alloc(BAzureGrass), bell = alloc(BAzureBellflower), tuft = alloc(BAzureCottonTuft);
		initPerlin(6);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				var h = hval(p);
				if( !azGround(p, h) ) continue;
				var patch = perlin2D(x, y);
				var forest = azForest.get(p) != 0;
				var pGrass = forest ? 0.05 + 0.03 * patch : 0.10 + 0.06 * patch;
				var pBell = forest ? 0.004 : 0.012 + 0.008 * patch;
				var pTuft = h >= waterLevel + 20 ? 0.03 : 0.008;
				var r = rnd.rand();
				if( r < pGrass )
					set(x, y, h, grass);
				else if( r < pGrass + pBell )
					set(x, y, h, bell);
				else if( r < pGrass + pBell + pTuft )
					set(x, y, h, tuft);
			}
	}

	/**
	 * Champiteintes azules como las rosas de Gray Haven (ghStains): el centro de una mata en suelo llano (sus 4 vecinas a la misma
	 * altura, 3 por encima del agua como poco); en un disco de radio 4, una columna de suelo libre de cada tres lleva una, azul 6
	 * veces de cada 10 y muerta si no. AZ_STAINS matas en un planeta normal (por superficie)
	 */
	function azStains() {
		var stain = alloc(BStainAzure), empty = alloc(BStainEmpty);
		var n = Math.round(AZ_STAINS * size * size / (256 * 256)), tries = n * 200;
		while( n > 0 && tries-- > 0 ) {
			var x = rnd.random(size), y = rnd.random(size);
			var p = x + y * size, h = hval(p);
			if( h < waterLevel + 3 || !azGround(p, h) ) continue;
			if( height(x + 1, y) != h || height(x - 1, y) != h || height(x, y + 1) != h || height(x, y - 1) != h ) continue;
			elipse(4, 4, 0, function(dx, dy, dz) {
				var px = real(x + dx), py = real(y + dy);
				var pp = px + py * size, ph = hval(pp);
				if( rnd.random(100) < 30 && ph - h <= 2 && h - ph <= 2 && azGround(pp, ph) )
					set(px, py, ph, rnd.random(100) < 60 ? stain : empty);
			});
			n--;
		}
	}

	/** un banco de nubes de cada AZ_STORM es de tormenta */
	static inline var AZ_STORM = 7;

	/**
	 * Las nubes solidas, por todo el planeta: un banco por cada AZ_CLOUD columnas, con el centro entre 88 y 112. Cada banco son de
	 * 3 a 8 bolas aplanadas que se solapan (radio de 4 a 10, casi siempre pequeno; 3 a 6 de grueso: azCloudBalls), puestas en el aire (no tapan
	 * nada). Todos llevan un nucleo de Corazones de nube extendido por su centro: del 13,5 al 18 % de sus celdas (azCloudBank). Los bancos que tocan las columnas de una anomalia del aire o de las ruinas de una cima (air), o cuyo centro cae
	 * en una cima o en otra nube, se tiran en otro sitio. Uno de cada AZ_STORM es de tormenta, algo mayor: Nubes de tormenta con
	 * Corazones de tormenta (los mismos que una nube blanca), puestos primero; las nubes blancas no pasan por sus columnas (debajo llueve: Storm)
	 */
	function azClouds( air : haxe.io.Bytes ) {
		azCores = [];
		var cloud = alloc(BAzureCloud), heart = alloc(BAzureCloudHeart);
		var dark = alloc(BAzureStormCloud), storm = alloc(BAzureStormHeart);
		var total = Math.round(size * size / AZ_CLOUD), storms = Math.round(total / AZ_STORM);
		var mask = haxe.io.Bytes.alloc(size * size);
		if( air != null ) mask.blit(0, air, 0, size * size);
		var n = storms, tries = n * 40;
		while( n > 0 && tries-- > 0 ) {
			var balls = azCloudBalls(rnd.random(size), rnd.random(size), 90 + rnd.random(20), 5 + rnd.random(4), 5., 6.);
			if( azCloudsTouch(balls, mask) || !azCoreFree(balls) ) continue;
			azCloudBank(balls, dark, storm);
			for( b in balls ) azCloudBall(b, function(dx, dy, dz) mask.set(real(b.x + dx) + real(b.y + dy) * size, 1));
			n--;
		}
		n = total - storms;
		tries = n * 20;
		while( n > 0 && tries-- > 0 ) {
			var balls = azCloudBalls(rnd.random(size), rnd.random(size), 88 + rnd.random(25), 3 + rnd.random(6), 4., 6.);
			if( azCloudsTouch(balls, mask) || !azCoreFree(balls) ) continue;
			var put = azCloudBank(balls, cloud, heart);
			if( azCores != null ) azCores.push(put);
			n--;
		}
	}

	/**
	 * Las flores blancas de las nubes, solo en el lomo de las nubes blancas: Perce-nuages por manchas, nunca dos juntos, y, mas sueltas, Etoiles des
	 * nuages. Ninguna en las anomalias (air)
	 */
	function azCloudFlowers( air : haxe.io.Bytes ) {
		var cloud = alloc(BAzureCloud), bell = alloc(BAzureCloudBell), star = alloc(BAzureCloudStar);
		initPerlin(8);
		for( y in 0...size )
			for( x in 0...size ) {
				var p = x + y * size;
				if( air != null && air.get(p) != 0 ) continue;
				var z = HEIGHT - 3;
				while( z > AZ_BARE && fget((p << HBITS) + z) == EMPTY )
					z--;
				if( fget((p << HBITS) + z) != cloud ) continue;
				var patch = perlin2D(x, y), r = rnd.rand();
				if( r < (patch > 0.1 ? 0.08 : 0.006) ) {
					var alone = true;
					for( dz in 0...3 )
						for( dy in -1...2 )
							for( dx in -1...2 ) if( get(x + dx, y + dy, z + dz) == bell ) alone = false;
					if( alone ) set(x, y, z + 1, bell);
				}
				else if( r > (patch < -0.15 ? 0.95 : 0.992) )
					set(x, y, z + 1, star);
			}
	}

	/**
	 * Las bolas de un banco: la primera en x, y, z, cada una de las demas pegada a una de las anteriores (casi a la misma altura);
	 * radio de rmin a rmin + span. Como un cumulo: de 3 a 6 de grueso (mas las grandes), dos tercios por encima del centro y uno
	 * por debajo, asi el banco tiene la base casi llana y el lomo abombado
	 */
	function azCloudBalls( x : Int, y : Int, z : Int, count : Int, rmin : Float, span : Float ) : Array<AzCloudBall> {
		var balls : Array<AzCloudBall> = [];
		for( i in 0...count ) {
			var r = rmin + span * rnd.rand() * rnd.rand();
			var th = 3 + Std.int((r - 4) * 0.5 + rnd.rand() * 1.5);
			if( th > 6 ) th = 6;
			var rz = th * 0.65, rd = Math.max(1.05, th * 0.35);
			var bx = x, by = y, bz = z;
			if( i > 0 ) {
				var o = balls[rnd.random(balls.length)];
				var a = rnd.rand() * Math.PI * 2, d = (o.r + r) * (0.1 + 0.2 * rnd.rand());
				bx = real(o.x + Math.round(Math.cos(a) * d));
				by = real(o.y + Math.round(Math.sin(a) * d));
				bz = o.z + (rnd.random(4) == 0 ? rnd.random(3) - 1 : 0);
			}
			var zmin = 85 + Std.int(rd), zmax = 115 - Std.int(rz);
			if( bz < zmin ) bz = zmin;
			if( bz > zmax ) bz = zmax;
			balls.push({ x : bx, y : by, z : bz, r : r, ry : r * (0.75 + 0.25 * rnd.rand()), rz : rz, rd : rd });
		}
		return balls;
	}

	/** las celdas de una bola de nube: elipsoide de radio r, ry, con rz por encima del centro y rd por debajo */
	inline function azCloudBall( b : AzCloudBall, f : Int -> Int -> Int -> Void ) {
		var ix = Math.ceil(b.r), iy = Math.ceil(b.ry), iz = Math.ceil(b.rz), id = Math.ceil(b.rd);
		for( dx in -ix...ix + 1 )
			for( dy in -iy...iy + 1 )
				for( dz in -id...iz + 1 ) {
					var h = dz > 0 ? dz / b.rz : dz / b.rd;
					if( (dx / b.r) * (dx / b.r) + (dy / b.ry) * (dy / b.ry) + h * h > 1 ) continue;
					f(dx, dy, dz);
				}
	}

	/** alguna columna de las bolas en la mascara */
	function azCloudsTouch( balls : Array<AzCloudBall>, mask : haxe.io.Bytes ) {
		for( b in balls ) {
			var hit = false;
			circle(b.r, b.ry, function(dx, dy) if( mask.get(real(b.x + dx) + real(b.y + dy) * size) != 0 ) hit = true);
			if( hit ) return true;
		}
		return false;
	}

	/** el bonus de cada Islote celeste (DetailsGenerator.azIslandBonus), para azCloudStats */
	var azIslands : Array<String> = [];
	/** el bonus de cada ruina de cima (para GenMain) */
	var azRuins : Array<String> = [];

	/** la bola mayor de un banco */
	function azBiggest( balls : Array<AzCloudBall> ) : AzCloudBall {
		var big = balls[0];
		for( b in balls ) if( b.r > big.r ) big = b;
		return big;
	}

	/** el centro del banco (3 celdas alrededor del de la bola mayor) en el aire: caben sus corazones */
	function azCoreFree( balls : Array<AzCloudBall> ) {
		var big = azBiggest(balls);
		for( dz in -2...4 )
			for( dy in -3...4 )
				for( dx in -3...4 )
					if( get(big.x + dx, big.y + dy, big.z + dz) != EMPTY ) return false;
		return true;
	}

	/** corazones de cada banco de azClouds (azCloudStats) */
	var azCores : Array<Int>;

	/**
	 * Un banco, de dentro a fuera. Primero el nucleo: del 13,5 al 18 % de sus celdas, Corazones de nube juntos en el centro de TODO el
	 * banco y con su misma forma en pequeno (se reparten por la distancia al centro medida en desviaciones tipicas del banco: alargado
	 * si el banco es alargado, llano como el). Despues la nube a su alrededor, las bolas, que solo llenan el aire. Solo hay corazones
	 * en las celdas con las 6 vecinas dentro del banco: siempre queda nube por encima, por debajo y a los lados (la bola mayor tiene al
	 * menos 4 capas, para que quepan). Donde no cabe la nube (pegado a la roca de una cima) no se pone corazon. Devuelve los puestos
	 */
	function azCloudBank( balls : Array<AzCloudBall>, cloud : Int, heart : Int ) {
		var big = azBiggest(balls), half = size >> 1;
		if( big.rz < 2.6 ) big.rz = 2.6;
		if( big.rd < 1.6 ) big.rd = 1.6;
		// las celdas del banco, en torno al centro de la bola mayor
		inline function key( dx : Int, dy : Int, z : Int ) return ((dx + 64) << 14) | ((dy + 64) << 7) | z;
		inline function delta( d : Int ) return d > half ? d - size : (d < -half ? d + size : d);
		var bank = new Map<Int, Bool>(), all = [];
		for( b in balls ) {
			var ox = delta(b.x - big.x), oy = delta(b.y - big.y);
			azCloudBall(b, function(dx, dy, dz) {
				var k = key(ox + dx, oy + dy, b.z + dz);
				if( bank.exists(k) ) return;
				bank.set(k, true);
				all.push([ox + dx, oy + dy, b.z + dz]);
			});
		}
		var around = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
		// el centro del banco y su extension en cada direccion (medias y varianzas)
		var n = all.length, mx = 0., my = 0., mz = 0.;
		for( c in all ) {
			mx += c[0];
			my += c[1];
			mz += c[2];
		}
		mx /= n;
		my /= n;
		mz /= n;
		var vxx = 0., vyy = 0., vxy = 0., vzz = 0.;
		for( c in all ) {
			var dx = c[0] - mx, dy = c[1] - my, dz = c[2] - mz;
			vxx += dx * dx;
			vyy += dy * dy;
			vxy += dx * dy;
			vzz += dz * dz;
		}
		vxx /= n;
		vyy /= n;
		vxy /= n;
		vzz /= n;
		var det = vxx * vyy - vxy * vxy;
		var cells = [];
		for( c in all ) {
			var inside = true;
			for( d in around ) if( !bank.exists(key(c[0] + d[0], c[1] + d[1], c[2] + d[2])) ) inside = false;
			if( !inside ) continue;
			var dx = c[0] - mx, dy = c[1] - my, dz = c[2] - mz;
			var far = (vyy * dx * dx - 2 * vxy * dx * dy + vxx * dy * dy) / det + dz * dz / vzz;
			// en milesimas: a la misma distancia, por capa, por y y por x, el mismo orden en todas las plataformas
			cells.push([c[0], c[1], c[2] - big.z, Math.round(far * 1000)]);
		}
		cells.sort(function(a, b) return a[3] != b[3] ? a[3] - b[3] : (a[2] != b[2] ? a[2] - b[2] : (a[1] != b[1] ? a[1] - b[1] : a[0] - b[0])));
		var hearts = Math.round(all.length * (0.15 + 0.01 * rnd.random(6))), core = [];
		for( c in cells ) {
			if( core.length >= hearts ) break;
			var x = big.x + c[0], y = big.y + c[1], z = big.z + c[2];
			var here = get(x, y, z), free = here == EMPTY || here == cloud;
			for( d in around ) {
				var b = get(x + d[0], y + d[1], z + d[2]);
				if( b != EMPTY && b != cloud && b != heart ) free = false;
			}
			if( free ) core.push(c);
		}
		// uno de cada diez menos (pedido el 29/12), sin encoger su extension: los del borde de las capas de arriba y de abajo
		inline function high( c : Array<Int> ) return Math.round(Math.abs(big.z + c[2] - mz) * 1000);
		core.sort(function(a, b) return high(a) != high(b) ? high(a) - high(b) : (a[3] != b[3] ? a[3] - b[3] : (a[2] != b[2] ? a[2] - b[2]
			: (a[1] != b[1] ? a[1] - b[1] : a[0] - b[0]))));
		var put = Math.round(core.length * 0.9);
		for( i in 0...put ) set(big.x + core[i][0], big.y + core[i][1], big.z + core[i][2], heart);
		for( c in all ) oset(big.x + c[0], big.y + c[1], c[2], cloud);
		return put;
	}

	/**
	 * Para GenMain (la linea "nubes="): los macizos y sus picos, el cielo cubierto de nubes (columnas con alguna nube, en %), los
	 * Corazones de nube (los que tocan otra cosa que nube o corazon, que tienen que ser 0; el minimo, la mediana y el maximo por
	 * banco) y los lagos de las cimas (celdas de agua por
	 * encima del mar)
	 */
	public function azCloudStats() : String {
		var cloud = alloc(BAzureCloud), heart = alloc(BAzureCloudHeart);
		var dark = alloc(BAzureStormCloud), storm = alloc(BAzureStormHeart), storms = 0, darks = 0;
		var covered = 0, hearts = 0, clouds = 0, lake = 0, bare = 0;
		for( p in 0...size * size ) {
			var base = p << HBITS, any = false;
			for( z in 1...HEIGHT ) {
				var c = fget(base + z);
				if( c == cloud || c == dark ) {
					clouds++;
					if( c == dark ) darks++;
					any = true;
				} else if( c == heart || c == storm ) {
					if( c == storm ) storms++ else hearts++;
					any = true;
					var x = p % size, y = Std.int(p / size);
					for( d in [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]] ) {
						var n = get(x + d[0], y + d[1], z + d[2]);
						if( n != cloud && n != heart && n != dark && n != storm ) {
							bare++;
							break;
						}
					}
				} else if( c == WATER && z > waterLevel )
					lake++;
			}
			if( any ) covered++;
		}
		var cores = "-";
		if( azCores != null && azCores.length > 0 ) {
			azCores.sort(function(a, b) return a - b);
			cores = azCores[0] + "/" + azCores[azCores.length >> 1] + "/" + azCores[azCores.length - 1];
		}
		var massifs = 0;
		if( azPeaks != null ) for( k in azPeaks ) if( k.m + 1 > massifs ) massifs = k.m + 1;
		return 'macizos=$massifs picos=${azPeaks == null ? 0 : azPeaks.length} cielo=${Math.round(covered * 1000 / (size * size)) / 10}% nubes=$clouds corazones=$hearts (al aire $bare) por banco=$cores lago=$lake tormenta=$darks/$storms islotes=${azIslands.join(",")} ruinas=${azRuins.join(",")}';
	}
}
