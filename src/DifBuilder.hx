package src;

import mis.MisParser;
import dif.Surface;
import shaders.PQMaterial;
import h3d.scene.MultiMaterial;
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
import h3d.scene.Mesh;
import h3d.prim.UV;
import h3d.col.Point;
import src.Polygon;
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
import src.PQMaterials;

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

typedef VertexBucket = {
	var referenceNormal:Point3F;
	var triangleIndices:Array<Int>;
	var normals:Array<Point3F>;
}

class DifBuilder {
	public static var materialDict:Map<String, {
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
			restitution: 0.5
		},
		"friction_low_shadow" => {
			friction: 0.2,
			restitution: 0.5
		},
		"friction_high" => {
			friction: 1.5,
			restitution: 0.5
		},
		"friction_high_shadow" => {
			friction: 1.5,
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
		"xmasice" => {
			friction: 0.03,
			restitution: 0.95
		},
		"xmasice_shadow" => {
			friction: 0.03,
			restitution: 0.95
		},
		"mmg_ice_shadow" => {
			friction: 0.03,
			restitution: 0.95
		},
		"spooky_acidwater" => {
			friction: 6.0,
			restitution: 0.0
		},
		"spooky_dirt" => {
			friction: 6.0,
			restitution: 0.3
		},
		"spooky_grass" => {
			friction: 2.0,
			restitution: 0.75
		},
		"xmassnow" => {
			friction: 3.0,
			restitution: 0.2
		},
		"xmassnowshadow" => {
			friction: 3.0,
			restitution: 0.2
		},
		"friction_mp_high" => {
			friction: 6,
			restitution: 0.3
		},
		"friction_mp_high_shadow" => {
			friction: 6,
			restitution: 0.3
		},
		"pq_lava" => {
			friction: 1,
			restitution: 2,
			force: 15.0
		},
		"pq_friction_bouncy" => {
			friction: 0.2,
			restitution: 0.0,
			force: 15.0
		},
		"pq_friction_water" => {
			friction: 6.0,
			restitution: 0.0
		},
		"pq_friction_grass" => {
			friction: 2,
			restitution: 0.5
		},
		"pq_friction_ice" => {
			friction: 0.07331,
			restitution: 0.75
		},
		"pq_friction_ice_with_danger" => {
			friction: 0.07331,
			restitution: 0.75
		},
		"pq_friction_mud" => {
			friction: 0.3,
			restitution: 0.5
		},
		"pq_friction_sand" => {
			friction: 4,
			restitution: 0.15
		},
		"pq_friction_space" => {
			friction: 0.01,
			restitution: 0.35
		},
		"bumper-rubber" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"triang-side" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"triang-top" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"pball-round-side" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"pball-round-top" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"pball-round-bottm" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"bumper" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"sigil_glow" => {friction: 0.5, restitution: 0.0, force: 15.0},
		"shard_snow" => {friction: 0.0, restitution: 0.0, force: 0.0},
		"base.shard_ice" => {friction: 0.0, restitution: 0.0, force: 0.0},
		"roundbumper_tex" => {
			friction: 0.2,
			restitution: 0.0,
			force: 15.0
		},
		"tribumper_tex" => {
			friction: 0.2,
			restitution: 0.0,
			force: 15.0
		},
		"repul_stripe_caution" => {
			friction: 1.0,
			restitution: 1.0,
			force: 10.0
		},
		"repul_pq_construction_concrete" => {
			friction: 1.0,
			restitution: 1.0,
			force: 10.0
		},
		"pq_ray_wall_combo_repul" => {
			friction: 1.0,
			restitution: 1.0,
			force: 5.0
		},
		"stickconcrete" => {
			friction: 1.0,
			restitution: 0.0
		},
		];

	static var customMaterialDict:Map<String, {
		friction:Float,
		restitution:Float,
		?force:Float
	}> = [];

