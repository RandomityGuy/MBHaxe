package src;

import net.Uuid;
import h3d.Vector;
import haxe.ds.Option;
import gui.Canvas;
import src.AudioManager;
import hxd.Key;
import src.MarbleGame;
import hxd.Window;
import haxe.DynamicAccess;
#if hl
import sys.io.File;
import sys.FileSystem;
import haxe.io.Path;
#end
import src.ResourceLoader;
import haxe.Json;
import src.Util;
import src.Console;

typedef Score = {
	var name:String;
	var time:Float;
}

typedef OptionsSettings = {
	var screenWidth:Int;
	var screenHeight:Int;
	var isFullScreen:Bool;
	var videoDriver:Int;
	var colorDepth:Int;
	var shadows:Bool;
	var musicVolume:Float;
	var soundVolume:Float;
	var vsync:Bool;
	var fovX:Int;
	var frameRateVis:Bool;
	var oobInsults:Bool;
	var reflectiveMarble:Bool;
	var marbleIndex:Int;
	var marbleCategoryIndex:Int;
	var marbleSkin:String;
	var marbleModel:String;
	var marbleShader:String;
	var cameraDistance:Float;
	var rewindEnabled:Bool;
	var rewindTimescale:Float;
}

typedef ControlsSettings = {
	var forward:Int;
	var backward:Int;
	var left:Int;
	var right:Int;
	var camForward:Int;
	var camBackward:Int;
	var camLeft:Int;
	var camRight:Int;
	var jump:Int;
	var powerup:Int;
	var freelook:Int;
	var alwaysFreeLook:Bool;
	var cameraSensitivity:Float;
	var invertYAxis:Bool;
	var respawn:Int;
	var blast:Int;
	var rewind:Int;
}

typedef TouchSettings = {
	var joystickPos:Array<Float>;
	var joystickSize:Float;
	var jumpButtonPos:Array<Float>;
	var jumpButtonSize:Float;
	var powerupButtonPos:Array<Float>;
	var powerupButtonSize:Float;
	var blastButtonPos:Array<Float>;
	var blastButtonSize:Float;
	var rewindButtonPos:Array<Float>;
	var rewindButtonSize:Float;
	var buttonJoystickMultiplier:Float;
	var hideControls:Bool;
	var cameraSwipeExtent:Float;
	var dynamicJoystick:Bool;
}

typedef GamepadSettings = {
	var moveXAxis:String;
	var moveYAxis:String;
	var cameraXAxis:String;
	var cameraYAxis:String;
	var jump:Array<String>;
	var powerup:Array<String>;
	var cameraSensitivity:Float;
	var invertXAxis:Bool;
	var invertYAxis:Bool;
	var axisDeadzone:Float;
	var respawn:Array<String>;
	var blast:Array<String>;
	var rewind:Array<String>;
}

typedef ServerSettings = {
	var name:String;
	var description:String;
	var maxPlayers:Int;
	var password:String;
	var forceSpectators:Bool;
	var quickRespawn:Bool;
	var competitiveMode:Bool;
	var oldSpawns:Bool;
}

typedef PlayStatistics = {
	var oobs:Int;
	var respawns:Int;
	var totalTime:Float;
}

class Settings {
	public static var highScores:Map<String, Array<Score>> = [];

	public static var easterEggs:Map<String, Float> = [];

	public static var optionsSettings:OptionsSettings = {
		screenWidth: 1280,
		screenHeight: 720,
		isFullScreen: false,
		videoDriver: 0,
		colorDepth: 1,
		shadows: false,
		musicVolume: 0.7,
		soundVolume: 1.0,
		fovX: 90,
		frameRateVis: true,
		oobInsults: true,
		reflectiveMarble: false,
		marbleIndex: 0,
		marbleCategoryIndex: 0,
		marbleSkin: "base",
		marbleModel: "data/shapes/balls/ball-superball.dts",
		marbleShader: "Default",
		cameraDistance: 2.5,
		rewindEnabled: false,
		rewindTimescale: 1.0,
		vsync: #if js true #end
		#if hl
		false
		#end
	};

