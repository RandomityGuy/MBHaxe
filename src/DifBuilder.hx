package src;

import mis.MisParser;
import dif.Surface;
import shaders.DefaultCubemapMaterial;
import shaders.DefaultNormalMaterial;
import shaders.DefaultMaterial;
import h3d.scene.Mesh;
import shaders.NormalMaterial;
import shaders.NoiseTileMaterial;
import shaders.DirLight;
import shaders.PhongMaterial;
import dif.Edge;
import h3d.shader.pbr.PropsValues;
import h3d.mat.Material;
import src.ResourceLoader;
import src.PathedInterior;
import h3d.Vector;
import collision.CollisionSurface;
import collision.CollisionEntity;
import h3d.mat.Data.Wrap;
import hxd.fs.FileSystem;
import hxd.res.Loader;
import hxd.res.Image;
import h3d.mat.Texture;
import haxe.io.Path;
import hxd.File;
import mesh.Polygon;
import h3d.prim.UV;
import h3d.col.Point;
import dif.math.Point2F;
import dif.math.Point3F;
import h3d.prim.BigPrimitive;
import dif.Interior;
import dif.Dif;
import src.InteriorObject;
import src.MarbleGame;
import src.ResourceLoaderWorker;
import src.Console;
import src.Debug;
import src.LRUCache;

class DifBuilderTriangle {
	public var texture:String;
	public var normal1:Point3F;
	public var normal2:Point3F;
	public var normal3:Point3F;
	public var p1:Point3F;
	public var p2:Point3F;
	public var p3:Point3F;
	public var uv1:Point2F;
	public var uv2:Point2F;
	public var uv3:Point2F;
	public var t1:Point3F;
	public var t2:Point3F;
	public var t3:Point3F;
	public var b1:Point3F;
	public var b2:Point3F;
	public var b3:Point3F;
	public var n1:Point3F;
	public var n2:Point3F;
	public var n3:Point3F;

	public function new() {}
}

class TriangleEdge {
	public var index1:Int;
	public var index2:Int;
	public var farPoint:Int;

	public var surfaceIndex:Int;

	public function new(i1:Int, i2:Int, farPoint:Int, surfaceIndex:Int) {
		if (i2 < i1) {
			index1 = i2;
			index2 = i1;
		} else {
			index1 = i1;
			index2 = i2;
		}
		this.farPoint = farPoint;
		this.surfaceIndex = surfaceIndex;
	}
}

@:publicFields
class DifCache {
	var dif:Dif;
	var difTriangles:Map<String, Array<DifBuilderTriangle>>;
	var prims:Map<String, Polygon>;

	public function new() {}
}

typedef VertexBucket = {
	var referenceNormal:Point3F;
	var triangleIndices:Array<Int>;
	var normals:Array<Point3F>;
}

class DifBuilder {
	static var difCache:LRUCache<DifCache> = new LRUCache(24);

	static var materialDict:Map<String, {
		friction:Float,
		restitution:Float,
		?force:Float
	}> = [
		"friction_none" => {
			friction: 0.01,
			restitution: 0.5
		},
		"friction_low" => {
			friction: 0.2,
			restitution: 1.0
		},
		"friction_low_shadow" => {
			friction: 0.2,
			restitution: 1.0
		},
		"friction_high" => {
			friction: 4.5,
			restitution: 0.5
		},
		"friction_high_shadow" => {
			friction: 4.5,
			restitution: 0.5
		},
		"friction_high_small" => {
			friction: 4.5,
			restitution: 0.5
		},
		"friction_ultrahigh" => {
			friction: 4.5,
			restitution: 0.5
		},
		"friction_ramp_yellow" => {
			friction: 2.0,
			restitution: 1.0
		},
		"oilslick" => {
			friction: 0.05,
			restitution: 0.5
		},
		"base.slick" => {
			friction: 0.05,
			restitution: 0.5
		},
		"ice.slick" => {
			friction: 0.05,
			restitution: 0.5
		},
		"grass" => {
			friction: 1.5,
			restitution: 0.35
		},
		"ice1" => {
			friction: 0.03,
			restitution: 0.95
		},
		"rug" => {
			friction: 6.0,
			restitution: 0.5,
		},
		"tarmac" => {
			friction: 0.35,
			restitution: 0.7
		},
		"carpet" => {
			friction: 6.0,
			restitution: 0.5
		},
		"sand" => {
			friction: 4.0,
			restitution: 0.1
		},
		"water" => {
			friction: 6.0,
			restitution: 0.0,
		},
		"floor_bounce" => {
			friction: 0.2,
			restitution: 0.0,
			force: 15
		},
		"mbp_chevron_friction" => {
			friction: -1.0,
			restitution: 1.0
		},
		"mbp_chevron_friction2" => {
			friction: -1.0,
			restitution: 1.0
		},
		"mbp_chevron_friction3" => {
			friction: -1.0,
			restitution: 1.0
		},
		"mmg_grass" => {
			friction: 0.9,
			restitution: 0.5
		},
		"mmg_sand" => {
			friction: 6.0,
			restitution: 0.1
		},
		"mmg_water" => {
			friction: 6.0,
			restitution: 0.0
		},
		"mmg_ice" => {
			friction: 0.03,
			restitution: 0.95
		},
		"mmg_ice_shadow" => {
			friction: 0.03,
			restitution: 0.95
		},
		"friction_mp_high" => {
			friction: 6,
			restitution: 0.3
		},
		"friction_mp_high_shadow" => {
			friction: 6,
			restitution: 0.3
		},
		"friction_bouncy" => {
			friction: 0.2,
			restitution: 2.0,
			force: 15.0
		}
		];

	static var customMaterialDict:Map<String, {
		friction:Float,
		restitution:Float,
		?force:Float
	}> = [];

	static var customShaderDict:Map<String, Map<String, String>> = [];

	public static function clearDifCache() {
		difCache.clear();
	}