	static var customShaderDict:Map<String, Map<String, String>> = [];

	public static function createPhongMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String, shininess:Float, specularColor:Vector,
			uvScaleFactor:Float = 1) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture('data/interiors_mbu/${baseTexture}')).resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Nearest;
			var normalTex = ResourceLoader.getTexture('data/shaders/tex/${normalTexture}').resource;
			normalTex.wrap = Repeat;
			normalTex.mipMap = Nearest;
			var shader = new PhongMaterial(diffuseTex, normalTex, shininess, specularColor, MarbleGame.instance.world.ambient,
				MarbleGame.instance.world.dirLight, MarbleGame.instance.world.dirLightDir, uvScaleFactor);
			if (uvScaleFactor == 0.5)
				shader.isHalfTile = true;
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture('data/interiors_mbu/${baseTexture}'));
		worker.loadFile('shaders/tex/${normalTexture}');
		worker.run();
	}

	static function createDefaultMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String, shininess:Float, specularColor:Vector,
			uvScaleFactor:Float = 1) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture(baseTexture)).resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Nearest;
			// diffuseTex.filter = Linear;
			var normalTex = ResourceLoader.getTexture(normalTexture).resource;
			normalTex.wrap = Repeat;
			normalTex.mipMap = Nearest;
			var shader = new PhongMaterial(diffuseTex, normalTex, shininess, specularColor, MarbleGame.instance.world.ambient,
				MarbleGame.instance.world.dirLight, MarbleGame.instance.world.dirLightDir, uvScaleFactor);
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture(baseTexture));
		worker.loadFile(normalTexture);
		worker.run();
	}

	public static function createNoiseTileMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, noiseSuffix:String, shininess:Float, specular:Vector,
			uvScale:Float = 1) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture('data/interiors_mbu/${baseTexture}')).resource;
			diffuseTex.wrap = Repeat;
			diffuseTex.mipMap = Nearest;
			var normalTex = ResourceLoader.getTexture('data/shaders/tex/tile_mbu.normal.png').resource;
			normalTex.wrap = Repeat;
			normalTex.mipMap = Nearest;
			var noiseTex = ResourceLoader.getTexture('data/shaders/tex/noise${noiseSuffix}.jpg').resource;
			noiseTex.wrap = Repeat;
			noiseTex.mipMap = Nearest;
			var shader = new NoiseTileMaterial(diffuseTex, normalTex, noiseTex, shininess, specular, MarbleGame.instance.world.ambient,
				MarbleGame.instance.world.dirLight, MarbleGame.instance.world.dirLightDir, uvScale);
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture('data/interiors_mbu/${baseTexture}'));
		worker.loadFile('shaders/tex/noise${noiseSuffix}.jpg');
		worker.loadFile('shaders/tex/tile_mbu.normal.png');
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
			var shader = new NoiseTileMaterial(diffuseTex, normalTex, noiseTex, shininess, specular, MarbleGame.instance.world.ambient,
				MarbleGame.instance.world.dirLight, MarbleGame.instance.world.dirLightDir, uvScale);
			onFinish(shader);
		});
		worker.loadFile(baseTexture);
		worker.loadFile(noiseTexture);
		worker.loadFile(normalMap);
		worker.run();
	}

	public static function createNormalMapMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture('data/interiors_mbu/${baseTexture}')).resource;
			var normalTex = ResourceLoader.getTexture('data/shaders/tex/${normalTexture}').resource;
			normalTex.wrap = Repeat;
			var shader = new NormalMaterial(diffuseTex, normalTex, MarbleGame.instance.world.ambient, MarbleGame.instance.world.dirLight,
				MarbleGame.instance.world.dirLightDir);
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture('data/interiors_mbu/${baseTexture}'));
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

	public static function createPQMaterial(onFinish:hxsl.Shader->Void, baseTexture:String, normalTexture:String, specularTexture:String,
			secondaryFactor:Float = 1) {
		createPQMaterialPaths(onFinish, 'multiplayer/interiors/platinumquest/${baseTexture}', 'multiplayer/interiors/platinumquest/${normalTexture}',
			'multiplayer/interiors/platinumquest/${specularTexture}', secondaryFactor);
	}

	public static function createPQMaterialPaths(onFinish:hxsl.Shader->Void, diffusePath:String, normalPath:String, specularPath:String,
			secondaryFactor:Float = 1) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture('data/${diffusePath}')).resource;
			var normalTex = ResourceLoader.getTexture('data/${normalPath}').resource;
			normalTex.wrap = Repeat;
			var specularTex = ResourceLoader.getTexture('data/${specularPath}').resource;
			specularTex.wrap = Repeat;
			var shader = new PQMaterial(diffuseTex, normalTex, 9.0, specularTex, MarbleGame.instance.world.ambient, MarbleGame.instance.world.dirLight,
				MarbleGame.instance.world.dirLightDir, secondaryFactor);
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture('data/${diffusePath}'));
		worker.loadFile('data/${normalPath}');
		worker.loadFile('data/${specularPath}');
		worker.run();
	}

	public static function createPQMaterialCustom(onFinish:hxsl.Shader->Void, diffusePath:String, normalPath:String, specularPath:String, shininess:Float,
			secondaryFactor:Float = 1) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture(diffusePath)).resource;
			var normalTex = ResourceLoader.getTexture(normalPath).resource;
			normalTex.wrap = Repeat;
			var specularTex = ResourceLoader.getTexture(specularPath).resource;
			specularTex.wrap = Repeat;
			var shader = new PQMaterial(diffuseTex, normalTex, shininess, specularTex, MarbleGame.instance.world.ambient, MarbleGame.instance.world.dirLight,
				MarbleGame.instance.world.dirLightDir, secondaryFactor);
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture(diffusePath));
		worker.loadFile(normalPath);
		worker.loadFile(specularPath);
		worker.run();
	}

	public static function createSkyboxIceMaterial(onFinish:hxsl.Shader->Void, diffusePath:String, normalPath:String, specularPath:String, reflectivity:Float,
			textureScale:Vector) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture('data/${diffusePath}')).resource;
			diffuseTex.wrap = Repeat;
			var normalTex = ResourceLoader.getTexture('data/${normalPath}').resource;
			normalTex.wrap = Repeat;
			var specularTex = ResourceLoader.getTexture('data/${specularPath}').resource;
			specularTex.wrap = Repeat;
			var shader = new shaders.SkyboxIce(diffuseTex, normalTex, specularTex, MarbleGame.instance.world.sky.cubemap, 20.0, reflectivity,
				MarbleGame.instance.world.ambient, MarbleGame.instance.world.dirLight, MarbleGame.instance.world.dirLightDir, textureScale);
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture('data/${diffusePath}'));
		worker.loadFile('data/${normalPath}');
		worker.loadFile('data/${specularPath}');
		worker.run();
	}

	public static function createSkyboxIceMaterialCustuom(onFinish:hxsl.Shader->Void, diffusePath:String, normalPath:String, specularPath:String,
			shininess:Float, reflectivity:Float, textureScale:Vector) {
		var worker = new ResourceLoaderWorker(() -> {
			var diffuseTex = ResourceLoader.getTexture(ResourceLoader.resolveTexture(diffusePath)).resource;
			diffuseTex.wrap = Repeat;
			var normalTex = ResourceLoader.getTexture(normalPath).resource;
			normalTex.wrap = Repeat;
			var specularTex = ResourceLoader.getTexture(specularPath).resource;
			specularTex.wrap = Repeat;
			var shader = new shaders.SkyboxIce(diffuseTex, normalTex, specularTex, MarbleGame.instance.world.sky.cubemap, shininess, reflectivity,
				MarbleGame.instance.world.ambient, MarbleGame.instance.world.dirLight, MarbleGame.instance.world.dirLightDir, textureScale);
			onFinish(shader);
		});
		worker.loadFile(ResourceLoader.resolveTexture(diffusePath));
		worker.loadFile(normalPath);
		worker.loadFile(specularPath);
		worker.run();
	}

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
					createDefaultMaterial(onFinish, materialDef.get("diffuse") ?? "data/shaders/defaultdiffuse.png",
						materialDef.get("normal") ?? "data/shaders/defaultnormal.png",
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 0.0,
						materialDef.exists("specular") ? MisParser.parseVector4(materialDef.get("specular")) : new Vector(),
						materialDef.exists("uvScale") ? MisParser.parseNumber(materialDef.get("uvScale")) : 1.0);
				case "NoiseTileMaterial":
					createNoiseTileMaterialCustom(onFinish, materialDef.get("diffuse") ?? "data/shaders/defaultdiffuse.png",
						materialDef.get("normal") ?? 'data/shaders/tex/tile_mbu.normal.png', materialDef.get("noise") ?? 'data/shaders/tex/noise.jpg',
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 0.0,
						materialDef.exists("specular") ? MisParser.parseVector4(materialDef.get("specular")) : new Vector(),
						materialDef.exists("uvScale") ? MisParser.parseNumber(materialDef.get("uvScale")) : 1.0);
				case "NormalMapMaterial":
					createNormalMapMaterialCustom(onFinish, materialDef.get("diffuse") ?? "data/shaders/defaultdiffuse.png",
						materialDef.get("normal") ?? "data/shaders/defaultnormal.png");
				case "PQMaterial":
					createPQMaterialCustom(onFinish, materialDef.get("diffuse") ?? "data/shaders/defaultdiffuse.png",
						materialDef.get("normal") ?? "data/shaders/defaultnormal.png", materialDef.get("specular") ?? "data/shaders/defaultspec.png",
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 9.0,
						materialDef.exists("secondaryFactor") ? MisParser.parseNumber(materialDef.get("secondaryFactor")) : 1.0);
				case "SkyboxIce":
					createSkyboxIceMaterialCustuom(onFinish, materialDef.get("diffuse") ?? "data/shaders/defaultdiffuse.png",
						materialDef.get("normal") ?? "data/shaders/defaultnormal.png", materialDef.get("specular") ?? "data/shaders/defaultspec.png",
						materialDef.exists("shininess") ? MisParser.parseNumber(materialDef.get("shininess")) : 20.0,
						materialDef.exists("reflectivity") ? MisParser.parseNumber(materialDef.get("reflectivity")) : 0.5,
						materialDef.exists("textureScale") ? MisParser.parseVector3(materialDef.get("textureScale")) : new Vector(1, 1, 1));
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

	public static function loadDif(path:String, itr:InteriorObject, onFinish:Void->Void, ?so:Int = -1) {
		#if (js || android)
		path = StringTools.replace(path, "data/", "");
		#end
		ResourceLoader.load(path).entry.load(() -> {
			var difresource = ResourceLoader.loadInterior(path);
			difresource.acquire();
			var dif = difresource.resource;
			dumbDownDif(dif);
			var geo = so == -1 ? dif.interiors[0] : dif.subObjects[so];
			var triangles = [];
			var textures = [];
			var collider = new CollisionEntity(itr);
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
			var vertexBuckets = new Map<Point3F, Array<VertexBucket>>();
			var edges = [];
			var colliderSurfaces = [];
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

				var materialName = stripTexName(texture).toLowerCase();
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

				for (k in (surface.windingStart + 2)...(surface.windingStart + surface.windingCount)) {
					var p1, p2, p3;
					if ((k - (surface.windingStart + 2)) % 2 == 0) {
						p1 = points[geo.windings[k]];
						p2 = points[geo.windings[k - 1]];
						p3 = points[geo.windings[k - 2]];
					} else {
						p1 = points[geo.windings[k - 2]];
						p2 = points[geo.windings[k - 1]];
						p3 = points[geo.windings[k]];
					}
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
					triangles.push(tri);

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
								normals: []
							};
							buckets.push(bucket);
						}
						bucket.triangleIndices.push(triangles.length - 1);
						bucket.normals.push(normal);
					}
				}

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
						if (tri.p1 == vtex)
							tri.normal1 = avgNormal;
						if (tri.p2 == vtex)
							tri.normal2 = avgNormal;
						if (tri.p3 == vtex)
							tri.normal3 = avgNormal;
					}
				}
			}
			var mats = new Map<String, Array<Array<DifBuilderTriangle>>>();
			for (index => value in triangles) {
				if (mats.exists(value.texture)) {
					var arr = mats[value.texture];
					if (arr[arr.length - 1].length >= Math.floor(65535 / 3)) {
						var newArr = [value];
						arr.push(newArr);
					} else {
						arr[arr.length - 1].push(value);
					}
				} else {
					mats.set(value.texture, [[value]]);
				}
			}
			collider.finalize();
			itr.collider = collider;
			function canFindTex(tex:String) {
				if (["NULL"].contains(tex)) {
					return false;
				}

				tex = Path.withoutExtension(Path.withoutDirectory(tex));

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
			var worker = new ResourceLoaderWorker(() -> {
				var shaderWorker = new ResourceLoaderWorker(() -> {
					difresource.release();
					onFinish();
				});

				var prim = new Polygon();
				var materials = [];

				for (grp => trigroup in mats) {
					for (tris in trigroup) {
						var points = [];
						var normals = [];
						var uvs = [];

						var shiftUVs = true;
						if (canFindTex(grp)) {
							var texture = ResourceLoader.getTextureRealpath(tex(grp)).resource; // ResourceLoader.getTexture(tex(grp), false).resource;
							var exactName = StringTools.replace(texture.name, "data/", "").toLowerCase();
							exactName = exactName.substring(0, exactName.lastIndexOf('.'));
							var matDictName = exactName;
							if (StringTools.startsWith(matDictName, "interiors_mbu"))
								shiftUVs = false;
						}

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
							if (shiftUVs) {
								var uvShiftX = Math.floor(uv1.u);
								var uvShiftY = Math.floor(uv1.v);
								uv1.u -= uvShiftX;
								uv1.v -= uvShiftY;
								uv2.u -= uvShiftX;
								uv2.v -= uvShiftY;
								uv3.u -= uvShiftX;
								uv3.v -= uvShiftY;
							}
							points.push(p3);
							points.push(p2);
							points.push(p1);
							normals.push(n3);
							normals.push(n2);
							normals.push(n1);
							uvs.push(uv3);
							uvs.push(uv2);
							uvs.push(uv1);
						}

						if (prim.vertexCount() + points.length > 65535) {
							prim.endPrimitive();
							var mesh = new MultiMaterial(prim, materials, itr);
							materials = [];
							prim = new Polygon();
						}

						prim.addPoints(points);
						prim.addUVs(uvs);
						prim.addNormals(normals);
						prim.nextMaterial();

						var material:Material;
						var texture:Texture;
						if (canFindTex(grp)) {
							texture = ResourceLoader.getTextureRealpath(tex(grp)).resource; // ResourceLoader.getTexture(tex(grp), false).resource;
							texture.wrap = Wrap.Repeat;
							texture.mipMap = Nearest;
							var exactName = StringTools.replace(texture.name, "data/", "").toLowerCase();
							exactName = exactName.substring(0, exactName.lastIndexOf('.'));
							material = h3d.mat.Material.create(texture);
							var matDictName = exactName;
							if (!PQMaterials.shaderMaterialDict.exists(matDictName)) {
								matDictName = StringTools.replace(exactName, "multiplayer/interiors/mbu", "interiors_mbu");
							}
							if (!PQMaterials.shaderMaterialDict.exists(matDictName)) {
								matDictName = StringTools.replace(exactName, "multiplayer/interiors/custom/mbu", "interiors_mbu");
							}
							if (!PQMaterials.shaderMaterialDict.exists(matDictName)) {
								matDictName = StringTools.replace(exactName, "multiplayer/interiors_mbg/custom/mbu", "interiors_mbu");
							}
							if (!PQMaterials.shaderMaterialDict.exists(matDictName)) {
								matDictName = StringTools.replace(exactName, "interiors_custom/pq", "interiors_pq");
							}
							if (PQMaterials.shaderMaterialDict.exists(matDictName)) {
								var retrievefunc = PQMaterials.shaderMaterialDict[matDictName];
								shaderWorker.addTask(fwd -> {
									retrievefunc(shad -> {
										material.mainPass.removeShader(material.textureShader);
										material.mainPass.addShader(shad);
										var thisprops:Dynamic = material.getDefaultProps();
										thisprops.light = false; // We will calculate our own lighting
										material.props = thisprops;
										material.shadows = false;
										material.receiveShadows = false;
										fwd();
									});
								});
								prim.addTangents();
							} else if (customShaderDict.exists(exactName)) {
								var shaderDef = customShaderDict.get(exactName);
								shaderWorker.addTask(fwd -> {
									if (buildShaderMaterial(shaderDef, (shad) -> {
										material.mainPass.removeShader(material.textureShader);
										material.mainPass.addShader(shad);
										var thisprops:Dynamic = material.getDefaultProps();
										thisprops.light = false; // We will calculate our own lighting
										material.props = thisprops;
										material.shadows = false;
										material.receiveShadows = false;
										fwd();
									})) {
										material.shadows = false;
										material.receiveShadows = false;
									}
								});
							} else {
								var dir = Path.directory(texture.name);
								var base = Path.withoutExtension(Path.withoutDirectory(texture.name));
								var normalCandidate = '${dir}/${base}.normal.png';
								var specCandidate = '${dir}/${base}.spec.png';
								var hasNormal = ResourceLoader.exists(normalCandidate);
								var hasSpec = ResourceLoader.exists(specCandidate);
								if (hasNormal || hasSpec) {
									var diffusePath = StringTools.replace(texture.name, "data/", "");
									var normalPath = StringTools.replace(hasNormal ? normalCandidate : "data/shaders/tex/DefaultNormal.png", "data/", "");
									var specPath = StringTools.replace(hasSpec ? specCandidate : "data/shaders/tex/DefaultSpec.png", "data/", "");
									shaderWorker.addTask(fwd -> {
										DifBuilder.createPQMaterialPaths(shad -> {
											material.mainPass.removeShader(material.textureShader);
											material.mainPass.addShader(shad);
											var thisprops:Dynamic = material.getDefaultProps();
											thisprops.light = false; // We will calculate our own lighting
											material.props = thisprops;
											material.shadows = false;
											material.receiveShadows = false;
											fwd();
										}, diffusePath, normalPath, specPath);
									});
									prim.addTangents();
								} else {
									material.shadows = false;
									material.receiveShadows = false;
								}
							}
						} else {
							Console.warn('Unable to load ${grp} texture for dif ${path}');
							material = Material.create();
							material.shadows = false;
							material.receiveShadows = false;
						}
						// material.mainPass.addShader(new h3d.shader.pbr.PropsValues(1, 0, 0, 1));
						if (Debug.wireFrame)
							material.mainPass.wireframe = true;
						materials.push(material);
					}
				}

				prim.endPrimitive();
				var mesh = new MultiMaterial(prim, materials, itr);

				shaderWorker.run();
			});
			for (f in loadtexs) {
				worker.loadFile(f);
			}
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