	public static var controlsSettings:ControlsSettings = {
		forward: Key.W,
		backward: Key.S,
		left: Key.A,
		right: Key.D,
		camForward: Key.UP,
		camBackward: Key.DOWN,
		camLeft: Key.LEFT,
		camRight: Key.RIGHT,
		jump: Key.SPACE,
		powerup: Key.MOUSE_LEFT,
		freelook: Key.MOUSE_RIGHT,
		alwaysFreeLook: false,
		cameraSensitivity: 1.135,
		invertYAxis: false,
		respawn: Key.BACKSPACE,
		blast: Key.E,
		rewind: Key.R,
	};

	public static var touchSettings:TouchSettings = {
		joystickPos: [100, 40],
		joystickSize: 50,
		jumpButtonPos: [440, 320],
		jumpButtonSize: 60,
		powerupButtonPos: [440, 180],
		powerupButtonSize: 60,
		blastButtonPos: [300, 240],
		blastButtonSize: 60,
		rewindButtonPos: [300, 100],
		rewindButtonSize: 60,
		buttonJoystickMultiplier: 2.5,
		hideControls: false,
		cameraSwipeExtent: 10.0,
		dynamicJoystick: false
	}

	public static var gamepadSettings:GamepadSettings = {
		moveXAxis: "analogX",
		moveYAxis: "analogY",
		cameraXAxis: "ranalogX",
		cameraYAxis: "ranalogY",
		jump: ["A", "LT"],
		powerup: ["B", "RT"],
		cameraSensitivity: 1.0,
		invertXAxis: false,
		invertYAxis: false,
		axisDeadzone: 0.15,
		respawn: ["back"],
		blast: ["X", "LB", "RB"],
		rewind: ["Y"],
	}

	public static var playStatistics:PlayStatistics = {
		oobs: 0,
		respawns: 0,
		totalTime: 0,
	}

	public static var serverSettings:ServerSettings = {
		name: "Multiplayer Server",
		password: "",
		maxPlayers: 8,
		description: "My cool server",
		forceSpectators: false,
		quickRespawn: true,
		competitiveMode: false,
		oldSpawns: false
	}

	public static var levelStatistics:Map<String, PlayStatistics> = [];

	public static var highscoreName = "";
	public static var userId = "";

	public static var uiScale = 1.0;

	public static var zoomRatio = 1.0;

	// Safe area insets
	public static var safeAreaLeft = 0.0;
	public static var safeAreaTop = 0.0;
	public static var safeAreaRight = 0.0;
	public static var safeAreaBottom = 0.0;

	static var lastSafeInsetsVersion = -1;

	public static function updateSafeArea(force:Bool = false) {
		#if android
		var version = get_safe_insets_version();
		if (!force && version == lastSafeInsetsVersion)
			return;
		lastSafeInsetsVersion = version;
		var z = zoomRatio > 0 ? zoomRatio : 1.0;
		safeAreaLeft = get_safe_inset_left() / z;
		safeAreaTop = get_safe_inset_top() / z;
		safeAreaRight = get_safe_inset_right() / z;
		safeAreaBottom = get_safe_inset_bottom() / z;
		#end
	}

	public static var isTouch:Option<Bool> = Option.None;

	#if hl
	#if MACOS_BUNDLE
	public static var settingsDir = Path.join([Sys.getEnv("HOME"), "Library", "Application Support", "MBHaxe-MBP"]);
	#elseif IOS_BUNDLE
	public static var settingsDir = Path.join([Sys.getEnv("HOME"), "Documents", "MBHaxe-MBP"]);
	#else
	public static var settingsDir = ".";
	#end
	#end
	#if android
	@:hlNative("Java_org_haxe_HashLinkActivity")
	static function saveAndroid(name:String, data:String) {}
	#end

	#if android
	@:hlNative("Java_org_haxe_HashLinkActivity")
	static function loadAndroid(name:String):hl.Bytes {
		var i = 4;
		return hl.Bytes.fromValue("null", i);
	}

	@:hlNative static function get_storage_path():hl.Bytes {
		return null;
	}

	@:hlNative static function get_safe_inset_left():Int {
		return 0;
	}

	@:hlNative static function get_safe_inset_top():Int {
		return 0;
	}

	@:hlNative static function get_safe_inset_right():Int {
		return 0;
	}

	@:hlNative static function get_safe_inset_bottom():Int {
		return 0;
	}

	@:hlNative static function get_safe_insets_version():Int {
		return 0;
	}

	@:hlNative public static function open_web_url(url:String):Void {}