	static function createDefaultMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String, shininess:Float, specularColor:Vector,
			uvScaleFactor:Float = 1, half:Bool = false, halfSmall:Bool = false) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(baseTexture).resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Nearest;
			// diffuseTex.filter = Linear;
			var normalTex = ResourceLoader.getTexture(normalTexture).resource;
			normalTex.wrap = Repeat;
			normalTex.mipMap = Nearest;
			var shader = new DefaultMaterial(diffuseTex, normalTex, shininess, specularColor, uvScaleFactor, half, halfSmall);
			onFinish(shader);
		});
		worker.loadFile(baseTexture);
		worker.loadFile(normalTexture);
		worker.run();
	}

	static function createDefaultCubemapMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String, shininess:Float, specularColor:Vector,
			uvScaleFactor:Float = 1) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(baseTexture).resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Linear;
			diffuseTex.filter = Linear;
			var normalTex = ResourceLoader.getTexture(normalTexture).resource;
			normalTex.wrap = Repeat;
			normalTex.mipMap = Nearest;

			var cubemapTex = new h3d.mat.Texture(128, 128, [Cube]);
			var cubemapFace1 = ResourceLoader.getImage('data/textures/acubexpos2.png').resource;
			var cubemapFace2 = ResourceLoader.getImage('data/textures/acubexneg2.png').resource;
			var cubemapFace3 = ResourceLoader.getImage('data/textures/acubezneg2.png').resource;
			var cubemapFace4 = ResourceLoader.getImage('data/textures/acubezpos2.png').resource;
			var cubemapFace5 = ResourceLoader.getImage('data/textures/acubeypos2.png').resource;
			var cubemapFace6 = ResourceLoader.getImage('data/textures/acubeyneg2.png').resource;
			cubemapTex.uploadPixels(cubemapFace1.getPixels(), 0, 0);
			cubemapTex.uploadPixels(cubemapFace2.getPixels(), 0, 1);
			cubemapTex.uploadPixels(cubemapFace3.getPixels(), 0, 2);
			cubemapTex.uploadPixels(cubemapFace4.getPixels(), 0, 3);
			cubemapTex.uploadPixels(cubemapFace5.getPixels(), 0, 4);
			cubemapTex.uploadPixels(cubemapFace6.getPixels(), 0, 5);

			var shader = new DefaultCubemapMaterial(diffuseTex, normalTex, shininess, specularColor, uvScaleFactor, cubemapTex);
			onFinish(shader);
		});
		worker.loadFile(baseTexture);
		worker.loadFile(normalTexture);
		worker.run();
	}

	static function createDefaultNormalMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, shininess:Float, specularColor:Vector,
			uvScaleFactor:Float = 1) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(baseTexture).resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Linear;
			diffuseTex.filter = Linear;
			var shader = new DefaultNormalMaterial(diffuseTex, shininess, specularColor, uvScaleFactor);
			onFinish(shader);
		});
		worker.loadFile(baseTexture);
		worker.run();
	}

	static function createNoiseTileMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, noiseSuffix:String, shininess:Float, specular:Vector,
			uvScale:Float = 1.0) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture('data/textures/${baseTexture}').resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Linear;
			diffuseTex.filter = Linear;
			var normalTex = ResourceLoader.getTexture('data/textures/tile_intermediate.normal.png').resource;
			normalTex.wrap = Repeat;
			normalTex.mipMap = Nearest;
			var noiseTex = ResourceLoader.getTexture('data/textures/noise${noiseSuffix}.jpg').resource;
			noiseTex.wrap = Repeat;
			noiseTex.mipMap = None;
			var shader = new NoiseTileMaterial(diffuseTex, normalTex, noiseTex, shininess, specular, uvScale);
			#if hl
			shader.useAccurateNoise = true;
			#end
			onFinish(shader);
		});
		worker.loadFile('textures/${baseTexture}');
		worker.loadFile('textures/noise${noiseSuffix}.jpg');
		worker.loadFile('textures/tile_intermediate.normal.png');
		worker.run();
	}

	static function createNoiseTileMaterialCustom(onFinish:hxsl.Shader->Void, baseTexture:String, normalMap:String, noiseTexture:String, shininess:Float,
			specular:Vector, uvScale:Float = 1.0) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(baseTexture).resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Linear;
			diffuseTex.filter = Linear;
			var normalTex = ResourceLoader.getTexture(normalMap).resource;
			normalTex.wrap = Repeat;
			normalTex.mipMap = Nearest;
			var noiseTex = ResourceLoader.getTexture(noiseTexture).resource;
			noiseTex.wrap = Repeat;
			noiseTex.mipMap = None;
			var shader = new NoiseTileMaterial(diffuseTex, normalTex, noiseTex, shininess, specular, uvScale);
			#if hl
			shader.useAccurateNoise = true;
			#end
			onFinish(shader);
		});
		worker.loadFile(baseTexture);
		worker.loadFile(noiseTexture);
		worker.loadFile(normalMap);
		worker.run();
	}

	static function createNormalMapMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture('data/interiors_mbu/${baseTexture}').resource;
			var normalTex = ResourceLoader.getTexture('data/shaders/tex/${normalTexture}').resource;
			normalTex.wrap = Repeat;
			var shader = new NormalMaterial(diffuseTex, normalTex, MarbleGame.instance.world.ambient, MarbleGame.instance.world.dirLight,
				MarbleGame.instance.world.dirLightDir);
			onFinish(shader);
		});
		worker.loadFile('interiors_mbu/${baseTexture}');
		worker.loadFile('shaders/tex/${normalTexture}');
		worker.run();
	}

	static function createNormalMapMaterialCustom(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(baseTexture).resource;
			var normalTex = ResourceLoader.getTexture(normalTexture).resource;
			normalTex.wrap = Repeat;
			var shader = new NormalMaterial(diffuseTex, normalTex, MarbleGame.instance.world.ambient, MarbleGame.instance.world.dirLight,
				MarbleGame.instance.world.dirLightDir);
			onFinish(shader);
		});
		worker.loadFile(baseTexture);
		worker.loadFile(normalTexture);
		worker.run();
	}

	static var shaderMaterialDict:Map<String, (hxsl.Shader->Void)->Void> = [
		'plate_1' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/plate.randomize.png', 'data/textures/plate.normal.png', 8,
			new Vector(1, 1, 0.8, 1), 1, true),
		'plate_1_small' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/plate.randomize.png', 'data/textures/plate.normal.png', 8,
			new Vector(1, 1, 0.8, 1), 1, false, true),
		// Tiles
		'tile_beginner' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '', 40, new Vector(1, 1, 1, 1)),
		'tile_beginner_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_beginner_red' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_red', 40, new Vector(1, 1, 1, 1)),
		'tile_beginner_red_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_red_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_beginner_light' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_red', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_beginner_blue' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_blue', 40, new Vector(1, 1, 1, 1)),
		'tile_beginner_blue_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_blue_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_beginner_dark' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_blue', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_intermediate' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '', 40, new Vector(1, 1, 1, 1)),
		'tile_intermediate_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_intermediate_red' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red', 40, new Vector(1, 1, 1, 1)),
		'tile_intermediate_red_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_intermediate_dark' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red', 40,
			new Vector(1, 1, 1, 1)), // MBP material
		'tile_intermediate_green' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_green', 40, new Vector(1, 1, 1, 1)),
		'tile_intermediate_green_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_green_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_intermediate_light' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_green', 40,
			new Vector(1, 1, 1, 1)), // MBP material
		'tile_advanced' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '', 40, new Vector(1, 1, 1, 1)),
		'tile_advanced_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_advanced_blue' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_blue', 40, new Vector(1, 1, 1, 1)),
		'tile_advanced_blue_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_blue_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_advanced_dark' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_blue', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_advanced_green' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_green', 40, new Vector(1, 1, 1, 1)),
		'tile_advanced_green_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_green_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2)),
		'tile_advanced_light' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_green', 40, new Vector(1, 1, 1, 1)), // MBP Material
		'tile_blue' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_bonus_blue' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_bonus_shadow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_bonus' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_green', 40, new Vector(1, 1, 1, 1)), // MBP Material
		'tile_bonus_yellow' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_green', 40, new Vector(1, 1, 1, 1)), // MBP Material
		'tile_bonus_red' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_blue', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_expert' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_blue', 40, new Vector(1, 1, 1, 1)), // MBP material
		'tile_underside' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_underside.png', '', 40, new Vector(1, 1, 1, 1)),
		// 4x4 Variant
		'tile_beginner_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '', 40, new Vector(1, 1, 1, 1), 4),
		'tile_beginner_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_beginner_red_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_red', 40, new Vector(1, 1, 1, 1), 4),
		'tile_beginner_red_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_red_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_beginner_blue_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_blue', 40, new Vector(1, 1, 1, 1), 4),
		'tile_beginner_blue_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_beginner.png', '_blue_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_intermediate_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '', 40, new Vector(1, 1, 1, 1), 4),
		'tile_intermediate_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_intermediate_red_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red', 40, new Vector(1, 1, 1, 1), 4),
		'tile_intermediate_red_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_red_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_intermediate_green_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_green', 40, new Vector(1, 1, 1, 1), 4),
		'tile_intermediate_green_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_intermediate.png', '_green_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_advanced_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '', 40, new Vector(1, 1, 1, 1), 4),
		'tile_advanced_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_shadow', 40, new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_advanced_blue_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_blue', 40, new Vector(1, 1, 1, 1), 4),
		'tile_advanced_blue_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_blue_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2), 4),
		'tile_advanced_green_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_green', 40, new Vector(1, 1, 1, 1), 4),
		'tile_advanced_green_shadow_4x4' => (onFinish) -> createNoiseTileMaterial(onFinish, 'tile_advanced.png', '_green_shadow', 40,
			new Vector(0.2, 0.2, 0.2, 0.2), 4),
		// Others
		'wall_beginner' => (onFinish) -> createDefaultNormalMaterial(onFinish, 'data/textures/wall_beginner.png', 12, new Vector(0.8, 0.8, 0.6, 1)),
		'edge_white' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/edge_white.png', 'data/textures/edge.normal.png', 50,
			new Vector(0.8, 0.8, 0.8, 1)),
		'edge_white_shadow' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/edge_white_shadow.png', 'data/textures/edge.normal.png', 50,
			new Vector(0.2, 0.2, 0.2, 0.2)),
		'beam' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/beam.png', 'data/textures/beam.normal.png', 12, new Vector(0.8, 0.8, 0.6, 1)),
		'beam_side' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/beam_side.png', 'data/textures/beam_side.normal.png', 12,
			new Vector(0.8, 0.8, 0.6, 1)),
		'friction_low' => (onFinish) -> createDefaultCubemapMaterial(onFinish, 'data/textures/friction_low.png', 'data/textures/friction_low.normal.png', 128,
			new Vector(1, 1, 1, 0.8)),
		'friction_low_shadow' => (onFinish) -> createDefaultCubemapMaterial(onFinish, 'data/textures/friction_low_shadow.png',
			'data/textures/friction_low.normal.png', 128, new Vector(0.3, 0.3, 0.35, 1)),
		'friction_high' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/friction_high.png', 'data/textures/friction_high.normal.png', 10,
			new Vector(0.3, 0.3, 0.35, 1)),
		'friction_ultrahigh' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/friction_high.png', 'data/textures/friction_high.normal.png', 10,
			new Vector(0.3, 0.3, 0.35, 1)),
		'friction_high_shadow' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/friction_high_shadow.png',
			'data/textures/friction_high.normal.png', 10, new Vector(0.15, 0.15, 0.16, 1.0)),
		'friction_high_small' => (onFinish) -> createDefaultMaterial(onFinish, 'data/textures/friction_high.png', 'data/textures/friction_high.normal.png',
			10, new Vector(0.3, 0.3, 0.35, 1), 2),
		'friction_bouncy' => (onFinish) -> createDefaultNormalMaterial(onFinish, 'data/textures/friction_bouncy.png', 8, new Vector(0.4, 0.4, 0.2, 1)),
		'tile_bouncy' => (onFinish) -> createDefaultNormalMaterial(onFinish, 'data/textures/friction_bouncy.png', 8, new Vector(0.4, 0.4, 0.2, 1)),
		'tile_bouncy2' => (onFinish) -> createDefaultNormalMaterial(onFinish, 'data/textures/friction_bouncy.png', 8, new Vector(0.4, 0.4, 0.2, 1)),
		'stripe_caution' => (onFinish) -> createDefaultNormalMaterial(onFinish, 'data/textures/stripe_caution.png', 12, new Vector(0.8, 0.8, 0.6, 1)),
	];

	public static function setCustomMaterialDefinitions(materials:Map<String, {friction:Float, restitution:Float, ?force:Float}>) {
		customMaterialDict = materials;
	}

	public static function setCustomShaderDefinitions(materials:Map<String, Map<String, String>>) {
		customShaderDict = materials;
	}

	static function buildShaderMaterial(materialDef:Map<String, String>, onFinish:hxsl.Shader->Void) {
		if (materialDef.exists("type")) {
			var materialType = materialDef.get("type");
			switch (materialType) {
				case "DefaultMaterial":
					createDefaultMaterial(onFinish, materialDef.get("diffuse") ?? "data/textures/defaultdiffuse.png",
						materialDef.get("normal") ?? "data/textures/defaultnormal.png",
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 0.0,
						materialDef.exists("specular") ? MisParser.parseVector4(materialDef.get("specular")) : new Vector(),
						materialDef.exists("uvScale") ? MisParser.parseNumber(materialDef.get("uvScale")) : 1.0,
						MisParser.parseBoolean(materialDef.get("half")));
				case "DefaultCubemapMaterial":
					createDefaultCubemapMaterial(onFinish, materialDef.get("diffuse") ?? "data/textures/defaultdiffuse.png",
						materialDef.get("normal") ?? "data/textures/defaultnormal.png",
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 0.0,
						materialDef.exists("specular") ? MisParser.parseVector4(materialDef.get("specular")) : new Vector(),
						materialDef.exists("uvScale") ? MisParser.parseNumber(materialDef.get("uvScale")) : 1.0);
				case "DefaultNormalMaterial":
					createDefaultNormalMaterial(onFinish, materialDef.get("diffuse") ?? "data/textures/defaultdiffuse.png",
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 0.0,
						materialDef.exists("specular") ? MisParser.parseVector4(materialDef.get("specular")) : new Vector(),
						materialDef.exists("uvScale") ? MisParser.parseNumber(materialDef.get("uvScale")) : 1.0);
				case "NoiseTileMaterial":
					createNoiseTileMaterialCustom(onFinish, materialDef.get("diffuse") ?? "data/textures/defaultdiffuse.png",
						materialDef.get("normal") ?? 'data/textures/tile_intermediate.normal.png', materialDef.get("noise") ?? 'data/textures/noise.jpg',
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 0.0,
						materialDef.exists("specular") ? MisParser.parseVector4(materialDef.get("specular")) : new Vector(),
						materialDef.exists("uvScale") ? MisParser.parseNumber(materialDef.get("uvScale")) : 1.0);
				case "NormalMapMaterial":
					createNormalMapMaterialCustom(onFinish, materialDef.get("diffuse") ?? "data/textures/defaultdiffuse.png",
						materialDef.get("normal") ?? "data/textures/defaultnormal.png");
				default:
					return false;
			}
			return true;
		} else {
			return false;
		}
	}

	static function collisionFanFromSurface(surface:Surface) {
		var tempIndices = [0];
		var i = 1;
		while (i < surface.windingCount) {
			tempIndices.push(i);
			i += 2;
		}
		i = (surface.windingCount - 1) & (~0x1);
		while (i > 0) {
			tempIndices.push(i);
			i -= 2;
		}
		var fanIndices:Array<Int> = [];
		for (i in 0...surface.windingCount) {
			if (surface.fanMask & (1 << i) != 0) {
				fanIndices.push(surface.windingStart + tempIndices[i]);
			}
		}
		return fanIndices;
	}

	public static function loadDif(path:String, itr:InteriorObject, onFinish:Void->Void, ?so:Int = -1, makeCollideable = true) {
		#if (js || android)
		path = StringTools.replace(path, "data/", "");
		#end

		function stripTexName(tex:String) {
			var dotpos = tex.lastIndexOf(".");
			var slashpos = tex.lastIndexOf("/") + 1;
			if (dotpos == -1) {
				dotpos = tex.length;
			}
			if (slashpos == -1) {
				slashpos = 0;
			}
			return tex.substring(slashpos, dotpos);
		}

		#if android
		fs.ManifestFileSystem.ManifestEntry.doQuickLoad = true;
		#end
		ResourceLoader.load(path).entry.load(() -> {
			var dif:Dif = null;
			var cache:DifCache = null;
			var cachePath = '${path}${so}';
			if (difCache.exists(cachePath)) {
				cache = difCache.get(cachePath);
				dif = cache.dif;
			} else {
				var difresource = ResourceLoader.loadInterior(path);
				difresource.acquire();
				dif = difresource.resource;
				dumbDownDif(dif);
			}
			var geo = (so == -1 ? dif.interiors[0] : dif.subObjects[so]);
			var triangles = [];
			var textures = [];
			var collider = new CollisionEntity(itr);
			var vertexBuckets = new Map<Point3F, Array<VertexBucket>>();
			var edges = [];
			var colliderSurfaces = [];
			var mats = new Map<String, Array<DifBuilderTriangle>>();
			var difEdges:Map<Int, Edge> = [];
			if (cache != null) {
				mats = cache.difTriangles;
			}
			if (cache == null || makeCollideable) {
				mats = [];
				colliderSurfaces = [];
				difEdges = [];
				for (i in 0...geo.surfaces.length) {
					var surfaceindex = i;
					var surface = geo.surfaces[surfaceindex];
					if (surface == null)
						continue;
					var planeindex = surface.planeIndex;
					var planeFlipped = (planeindex & 0x8000) == 0x8000;
					if (planeFlipped)
						planeindex &= ~0x8000;
					var plane = geo.planes[planeindex];
					var normal = geo.normals[plane.normalIndex];
					if (planeFlipped)
						normal = normal.scalar(-1);
					var texture = geo.materialList[surface.textureIndex];
					if (!textures.contains(texture))
						textures.push(texture);
					var points = geo.points;
					var colliderSurface = new CollisionSurface();
					colliderSurface.points = [];
					colliderSurface.normals = [];
					colliderSurface.transformKeys = [];
					colliderSurface.vertexCounts = [];

					// Pick the three non-collinear points
					var texPlanes = geo.texGenEQs[surface.texGenIndex];

					var startIdx = 0;
					while (true) {
						var pc0 = geo.points[geo.windings[surface.windingStart + startIdx + 1]];
						var pc1 = geo.points[geo.windings[surface.windingStart + startIdx]];
						var pc2 = geo.points[geo.windings[surface.windingStart + startIdx + 2]];

						var tc0 = new Vector(texPlanes.planeX.x * pc0.x
							+ texPlanes.planeX.y * pc0.y
							+ texPlanes.planeX.z * pc0.z
							+ texPlanes.planeX.d,
							texPlanes.planeY.x * pc0.x
							+ texPlanes.planeY.y * pc0.y
							+ texPlanes.planeY.z * pc0.z
							+ texPlanes.planeY.d, 0, 0);
						var tc1 = new Vector(texPlanes.planeX.x * pc1.x
							+ texPlanes.planeX.y * pc1.y
							+ texPlanes.planeX.z * pc1.z
							+ texPlanes.planeX.d,
							texPlanes.planeY.x * pc1.x
							+ texPlanes.planeY.y * pc1.y
							+ texPlanes.planeY.z * pc1.z
							+ texPlanes.planeY.d, 0, 0);
						var tc2 = new Vector(texPlanes.planeX.x * pc2.x
							+ texPlanes.planeX.y * pc2.y
							+ texPlanes.planeX.z * pc2.z
							+ texPlanes.planeX.d,
							texPlanes.planeY.x * pc2.x
							+ texPlanes.planeY.y * pc2.y
							+ texPlanes.planeY.z * pc2.z
							+ texPlanes.planeY.d, 0, 0);

						var edge1 = new Vector(pc1.x - pc0.x, tc1.x - tc0.x, tc1.y - tc0.y);
						var edge2 = new Vector(pc2.x - pc0.x, tc2.x - tc0.x, tc2.y - tc0.y);
						var cp = edge1.cross(edge2);

						if (cp.lengthSq() > 1e-12) {
							break;
						}

						startIdx += 3;
						if (startIdx >= surface.windingCount) {
							startIdx = 0;
							break;
						}
					}

					var pc0 = geo.points[geo.windings[surface.windingStart + startIdx + 1]];
					var pc1 = geo.points[geo.windings[surface.windingStart + startIdx]];
					var pc2 = geo.points[geo.windings[surface.windingStart + startIdx + 2]];

					var tc0 = new Vector(texPlanes.planeX.x * pc0.x
						+ texPlanes.planeX.y * pc0.y
						+ texPlanes.planeX.z * pc0.z
						+ texPlanes.planeX.d,
						texPlanes.planeY.x * pc0.x
						+ texPlanes.planeY.y * pc0.y
						+ texPlanes.planeY.z * pc0.z
						+ texPlanes.planeY.d, 0, 0);
					var tc1 = new Vector(texPlanes.planeX.x * pc1.x
						+ texPlanes.planeX.y * pc1.y
						+ texPlanes.planeX.z * pc1.z
						+ texPlanes.planeX.d,
						texPlanes.planeY.x * pc1.x
						+ texPlanes.planeY.y * pc1.y
						+ texPlanes.planeY.z * pc1.z
						+ texPlanes.planeY.d, 0, 0);
					var tc2 = new Vector(texPlanes.planeX.x * pc2.x
						+ texPlanes.planeX.y * pc2.y
						+ texPlanes.planeX.z * pc2.z
						+ texPlanes.planeX.d,
						texPlanes.planeY.x * pc2.x
						+ texPlanes.planeY.y * pc2.y
						+ texPlanes.planeY.z * pc2.z
						+ texPlanes.planeY.d, 0, 0);

					var edge1 = new Vector(pc1.x - pc0.x, tc1.x - tc0.x, tc1.y - tc0.y);
					var edge2 = new Vector(pc2.x - pc0.x, tc2.x - tc0.x, tc2.y - tc0.y);
					var cp = edge1.cross(edge2);
					var s = new Vector();
					var t = new Vector();
					if (Math.abs(cp.x) > 1e-12) {
						s.x = -cp.y / cp.x;
						t.x = -cp.z / cp.x;
					}
					edge1.set(pc1.y - pc0.y, tc1.x - tc0.x, tc1.y - tc0.y);
					edge2.set(pc2.y - pc0.y, tc2.x - tc0.x, tc2.y - tc0.y);
					cp.load(edge1.cross(edge2));
					if (Math.abs(cp.x) > 1e-12) {
						s.y = -cp.y / cp.x;
						t.y = -cp.z / cp.x;
					}
					edge1.set(pc1.z - pc0.z, tc1.x - tc0.x, tc1.y - tc0.y);
					edge2.set(pc2.z - pc0.z, tc2.x - tc0.x, tc2.y - tc0.y);
					cp.load(edge1.cross(edge2));
					if (Math.abs(cp.x) > 1e-12) {
						s.z = -cp.y / cp.x;
						t.z = -cp.z / cp.x;
					}
					s.normalize();
					t.normalize();
					var st = s.cross(t);
					if (st.x * normal.x + st.y * normal.y + st.z * normal.z < 0) {
						st.scale(-1);
					}
					// s.x *= -1;
					// t.x *= -1;
					// st.x *= -1;

					for (k in (surface.windingStart + 2)...(surface.windingStart + surface.windingCount)) {
						var p1, p2, p3;
						var i1, i2, i3;
						if ((k - (surface.windingStart + 2)) % 2 == 0) {
							i1 = k;
							i2 = k - 1;
							i3 = k - 2;
							p1 = points[geo.windings[k]];
							p2 = points[geo.windings[k - 1]];
							p3 = points[geo.windings[k - 2]];
						} else {
							i1 = k - 2;
							i2 = k - 1;
							i3 = k;
							p1 = points[geo.windings[k - 2]];
							p2 = points[geo.windings[k - 1]];
							p3 = points[geo.windings[k]];
						}
						var e1 = new TriangleEdge(geo.windings[k], geo.windings[k - 1], geo.windings[k - 2], surfaceindex);
						var e2 = new TriangleEdge(geo.windings[k - 1], geo.windings[k - 2], geo.windings[k], surfaceindex);
						var e3 = new TriangleEdge(geo.windings[k], geo.windings[k - 2], geo.windings[k - 1], surfaceindex);
						edges.push(e1);
						edges.push(e2);
						edges.push(e3);
						var texgen = geo.texGenEQs[surface.texGenIndex];
						var uv1 = new Point2F(p1.x * texgen.planeX.x
							+ p1.y * texgen.planeX.y
							+ p1.z * texgen.planeX.z
							+ texgen.planeX.d,
							p1.x * texgen.planeY.x
							+ p1.y * texgen.planeY.y
							+ p1.z * texgen.planeY.z
							+ texgen.planeY.d);
						var uv2 = new Point2F(p2.x * texgen.planeX.x
							+ p2.y * texgen.planeX.y
							+ p2.z * texgen.planeX.z
							+ texgen.planeX.d,
							p2.x * texgen.planeY.x
							+ p2.y * texgen.planeY.y
							+ p2.z * texgen.planeY.z
							+ texgen.planeY.d);
						var uv3 = new Point2F(p3.x * texgen.planeX.x
							+ p3.y * texgen.planeX.y
							+ p3.z * texgen.planeX.z
							+ texgen.planeX.d,
							p3.x * texgen.planeY.x
							+ p3.y * texgen.planeY.y
							+ p3.z * texgen.planeY.z
							+ texgen.planeY.d);
						var tri = new DifBuilderTriangle();
						tri.texture = texture;
						tri.normal1 = normal;
						tri.normal2 = normal;
						tri.normal3 = normal;
						tri.p1 = p1;
						tri.p2 = p2;
						tri.p3 = p3;
						tri.uv1 = uv1;
						tri.uv2 = uv2;
						tri.uv3 = uv3;

						tri.t1 = new Point3F(s.x, s.y, s.z);
						tri.n1 = new Point3F(st.x, st.y, st.z);
						tri.b1 = new Point3F(t.x, t.y, t.z);
						tri.t2 = new Point3F(s.x, s.y, s.z);
						tri.n2 = new Point3F(st.x, st.y, st.z);
						tri.b2 = new Point3F(t.x, t.y, t.z);
						tri.t3 = new Point3F(s.x, s.y, s.z);
						tri.n3 = new Point3F(st.x, st.y, st.z);
						tri.b3 = new Point3F(t.x, t.y, t.z);
						triangles.push(tri);
						var materialName = stripTexName(texture).toLowerCase();
						if (makeCollideable) {
							var hasCustomMaterialInfo = customMaterialDict.exists(materialName);
							if (hasCustomMaterialInfo) {
								var minfo = customMaterialDict.get(materialName);
								colliderSurface.friction = minfo.friction;
								colliderSurface.restitution = minfo.restitution;
								colliderSurface.force = minfo.force != null ? minfo.force : 0;
							} else {
								var hasMaterialInfo = materialDict.exists(materialName);
								if (hasMaterialInfo) {
									var minfo = materialDict.get(materialName);
									colliderSurface.friction = minfo.friction;
									colliderSurface.restitution = minfo.restitution;
									colliderSurface.force = minfo.force != null ? minfo.force : 0;
								}
							}
						}
						for (v in [p1, p2, p3]) {
							var buckets = vertexBuckets.get(v);
							if (buckets == null) {
								buckets = [];
								vertexBuckets.set(v, buckets);
							}
							var bucket:VertexBucket = null;
							for (j in 0...buckets.length) {
								bucket = buckets[j];
								if (normal.dot(bucket.referenceNormal) > Math.cos(Math.PI / 12))
									break;
								bucket = null;
							}
							if (bucket == null) {
								bucket = {
									referenceNormal: normal,
									triangleIndices: [],
									normals: [],
								};
								buckets.push(bucket);
							}
							bucket.triangleIndices.push(triangles.length - 1);
							bucket.normals.push(normal);
						}
					}
					if (makeCollideable) {
						// make collider surface
						var collisionFan = collisionFanFromSurface(surface);
						// collisionFan.reverse(); // reverse the winding for math to make sense due to the chirality flip
						for (idx in collisionFan) {
							var point = points[geo.windings[idx]];
							var normal = normal;
							colliderSurface.addPoint(-point.x, point.y, point.z);
							colliderSurface.transformKeys.push(0);
						}
						colliderSurface.addNormal(-normal.x, normal.y, normal.z);
						colliderSurface.vertexCounts.push(collisionFan.length);

						colliderSurface.generateBoundingBox();
						colliderSurface.initialize();
						collider.addSurface(colliderSurface);
						colliderSurfaces.push(colliderSurface);
					}
				}
				if (makeCollideable) {
					for (i in 0...geo.nullSurfaces.length) {
						var surface = geo.nullSurfaces[i];

						var planeindex = surface.planeIndex;
						var planeFlipped = (planeindex & 0x8000) == 0x8000;
						if (planeFlipped)
							planeindex &= ~0x8000;
						var plane = geo.planes[planeindex];
						var normal = geo.normals[plane.normalIndex];
						if (planeFlipped)
							normal = normal.scalar(-1);

						var colliderSurface = new CollisionSurface();
						colliderSurface.points = [];
						colliderSurface.normals = [];
						colliderSurface.transformKeys = [];
						colliderSurface.vertexCounts = [];
						for (j in surface.windingStart...surface.windingStart + surface.windingCount) {
							var point = geo.points[geo.windings[j]];
							colliderSurface.addPoint(-point.x, point.y, point.z);
							colliderSurface.transformKeys.push(0);
						}
						colliderSurface.addNormal(-normal.x, normal.y, normal.z);
						colliderSurface.vertexCounts.push(surface.windingCount);
						colliderSurface.generateBoundingBox();
						colliderSurface.initialize();
						collider.addSurface(colliderSurface);
						colliderSurfaces.push(colliderSurface);
					}
				}
				var time = Console.time();
				for (vtex => buckets in vertexBuckets) {
					for (i in 0...buckets.length) {
						var bucket = buckets[i];
						var avgNormal = new Point3F();
						for (normal in bucket.normals)
							avgNormal = avgNormal.add(normal);
						avgNormal = avgNormal.scalarDiv(bucket.normals.length);
						for (j in 0...bucket.triangleIndices.length) {
							var index = bucket.triangleIndices[j];
							var tri = triangles[index];
							if (tri.p1 == vtex) {
								tri.normal1 = avgNormal;
								tri.n1 = avgNormal;
								tri.t1 = tri.t1.sub(avgNormal.scalar(avgNormal.dot(tri.t1))).normalized();
								tri.b1 = tri.b1.sub(avgNormal.scalar(avgNormal.dot(tri.b1))).normalized();
							}
							if (tri.p2 == vtex) {
								tri.normal2 = avgNormal;
								tri.n2 = avgNormal;
								tri.t2 = tri.t2.sub(avgNormal.scalar(avgNormal.dot(tri.t2))).normalized();
								tri.b2 = tri.b2.sub(avgNormal.scalar(avgNormal.dot(tri.b2))).normalized();
							}
							if (tri.p3 == vtex) {
								tri.normal3 = avgNormal;
								tri.n3 = avgNormal;
								tri.t3 = tri.t3.sub(avgNormal.scalar(avgNormal.dot(tri.t3))).normalized();
								tri.b3 = tri.b3.sub(avgNormal.scalar(avgNormal.dot(tri.b3))).normalized();
							}
						}
					}
				}
				for (index => value in triangles) {
					if (mats.exists(value.texture)) {
						mats[value.texture].push(value);
					} else {
						mats.set(value.texture, [value]);
					}
				}
				var interval = Console.time() - time;
				Console.log('Normal smoothing build time: ${interval}');
			}
			if (makeCollideable) {
				collider.finalize();
				itr.collider = collider;
			}
			var buildNewCache = false;
			if (cache == null) {
				cache = new DifCache();
				cache.difTriangles = mats;
				cache.dif = dif;
				cache.prims = [];
				buildNewCache = true;
				difCache.set(cachePath, cache);
			}
			function canFindTex(tex:String) {
				if (["NULL"].contains(tex)) {
					return false;
				}
				tex = Path.withoutExtension(Path.withoutDirectory(tex));

				#if (js || android)
				path = StringTools.replace(path, "data/", "");
				#end

				if (ResourceLoader.exists("data/textures/" + tex + ".jpg")) {
					return true;
				}
				if (ResourceLoader.exists("data/textures/" + tex + ".png")) {
					return true;
				}

				// alright now go use the default torque texture finding method
				var exts = [".jpg", ".png", ".jpeg", ".bmp"];
				var dir = Path.directory(path);
				while (true) {
					// we recursively go up the directory tree until we find a texture
					for (ext in exts) {
						if (ResourceLoader.exists(Path.join([dir, tex + ext]))) {
							return true;
						}
					}
					// Move up one directory level
					dir = Path.directory(dir);
					if (dir == "") {
						break;
					}
				}

				return false;
			}
			function tex(tex:String):String {
				tex = Path.withoutExtension(Path.withoutDirectory(tex));

				if (ResourceLoader.exists("data/textures/" + tex + ".jpg")) {
					return "data/textures/" + tex + ".jpg";
				}
				if (ResourceLoader.exists("data/textures/" + tex + ".png")) {
					return "data/textures/" + tex + ".png";
				}

				// alright now go use the default torque texture finding method
				var exts = [".jpg", ".png", ".jpeg", ".bmp"];
				var dir = Path.directory(path);
				while (true) {
					// we recursively go up the directory tree until we find a texture
					for (ext in exts) {
						if (ResourceLoader.exists(Path.join([dir, tex + ext]))) {
							return Path.join([dir, tex + ext]);
						}
					}
					// Move up one directory level
					dir = Path.directory(dir);
					if (dir == "") {
						break;
					}
				}

				return null;
			}
			var loadtexs = [];
			for (grp => tris in mats) {
				if (canFindTex(grp)) {
					loadtexs.push(tex(grp));
				}
			}
			#if hl
			var memStats = hl.Gc.stats();
			trace('Interior: ${path} ${memStats.currentMemory} ${memStats.totalAllocated} ${memStats.allocationCount}');
			#end
			var worker = new ResourceLoaderWorker(() -> {
				var shaderWorker = new ResourceLoaderWorker(() -> {
					onFinish();
				});

				var time = Console.time();
				for (grp => tris in mats) {
					var prim:Polygon = null;

					if (!buildNewCache && cache != null) {
						prim = cache.prims.get(grp);
					} else {
						var points = [];
						var normals = [];
						var uvs = [];
						var t = [];
						var b = [];
						var n = [];
						for (tri in tris) {
							var p1 = new Point(-tri.p1.x, tri.p1.y, tri.p1.z);
							var p2 = new Point(-tri.p2.x, tri.p2.y, tri.p2.z);
							var p3 = new Point(-tri.p3.x, tri.p3.y, tri.p3.z);
							var n1 = new Point(-tri.normal1.x, tri.normal1.y, tri.normal1.z);
							var n2 = new Point(-tri.normal2.x, tri.normal2.y, tri.normal2.z);
							var n3 = new Point(-tri.normal3.x, tri.normal3.y, tri.normal3.z);
							var uv1 = new UV(tri.uv1.x, tri.uv1.y);
							var uv2 = new UV(tri.uv2.x, tri.uv2.y);
							var uv3 = new UV(tri.uv3.x, tri.uv3.y);
							points.push(p3);
							points.push(p2);
							points.push(p1);
							normals.push(n3);
							normals.push(n2);
							normals.push(n1);
							uvs.push(uv3);
							uvs.push(uv2);
							uvs.push(uv1);
							t.push(new Point(-tri.t3.x, tri.t3.y, tri.t3.z));
							t.push(new Point(-tri.t2.x, tri.t2.y, tri.t2.z));
							t.push(new Point(-tri.t1.x, tri.t1.y, tri.t1.z));
							b.push(new Point(-tri.b3.x, tri.b3.y, tri.b3.z));
							b.push(new Point(-tri.b2.x, tri.b2.y, tri.b2.z));
							b.push(new Point(-tri.b1.x, tri.b1.y, tri.b1.z));
							n.push(new Point(-tri.n3.x, tri.n3.y, tri.n3.z));
							n.push(new Point(-tri.n2.x, tri.n2.y, tri.n2.z));
							n.push(new Point(-tri.n1.x, tri.n1.y, tri.n1.z));
						}
						prim = new Polygon(points);
						prim.uvs = uvs;
						prim.normals = normals;
						prim.tangents = t;
						prim.bitangents = b;
						prim.texMatNormals = n;
						if (buildNewCache) {
							cache.prims.set(grp, prim);
						}
					}

					var texture:Texture;
					var material:Material;
					var exactName = stripTexName(StringTools.replace(grp.toLowerCase(), "textures/", ""));
					if (canFindTex(grp) || shaderMaterialDict.exists(exactName)) {
						material = h3d.mat.Material.create();
						if (shaderMaterialDict.exists(exactName)) {
							var retrievefunc = shaderMaterialDict[exactName];
							shaderWorker.addTask(fwd -> {
								retrievefunc(shad -> {
									// var zPass = material.mainPass.clone();
									// zPass.removeShader(material.textureShader);
									// var tx = zPass.getShader(h3d.shader.Texture);
									// zPass.removeShader(tx);
									// zPass.setColorMask(false, false, false, false);
									// zPass.depthWrite = true;
									// zPass.setPassName("zPass");
									// material.addPass(zPass);

									material.mainPass.depthTest = LessEqual;
									material.mainPass.removeShader(material.textureShader);
									material.mainPass.addShader(shad);
									var thisprops:Dynamic = material.getDefaultProps();
									thisprops.light = false; // We will calculate our own lighting
									material.props = thisprops;
									material.shadows = false;
									material.receiveShadows = true;
									material.mainPass.setPassName("interior");
									fwd();
								});
							});
						} else if (customShaderDict.exists(exactName)) {
							var shaderDef = customShaderDict.get(exactName);
							shaderWorker.addTask(fwd -> {
								if (buildShaderMaterial(shaderDef, (shad) -> {
									var zPass = material.mainPass.clone();
									zPass.removeShader(material.textureShader);
									var tx = zPass.getShader(h3d.shader.Texture);
									zPass.removeShader(tx);
									zPass.setColorMask(false, false, false, false);
									zPass.depthWrite = true;
									zPass.setPassName("zPass");
									material.addPass(zPass);

									material.mainPass.depthTest = LessEqual;
									material.mainPass.removeShader(material.textureShader);
									material.mainPass.addShader(shad);
									var thisprops:Dynamic = material.getDefaultProps();
									thisprops.light = false; // We will calculate our own lighting
									material.props = thisprops;
									material.shadows = false;
									material.receiveShadows = true;
									material.mainPass.setPassName("interior");
									fwd();
								})) {
									texture = ResourceLoader.getTextureRealpath(tex(grp)).resource; // ResourceLoader.getTexture(tex(grp), false).resource;
									texture.wrap = Wrap.Repeat;
									texture.mipMap = Linear;
									material.texture = texture;
									material.shadows = false;
									material.receiveShadows = true;
								}
							});
						} else {
							texture = ResourceLoader.getTextureRealpath(tex(grp)).resource; // ResourceLoader.getTexture(tex(grp), false).resource;
							texture.wrap = Wrap.Repeat;
							texture.mipMap = Linear;
							material.texture = texture;
							material.shadows = false;
							material.receiveShadows = true;
						}
					} else {
						Console.warn('Unable to load ${grp} texture for dif ${path}');
						material = Material.create();
						material.shadows = false;
						material.receiveShadows = true;
					}
					// material.mainPass.addShader(new h3d.shader.pbr.PropsValues(1, 0, 0, 1));
					if (Debug.wireFrame)
						material.mainPass.wireframe = true;

					var mesh = new Mesh(prim, material, itr);
				}
				var interval = Console.time() - time;
				Console.log('Geometry build time ${interval}');

				time = Console.time();
				shaderWorker.run();
				interval = Console.time() - time;
				Console.log('Shader building time ${interval}');
			});
			for (f in loadtexs) {
				worker.loadFile(f);
			}
			#if android
			fs.ManifestFileSystem.ManifestEntry.doQuickLoad = false;
			#end
			worker.run();
		});
	}

	// Keeps only relevant parts of the dif to reduce memory footprint
	static function dumbDownDif(dif:Dif) {
		dif.aiSpecialNodes = null;
		dif.forceFields = null;
		dif.triggers = null;
		dif.gameEntities = null;
		dif.interiorPathfollowers = null;
		dif.triggers = null;
		dif.vehicleCollision = null;
		for (itr in dif.interiors.concat(dif.subObjects)) {
			itr.alarmAmbientColor = null;
			itr.alarmLMapIndices = null;
			itr.animatedLights = null;
			itr.baseAmbientColor = null;
			itr.bspNodes = null;
			itr.bspSolidLeaves = null;
			itr.convexHullEmitStrings = null;
			itr.convexHulls = null;
			itr.coordBinIndices = null;
			itr.boundingSphere = null;
			itr.coordBins = null;
			itr.edges = null;
			itr.edges2 = null;
			itr.hullEmitStringIndices = null;
			itr.hullIndices = null;
			itr.hullPlaneIndices = null;
			itr.hullSurfaceIndices = null;
			itr.lightMaps = null;
			itr.lightStates = null;
			itr.nameBuffer = null;
			itr.normalIndices = null;
			itr.normalLMapIndices = null;
			itr.pointVisibilities = null;
			itr.polyListPlanes = null;
			itr.polyListPoints = null;
			itr.polyListStrings = null;
			itr.portals = null;
			itr.solidLeafSurfaces = null;
			itr.stateDataBuffers = null;
			itr.zones = null;
			itr.zoneSurfaces = null;
			itr.zoneStaticMeshes = null;
			itr.windingIndices = null;
			itr.texNormals = null;
			itr.texMatrices = null;
			itr.texMatIndices = null;
			itr.stateDatas = null;
		}
	}
}