	@:hlNative public static function export_prefs():Void {}

	@:hlNative public static function start_import_prefs(prefsCb:(b:hl.Bytes) -> Void):Void {}

	@:hlNative public static function call_import_cb():Void {}
	#end

	#if ios
	@:hlNative public static function open_web_url(url:String):Void {}

	@:hlNative public static function export_prefs():Void {}

	@:hlNative public static function start_import_prefs(prefsCb:(b:hl.Bytes) -> Void):Void {}

	@:hlNative public static function call_import_cb():Void {}
	#end

	#if (!android && !ios)
	public static function open_web_url(url:String):Void {}
	#end

	public static function applySettings() {
		#if (hl && !android)
		Window.getInstance().resize(optionsSettings.screenWidth, optionsSettings.screenHeight);
		Window.getInstance().displayMode = optionsSettings.isFullScreen ? FullscreenResize : Windowed;
		#end
		AudioManager.updateVolumes();
		Window.getInstance().vsync = optionsSettings.vsync;

		MarbleGame.canvas.render(MarbleGame.canvas.scene2d);
		save();
	}

	public static function saveScore(mapPath:String, score:Score) {
		if (highScores.exists(mapPath)) {
			var scoreList = highScores.get(mapPath);
			scoreList.push(score);
			scoreList.sort((a, b) -> a.time == b.time ? 0 : (a.time > b.time ? 1 : -1));
		} else {
			highScores.set(mapPath, [score]);
		}
		save();
	}

	public static function getScores(mapPath:String) {
		if (highScores.exists(mapPath)) {
			return highScores.get(mapPath).copy();
		} else {
			return [];
		}
	}

	public static function save() {
		var outputData:Dynamic = {
			options: optionsSettings,
			controls: controlsSettings,
			touch: touchSettings,
			gamepad: gamepadSettings,
			stats: playStatistics,
			server: serverSettings,
			highscoreName: highscoreName,
			userId: userId,
			marbleIndex: optionsSettings.marbleIndex,
			marbleSkin: optionsSettings.marbleSkin,
			marbleModel: optionsSettings.marbleModel,
			marbleCategoryIndex: optionsSettings.marbleCategoryIndex,
			marbleShader: optionsSettings.marbleShader,
		};
		var scoreCount = 0;
		var eggCount = 0;
		var statCount = 0;
		for (key => value in highScores) {
			scoreCount++;
		}
		for (key => value in easterEggs) {
			eggCount++;
		}
		for (key => value in levelStatistics) {
			statCount++;
		}
		#if hl
		if (scoreCount != 0)
			outputData.highScores = highScores;
		else
			outputData.highScores = {};
		if (eggCount != 0) {
			outputData.easterEggs = easterEggs;
		} else {
			outputData.easterEggs = {};
		}
		if (statCount != 0) {
			outputData.levelStatistics = levelStatistics;
		} else {
			outputData.levelStatistics = {};
		}
		#end
		#if js
		var kvps:Array<Dynamic> = [];
		for (key => value in highScores)
			kvps.push([key, value]);
		var jobj = js.lib.Object.fromEntries(kvps);
		outputData.highScores = jobj;
		kvps = [];
		for (key => value in easterEggs)
			kvps.push([key, value]);
		jobj = js.lib.Object.fromEntries(kvps);
		outputData.easterEggs = jobj;
		kvps = [];
		for (key => value in levelStatistics)
			kvps.push([key, value]);
		jobj = js.lib.Object.fromEntries(kvps);
		outputData.levelStatistics = jobj;
		#end
		var json = Json.stringify(outputData);
		#if (hl && !android)
		if (!FileSystem.exists(settingsDir)) {
			FileSystem.createDirectory(settingsDir);
		}
		File.saveContent(Path.join([settingsDir, "settings.json"]), json);
		#end
		#if android
		saveAndroid('settings', json);
		#end
		#if js
		var localStorage = js.Browser.getLocalStorage();
		if (localStorage != null) {
			localStorage.setItem("MBHaxeSettings", json);
		}
		#end
	}

	public static function load() {
		Console.log("Loading settings");
		var settingsExists = false;
		#if (hl && !android)
		settingsExists = FileSystem.exists(Path.join([settingsDir, "settings.json"]));
		#end
		#if android
		settingsDir = @:privateAccess String.fromUTF8(get_storage_path());
		trace('Storage path is ${settingsDir}');
		#end
		#if js
		var localStorage = js.Browser.getLocalStorage();
		if (localStorage != null) {
			settingsExists = localStorage.getItem("MBHaxeSettings") != null;
		}
		#end
		#if android
		settingsExists = true;
		var rawJson = @:privateAccess String.fromUTF8(loadAndroid('settings'));
		if (rawJson == null || rawJson == "")
			settingsExists = false;
		#end

		if (settingsExists) {
			#if (hl && !android)
			var json = Json.parse(File.getContent(Path.join([settingsDir, "settings.json"])));
			#end
			#if android
			var json = Json.parse(rawJson);
			#end
			#if js
			var json = Json.parse(localStorage.getItem("MBHaxeSettings"));
			#end
			var highScoreData:DynamicAccess<Array<Score>> = json.highScores;
			for (key => value in highScoreData) {
				highScores.set(key, value);
			}
			var easterEggData:DynamicAccess<Float> = json.easterEggs;
			if (easterEggData != null) {
				for (key => value in easterEggData) {
					easterEggs.set(key, value);
				}
			}
			optionsSettings = json.options;
			if (optionsSettings.fovX == 0 #if js || optionsSettings.fovX == null #end)
				optionsSettings.fovX = 90;
			if (optionsSettings.rewindEnabled == false #if js || optionsSettings.rewindEnabled == null #end)
				optionsSettings.rewindEnabled = false;
			controlsSettings = json.controls;
			if (json.touch != null) {
				touchSettings = json.touch;
			}
			if (controlsSettings.rewind == 0) {
				controlsSettings.rewind = Key.R;
			}
			if (touchSettings.blastButtonPos == null) {
				touchSettings.blastButtonPos = [300, 240];
				touchSettings.blastButtonSize = 60;
			}
			if (touchSettings.rewindButtonPos == null) {
				touchSettings.rewindButtonPos = [300, 100];
				touchSettings.rewindButtonSize = 60;
			}
			#if js
			if (touchSettings.hideControls == null) {
				touchSettings.hideControls = false;
			}
			if (touchSettings.cameraSwipeExtent == null) {
				touchSettings.cameraSwipeExtent = 10.0;
			}
			if (touchSettings.dynamicJoystick == null) {
				touchSettings.dynamicJoystick = false;
			}
			#end
			if (touchSettings.cameraSwipeExtent == 0) {
				touchSettings.cameraSwipeExtent = 10.0;
			}
			if (json.gamepad != null) {
				gamepadSettings = json.gamepad;
			}
			if (gamepadSettings.rewind == null) {
				gamepadSettings.rewind = ["Y"];
			}
			if (optionsSettings.rewindTimescale == 0)
				optionsSettings.rewindTimescale = 1;
			if (json.stats != null) {
				playStatistics = json.stats;
			}
			if (json.levelStatistics != null) {
				var levelStatData:DynamicAccess<PlayStatistics> = json.levelStatistics;
				for (key => value in levelStatData) {
					levelStatistics.set(key, value);
				}
			}
			if (json.server != null) {
				serverSettings = json.server;
			}
			#if js
			if (serverSettings.oldSpawns == null) {
				serverSettings.oldSpawns = false;
			}
			if (optionsSettings.marbleIndex == null) {
				optionsSettings.marbleIndex = 0;
				optionsSettings.marbleSkin = "base";
				optionsSettings.marbleModel = "data/shapes/balls/ball-superball.dts";
			}
			if (optionsSettings.marbleCategoryIndex == null) {
				optionsSettings.marbleCategoryIndex = 0;
			}
			if (optionsSettings.marbleShader == null) {
				optionsSettings.marbleShader = "Default";
			}
			if (controlsSettings.blast == null) {
				controlsSettings.blast = Key.E;
			}
			if (controlsSettings.rewind == null) {
				controlsSettings.rewind = Key.R;
			}
			if (optionsSettings.rewindEnabled == null) {
				optionsSettings.rewindEnabled = false;
			}
			#end
			highscoreName = json.highscoreName;
			if (highscoreName == null) {
				highscoreName = "";
			}
			userId = json.userId;
			if (userId == null || userId == "") {
				userId = Uuid.v4();
			}
		} else {
			Console.warn("Settings file does not exist");
			save();
		}
		#if hl
		Window.getInstance().vsync = optionsSettings.vsync;
		#end
	}

	public static function init() {
		load();
		#if hl
		var wnd = Window.getInstance();
		// var zoomRatio = Window.getInstance().windowToPixelRatio;
		// Window.getInstance().resize(Window.getInstance().width, Window.getInstance().height);
		// Window.getInstance().resize(optionsSettings.screenWidth, optionsSettings.screenHeight);
		// Window.getInstance().displayMode = optionsSettings.isFullScreen ? FullscreenResize : Windowed;
		var zoomRatio = Math.min(Window.getInstance().height, Window.getInstance().width) / 700;
		Settings.zoomRatio = zoomRatio;
		updateSafeArea(true);
		#if hl
		Settings.optionsSettings.screenWidth = cast wnd.width;
		Settings.optionsSettings.screenHeight = cast wnd.height;
		#end
		#if ios
		Settings.optionsSettings.screenWidth = Std.int(Window.getInstance().width / Settings.zoomRatio);
		Settings.optionsSettings.screenHeight = Std.int(Window.getInstance().height / Settings.zoomRatio);
		#end
		trace("Window resized to "
			+ Settings.optionsSettings.screenWidth
			+ "x"
			+ Settings.optionsSettings.screenHeight
			+ " (Zoom "
			+ zoomRatio
			+ ")");

		// MarbleGame.canvas.scene2d.scaleMode = Zoom(zoomRatio);
		#end
		#if js
		Window.getInstance().propagateKeyEvents = true;
		#end
		// @:privateAccess Window.getInstance().window.center();
		Window.getInstance().addResizeEvent(() -> {
			var wnd = Window.getInstance();
			var zoomRatio = Window.getInstance().windowToPixelRatio;
			#if js
			var zoomRatio = (Util.isTouchDevice() && !Util.isTablet()) ? js.Browser.window.screen.height * js.Browser.window.devicePixelRatio / 768 : js.Browser.window.devicePixelRatio; // 768 / js.Browser.window.innerHeight; // js.Browser.window.innerHeight * js.Browser.window.devicePixelRatio / 768;
			if (Util.isIPhone())
				zoomRatio = 2;
			if (Util.isIPhone() && js.Browser.window.devicePixelRatio == 2)
				zoomRatio = 1.0;
			Settings.zoomRatio = zoomRatio;
			#end
			#if (android || ios)
			var zoomRatio = Window.getInstance().height / 700;
			Settings.zoomRatio = zoomRatio;
			#if android
			updateSafeArea(true);
			#end
			#end
			#if ios
			Settings.optionsSettings.screenWidth = Std.int(wnd.width / zoomRatio);
			Settings.optionsSettings.screenHeight = Std.int(wnd.height / zoomRatio);
			#end
			#if (hl && !ios)
			Settings.optionsSettings.screenWidth = cast wnd.width;
			Settings.optionsSettings.screenHeight = cast wnd.height;
			#end
			#if js
			Settings.optionsSettings.screenWidth = cast Math.max(js.Browser.window.screen.width,
				js.Browser.window.screen.height); // 1024; // cast(js.Browser.window.innerWidth / js.Browser.window.innerHeight) * 768; // cast js.Browser.window.innerWidth * js.Browser.window.devicePixelRatio * 0.5;
			Settings.optionsSettings.screenHeight = cast Math.min(js.Browser.window.screen.width,
				js.Browser.window.screen.height); // 768; // cast js.Browser.window.innerHeight * js.Browser.window.devicePixelRatio * 0.5;

			var canvasElement = js.Browser.document.getElementById("webgl");
			canvasElement.style.width = "100%";
			canvasElement.style.height = "100%";
			#end

			Console.log("Window resized to " + Settings.optionsSettings.screenWidth + "x" + Settings.optionsSettings.screenHeight + " (Zoom " + zoomRatio +
				")");

			MarbleGame.canvas.scene2d.scaleMode = Zoom(zoomRatio);

			if (MarbleGame.instance.world != null) {
				MarbleGame.instance.world.scene.camera.setFovX(Settings.optionsSettings.fovX,
					Settings.optionsSettings.screenWidth / Settings.optionsSettings.screenHeight);
			}

			MarbleGame.canvas.render(MarbleGame.canvas.scene2d);
		});
	}
}
