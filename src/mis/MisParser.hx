package mis;

import src.ParticleSystem.ParticleEmitterOptions;
import src.DifBuilder;
import Macros.MisParserMacros;
import haxe.Exception;
import mis.MissionElement.MissionElementPathedInterior;
import mis.MissionElement.MissionElementPath;
import mis.MissionElement.MissionElementSimGroup;
import mis.MissionElement.MissionElementBase;
import mis.MissionElement.MissionElementParticleEmitterNode;
import mis.MissionElement.MissionElementTSStatic;
import mis.MissionElement.MissionElementMessageVector;
import mis.MissionElement.MissionElementAudioProfile;
import mis.MissionElement.MissionElementTrigger;
import mis.MissionElement.MissionElementMarker;
import mis.MissionElement.MissionElementItem;
import mis.MissionElement.MissionElementStaticShape;
import mis.MissionElement.MissionElementInteriorInstance;
import mis.MissionElement.MissionElementSun;
import mis.MissionElement.MissionElementSky;
import mis.MissionElement.MissionElementMissionArea;
import mis.MissionElement.MissionElementType;
import mis.MissionElement.MissionElementScriptObject;
import src.Util;
import h3d.Vector;
import h3d.Quat;
import src.Console;

final elementHeadRegEx = ~/new\s+(\w+)\((.*?)\)\s*{/g;
final blockCommentRegEx = ~/\/\*(.|\n)*?\*\//g;
final lineCommentRegEx = ~/\/\/.*/g;
final assignmentRegEx = ~/(\$(?:\w|\d)+)\s*=\s*(.+?);/g;
final marbleAttributesRegEx = ~/setMarbleAttributes\("(\w+)",\s*(.+?)\);/g;
final activatePackageRegEx = ~/activatePackage\((.+?)\);/g;
final materialPropertyRegEx = ~/new MaterialProperty *\( *(.+?) *\)\s*{\s*((?:\w+ *= *-?(\d|\.)+;\s*)*)}/gi;
final addMaterialMappingRegEx = ~/addMaterialMapping *\( *"(.+?)" *, *(.+?) *\)/gi;
final customMaterialRegEx = ~/@pqmaterial (\w+) ((?:\S+:(?:\S| )+)\s*)*/gi;
final customFrictionRegEx = ~/@physmaterial (\w+) ((?:\S+:(?:\S| )+)\s*)*/gi;
final customParticleRegEx = ~/@particle (\w+) ((?:\S+:(?:\S| )+)\s*)*/gi;
final attributePragmaFieldRegEx = ~/(\w+):(?:"([^"]*)"|(\S+))/gi;

class MisParser {
	var text:String;
	var index = 0;
	var currentElementId = 0;
	var variables:Map<String, String> = ["$usermods" => '""'];

	public function new(text:String) {
		this.text = text;
	}

	public function parse() {
		var objectWriteBeginIndex = this.text.indexOf("//--- OBJECT WRITE BEGIN ---");
		var objectWriteEndIndex = this.text.lastIndexOf("//--- OBJECT WRITE END ---");

		var outsideText = this.text.substring(0, objectWriteBeginIndex) + this.text.substring(objectWriteEndIndex);

		// Find all specified variables

		var startText = outsideText;

		while (assignmentRegEx.match(startText)) {
			if (!this.variables.exists(assignmentRegEx.matched(1)))
				this.variables.set(assignmentRegEx.matched(1), assignmentRegEx.matched(2));
			startText = assignmentRegEx.matchedRight();
		}

		var marbleAttributes = new Map();

		startText = outsideText;

		while (marbleAttributesRegEx.match(startText)) {
			marbleAttributes.set(marbleAttributesRegEx.matched(1).toLowerCase(), this.resolveExpression(marbleAttributesRegEx.matched(2)));
			startText = marbleAttributesRegEx.matchedRight();
		}

		var activatedPackages = [];
		startText = outsideText;

		var customMaterials = new Map<String, {
			friction:Float,
			restitution:Float,
			?force:Float
		}>();

		while (materialPropertyRegEx.match(startText)) {
			var materialName = materialPropertyRegEx.matched(1);
			var subs = materialPropertyRegEx.matched(2);

			var kvps = new Map<String, Float>();
			var splits = subs.split(';').map(spl -> StringTools.trim(spl).toLowerCase());
			for (prop in splits) {
				var kv = prop.split('=').map(spl -> StringTools.trim(spl).toLowerCase());
				kvps.set(kv[0], Std.parseFloat(kv[1]));
			}

			var material = {
				friction: kvps.get("friction") ?? 1.0,
				restitution: kvps.get("restitution") ?? 1.0,
				force: kvps.get("force") ?? 0.0
			};
			customMaterials.set(materialName, material);

			startText = materialPropertyRegEx.matchedRight();
		}

		startText = outsideText;

		var materialMappings = new Map<String, {
			friction:Float,
			restitution:Float,
			?force:Float
		}>();
		while (addMaterialMappingRegEx.match(startText)) {
			var mmap = addMaterialMappingRegEx.matched(2);
			if (customMaterials.exists(mmap))
				materialMappings.set(addMaterialMappingRegEx.matched(1).toLowerCase(), customMaterials.get(mmap));
			startText = addMaterialMappingRegEx.matchedRight();
		}

		var customFrictions = parseAttributePragmas(customFrictionRegEx, outsideText);
		for (materialName => materialProps in customFrictions) {
			var friction = materialProps.get("friction") != null ? MisParser.parseNumber(materialProps.get("friction")) : 1.0;
			var restitution = materialProps.get("restitution") != null ? MisParser.parseNumber(materialProps.get("restitution")) : 1.0;
			var force = materialProps.get("force") != null ? MisParser.parseNumber(materialProps.get("force")) : 0.0;
			materialMappings.set(materialName.toLowerCase(), {friction: friction, restitution: restitution, force: force});
		}

		DifBuilder.setCustomMaterialDefinitions(materialMappings);

		var customShaders = parseAttributePragmas(customMaterialRegEx, outsideText);
		DifBuilder.setCustomShaderDefinitions(customShaders);

		var customParticles = parseAttributePragmas(customParticleRegEx, outsideText);
		var customParticleOptions = new Map<String, ParticleEmitterOptions>();
		for (datablockName => particleProps in customParticles) {
			var particleOptions:ParticleEmitterOptions = {
				ejectionPeriod: particleProps.exists("ejectionperiod") ? MisParser.parseNumber(particleProps.get("ejectionperiod")) : 100,
				periodVariance: particleProps.exists("periodvariance") ? MisParser.parseNumber(particleProps.get("periodvariance")) : 0,
				ambientVelocity: new Vector(0),
				ejectionVelocity: particleProps.exists("ejectionvelocity") ? MisParser.parseNumber(particleProps.get("ejectionvelocity")) : 2,
				velocityVariance: particleProps.exists("velocityvariance") ? MisParser.parseNumber(particleProps.get("velocityvariance")) : 1,
				emitterLifetime: particleProps.exists("emitterlifetime") ? MisParser.parseNumber(particleProps.get("emitterlifetime")) : 1e8,
				inheritedVelFactor: particleProps.exists("inheritedvelfactor") ? MisParser.parseNumber(particleProps.get("inheritedvelfactor")) : 0,
				thetaMin: particleProps.exists("thetamin") ? MisParser.parseNumber(particleProps.get("thetamin")) : 0,
				thetaMax: particleProps.exists("thetamax") ? MisParser.parseNumber(particleProps.get("thetamax")) : 90,
				phiReferenceVel: particleProps.exists("phireferencevel") ? MisParser.parseNumber(particleProps.get("phireferencevel")) : 0,
				phiVariance: particleProps.exists("phivariance") ? MisParser.parseNumber(particleProps.get("phivariance")) : 360,
				ejectionOffset: particleProps.exists("ejectionoffset") ? MisParser.parseNumber(particleProps.get("ejectionoffset")) : 0,
				particleOptions: {
					texture: particleProps.exists("texture") ? particleProps.get("texture") : "particles/smoke.png",
					blending: particleProps.exists("blending") ? (MisParser.parseBoolean("useinvalpha") ? Alpha : Add) : Add,
					spinSpeed: particleProps.exists("spinspeed") ? MisParser.parseNumber(particleProps.get("spinspeed")) : 0,
					spinRandomMin: particleProps.exists("spinrandommin") ? MisParser.parseNumber(particleProps.get("spinrandommin")) : 0,
					spinRandomMax: particleProps.exists("spinrandommax") ? MisParser.parseNumber(particleProps.get("spinrandommax")) : 0,
					lifetime: particleProps.exists("lifetime") ? MisParser.parseNumber(particleProps.get("lifetime")) : 1000,
					lifetimeVariance: particleProps.exists("lifetimevariance") ? MisParser.parseNumber(particleProps.get("lifetimevariance")) : 0,
					dragCoefficient: particleProps.exists("dragcoefficient") ? MisParser.parseNumber(particleProps.get("dragcoefficient")) : 0,
					constantAcceleration: particleProps.exists("constantacceleration") ? MisParser.parseNumber(particleProps.get("constantacceleration")) : 0,
					gravityCoefficient: particleProps.exists("gravitycoefficient") ? MisParser.parseNumber(particleProps.get("gravitycoefficient")) : 0,
					windCoefficient: particleProps.exists("windcoefficient") ? MisParser.parseNumber(particleProps.get("windcoefficient")) : 1.0,
					colors: particleProps.exists("colors") ? particleProps.get("colors").split(",").map(x -> MisParser.parseVector4(x)) : [
						new Vector(1, 1, 1, 1),
						new Vector(1, 1, 1, 1),
						new Vector(1, 1, 1, 1),
						new Vector(1, 1, 1, 1)
					],
					sizes: particleProps.exists("sizes") ? MisParser.parseNumberList(particleProps.get("sizes")) : [1, 1, 1, 1],
					times: particleProps.exists("times") ? MisParser.parseNumberList(particleProps.get("times")) : [0, 1, 2, 2]
				}
			}
			customParticleOptions.set(datablockName, particleOptions);
		}

		while (activatePackageRegEx.match(startText)) {
			activatedPackages.push(this.resolveExpression(activatePackageRegEx.matched(1)).toLowerCase());
			startText = activatePackageRegEx.matchedRight();
		}

		if (objectWriteBeginIndex != -1 && objectWriteEndIndex != -1) {
			this.text = this.text.substring(objectWriteBeginIndex, objectWriteEndIndex);
		}

		var currentIndex = 0;
		while (true) {
			// blockCommentRegEx.lastIndex = currentIndex;
			// lineCommentRegEx.lastIndex = currentIndex;

			var blockMatch = blockCommentRegEx.matchSub(this.text, currentIndex);
			var lineMatch = lineCommentRegEx.matchSub(this.text, currentIndex);

			// The detected "comment" might be inside a string literal, in which case we ignore it 'cause it ain't no comment.
			if (blockMatch && Util.indexIsInStringLiteral(this.text, blockCommentRegEx.matchedPos().pos))
				blockMatch = false;
			if (lineMatch && Util.indexIsInStringLiteral(this.text, lineCommentRegEx.matchedPos().pos))
				lineMatch = false;

			if (!blockMatch && !lineMatch)
				break;
			else if (!lineMatch || (blockMatch && lineMatch && blockCommentRegEx.matchedPos().pos < lineCommentRegEx.matchedPos().pos)) {
				this.text = this.text.substring(0, blockCommentRegEx.matchedPos().pos)
					+ this.text.substring(blockCommentRegEx.matchedPos().pos + blockCommentRegEx.matchedPos().len);
				currentIndex = blockCommentRegEx.matchedPos().pos + blockCommentRegEx.matchedPos().len;
			} else {
				this.text = this.text.substring(0, lineCommentRegEx.matchedPos().pos)
					+ this.text.substring(lineCommentRegEx.matchedPos().pos + lineCommentRegEx.matchedPos().len);
				currentIndex = lineCommentRegEx.matchedPos().pos + lineCommentRegEx.matchedPos().len;
			}
		}

		var indexOfMissionGroup = this.text.indexOf('new SimGroup(MissionGroup)');
		if (indexOfMissionGroup != -1)
			this.index = indexOfMissionGroup;

		var elements = [];
		while (this.hasNextElement()) {
			var element = this.readElement();
			if (element == null)
				continue;
			elements.push(element);
		}

		if (elements.length != 1) {
			// We expect there to be only one outer element; the MissionGroup SimGroup.
			throw new Exception("Mission file doesn't have exactly 1 outer element!");
		}

		var mf = new MisFile();
		mf.root = cast elements[0];
		mf.marbleAttributes = marbleAttributes;
		mf.activatedPackages = activatedPackages;
		mf.customParticles = customParticleOptions;
		return mf;
	}

	public function parseMissionInfo() {
		var missionInfoIndex = this.text.indexOf("new ScriptObject(MissionInfo)");
		this.index = missionInfoIndex;
		var mInfo:MissionElementScriptObject = cast readElement();
		return mInfo;
	}

	function readElement() {
		// Get information about the head
		// elementHeadRegEx.lastIndex = this.index;
		var head = elementHeadRegEx.match(this.text.substring(this.index));
		this.index += elementHeadRegEx.matchedPos().pos + elementHeadRegEx.matchedPos().len;
		var type = elementHeadRegEx.matched(1);
		var name = elementHeadRegEx.matched(2);
		var element:MissionElementBase = null;
		switch (type) {
			case "SimGroup":
				element = this.readSimGroup(name);
			case "ScriptObject":
				MisParserMacros.parseObject(name, MissionElementScriptObject, MissionElementType.ScriptObject);
			case "MissionArea":
				MisParserMacros.parseObject(name, MissionElementMissionArea, MissionElementType.MissionArea);
			case "Sky":
				MisParserMacros.parseObject(name, MissionElementSky, MissionElementType.Sky);
			case "Sun":
				MisParserMacros.parseObject(name, MissionElementSun, MissionElementType.Sun);
			case "InteriorInstance":
				MisParserMacros.parseObject(name, MissionElementInteriorInstance, MissionElementType.InteriorInstance);
			case "StaticShape":
				MisParserMacros.parseObject(name, MissionElementStaticShape, MissionElementType.StaticShape);
			case "Item":
				MisParserMacros.parseObject(name, MissionElementItem, MissionElementType.Item);
			case "Path":
				element = this.readPath(name);
			case "Marker":
				MisParserMacros.parseObject(name, MissionElementMarker, MissionElementType.Marker);
			case "PathedInterior":
				MisParserMacros.parseObject(name, MissionElementPathedInterior, MissionElementType.PathedInterior);
			case "Trigger":
				MisParserMacros.parseObject(name, MissionElementTrigger, MissionElementType.Trigger);
			case "AudioProfile":
				MisParserMacros.parseObject(name, MissionElementAudioProfile, MissionElementType.AudioProfile);
			case "MessageVector":
				MisParserMacros.parseObject(name, MissionElementMessageVector, MissionElementType.MessageVector);
			case "TSStatic":
				MisParserMacros.parseObject(name, MissionElementTSStatic, MissionElementType.TSStatic);
			case "ParticleEmitterNode":
				MisParserMacros.parseObject(name, MissionElementParticleEmitterNode, MissionElementType.ParticleEmitterNode);
			default:
				Console.warn("Unknown element type! " + type);
				// Still advance the index
				var endingBraceIndex = Util.indexOfIgnoreStringLiterals(this.text, '};', this.index);
				if (endingBraceIndex == -1)
					endingBraceIndex = this.text.length;
				this.index = endingBraceIndex + 2;
		}
		if (element != null)
			element._id = this.currentElementId++;
		return element;
	}

	function hasNextElement() {
		if (!elementHeadRegEx.matchSub(this.text, Std.int(Math.min(this.text.length - 1, this.index))))
			return false;
		if (Util.indexOfIgnoreStringLiterals(this.text.substring(this.index, elementHeadRegEx.matchedPos().pos), '}') != -1)
			return false;
		return true;
	}

	function readSimGroup(name:String) {
		var elements = [];
		// Read in all elements
		while (this.hasNextElement()) {
			var element = this.readElement();
			if (element == null)
				continue;
			elements.push(element);
		}

		var endingBraceIndex = Util.indexOfIgnoreStringLiterals(this.text, '};', this.index);
		if (endingBraceIndex == -1)
			endingBraceIndex = this.text.length;
		this.index = endingBraceIndex + 2;

		var sg = new MissionElementSimGroup();
		sg._name = name;
		sg._type = MissionElementType.SimGroup;
		sg.elements = elements;
		return sg;
	}

	function readValues() {
		// Values are either strings or string arrays.
		var obj:Map<String, Array<String>> = new Map();
		var textSub = this.text.substr(this.index);
		var endingBraceIndex = Util.indexOfIgnoreStringLiterals(this.text, '};', this.index);
		if (endingBraceIndex == -1)
			endingBraceIndex = this.text.length;
		var section = StringTools.trim(this.text.substring(this.index, endingBraceIndex));
		var statements = Util.splitIgnoreStringLiterals(section, ';').map(x -> StringTools.trim(x)); // Get a list of all statements
		for (statement in statements) {
			if (statement == null || statement == "")
				continue;
			var splitIndex = statement.indexOf('=');
			if (splitIndex == -1)
				continue;
			var parts = [statement.substring(0, splitIndex), statement.substring(splitIndex + 1)].map((part) -> StringTools.trim(part));
			if (parts.length != 2)
				continue;
			var key = parts[0];
			key = key.toLowerCase(); // TorqueScript is case-insensitive here
			if (StringTools.endsWith(key, ']')) {
				// The key is specifying array data, so handle that case.
				var openingIndex = key.indexOf('[');
				var arrayName = key.substring(0, openingIndex);
				var array:Array<String>;
				var indexToken = key.substring(openingIndex + 1, key.indexOf("]"));
				if (obj.exists(arrayName))
					array = obj.get(arrayName);
				else {
					array = [];
					obj.set(arrayName, array);
				} // Create a new array or use the existing one
				if (~/[0-9]+/.match(indexToken)) {
					var index = Std.parseInt(indexToken);
					array[index] = this.resolveExpression(parts[1]);
				} else {
					// Not a numeric indexer
					indexToken = StringTools.trim(StringTools.replace(indexToken, "\"", ""));
					obj.set(arrayName + indexToken, [this.resolveExpression(parts[1])]);
				}
			} else {
				obj.set(key, [this.resolveExpression(parts[1])]);
			}
		}
		this.index = endingBraceIndex + 2;
		return obj;
	}

	function copyFields(obj:Dynamic) {
		var values = this.readValues();
		var objfields = Type.getInstanceFields(Type.getClass(obj));

		for (key => value in values) {
			if (value.length > 1) {
				for (i in 0...value.length) {
					var fname = '${key}${i}';
					if (objfields.contains(fname))
						Reflect.setField(obj, fname, value[i]);
				}
			} else {
				if (key == "static")
					key = "isStatic";
				if (objfields.contains(key))
					Reflect.setField(obj, key, value[0]);
			}
		}

		Reflect.setField(obj, "fields", values);
	}

	function readPath(name:String) {
		var sg:MissionElementSimGroup = cast this.readSimGroup(name);
		var allMarkers = true;
		// Verify if they are all markers
		for (e in sg.elements) {
			if (e._type != MissionElementType.Marker) {
				allMarkers = false;
				break;
			}
		}
		if (allMarkers) {
			var obj = new MissionElementPath();
			obj._type = MissionElementType.Path;
			obj._name = name;
			obj.markers = sg.elements.map(x -> cast x);
			obj.markers.sort((a, b) -> cast MisParser.parseNumber(a.seqnum) - MisParser.parseNumber(b.seqnum));

			return obj;
		} else {
			var obj = new MissionElementPath();
			obj._type = MissionElementType.Path;
			obj._name = name;
			obj.markers = sg.elements.filter(x -> x._type == MissionElementType.Marker).map(x -> cast x);
			obj.markers.sort((a, b) -> cast MisParser.parseNumber(a.seqnum) - MisParser.parseNumber(b.seqnum));
			return obj;
		}
	}

	function parseAttributePragmas(regex:EReg, text:String):Map<String, Map<String, String>> {
		var mats = new Map<String, Map<String, String>>();
		while (regex.match(text)) {
			var materialName = regex.matched(1);
			var materialFields = regex.matched(2);

			var matObj = new Map<String, String>();

			// Split the fields
			while (attributePragmaFieldRegEx.match(materialFields)) {
				var fieldName = attributePragmaFieldRegEx.matched(1);
				var fieldValue = attributePragmaFieldRegEx.matched(2) ?? attributePragmaFieldRegEx.matched(3);
				matObj.set(fieldName, fieldValue);
				materialFields = attributePragmaFieldRegEx.matchedRight();
			}

			mats.set(materialName, matObj);

			text = regex.matchedRight();
		}
		return mats;
	}

	static final knownEngineConstants:Map<String, Int> = [
		"$radar::flags::none" => 0,
		"$radar::flags::gems" => 1,
		"$radar::flags::timetravels" => 2,
		"$radar::flags::endpad" => 4,
		"$radar::flags::checkpoints" => 8,
		"$radar::flags::cannons" => 16,
		"$radar::flags::powerups" => 32,
	];

	function resolveExpression(expr:String):String {
		var pos = 0;

		// do simple known engine constants first
		var lower = StringTools.trim(expr).toLowerCase();
		if (knownEngineConstants.exists(lower))
			return '${knownEngineConstants.get(lower)}';

		inline function atEnd()
			return pos >= expr.length;

		function skipWhitespace() {
			while (!atEnd() && StringTools.isSpace(expr, pos))
				pos++;
		}

		// Peeks the next non-whitespace character without consuming it, or "" at end of input.
		function peek():String {
			skipWhitespace();
			return atEnd() ? "" : expr.charAt(pos);
		}

		function toNumber(s:String):Float {
			var lower = StringTools.trim(s).toLowerCase();
			if (knownEngineConstants.exists(lower))
				return knownEngineConstants.get(lower);
			var f = Std.parseFloat(s);
			return Math.isNaN(f) ? 0 : f;
		}

		function numToString(f:Float):String
			return f == Std.int(f) ? Std.string(Std.int(f)) : Std.string(f);

		function isBarewordChar(c:String):Bool
			return c != "" && !StringTools.isSpace(c, 0) && c != "(" && c != ")" && c != '"' && c != "+" && c != "-" && c != "*" && c != "/" && c != "@"
				&& c != "|";

		var parseOr:Void->String = null;

		function parsePrimary():String {
			var c = peek();
			if (c == "(") {
				pos++;
				var value = parseOr();
				if (peek() == ")")
					pos++;
				return value;
			}
			if (c == '"') {
				var start = pos;
				pos++;
				while (!atEnd() && !(expr.charAt(pos) == '"' && expr.charAt(pos - 1) != '\\'))
					pos++;
				var str = expr.substring(start + 1, pos);
				if (!atEnd())
					pos++; // Consume the closing quote.
				return Util.unescape(str);
			}
			if (c == "$") {
				var start = pos;
				pos++;
				while (!atEnd() && isBarewordChar(expr.charAt(pos)))
					pos++;
				var name = expr.substring(start, pos);
				// Only substitute if it's an actual mission variable - otherwise leave it as the
				return this.variables[name] != null ? this.resolveExpression(this.variables[name]) : name;
			}
			var start = pos;
			while (!atEnd() && isBarewordChar(expr.charAt(pos)))
				pos++;
			return expr.substring(start, pos);
		}

		function parseUnary():String {
			if (peek() == "-") {
				pos++;
				return numToString(-toNumber(parseUnary()));
			}
			return parsePrimary();
		}

		function parseMul():String {
			var left = parseUnary();
			while (peek() == "*" || peek() == "/") {
				var op = expr.charAt(pos);
				pos++;
				var right = toNumber(parseUnary());
				var l = toNumber(left);
				left = numToString(op == "*" ? l * right : (right == 0 ? 0 : l / right));
			}
			return left;
		}

		function parseAdd():String {
			var left = parseMul();
			while (peek() == "+" || peek() == "-") {
				var op = expr.charAt(pos);
				pos++;
				var right = toNumber(parseMul());
				var l = toNumber(left);
				left = numToString(op == "+" ? l + right : l - right);
			}
			return left;
		}

		function parseConcat():String {
			var left = parseAdd();
			while (peek() == "@") {
				pos++;
				left += parseAdd();
			}
			return left;
		}

		parseOr = function():String {
			var left = parseConcat();
			if (peek() != "|")
				return left;
			var result = Std.int(toNumber(left));
			while (peek() == "|") {
				pos++;
				result |= Std.int(toNumber(parseConcat()));
			}
			return Std.string(result);
		};

		return parseOr();
	}

	/** Parses a 4-component vector from a string of four numbers. */
	public static function parseVector3(string:String) {
		if (string == null)
			return new Vector();
		var parts = string.split(' ').map((part) -> Std.parseFloat(part));

		if (parts.length < 3)
			return new Vector();
		if (parts.filter(x -> !Math.isFinite(x)).length != 0)
			return new Vector();
		return new Vector(parts[0], parts[1], parts[2]);
	}

	/** Parses a 4-component vector from a string of four numbers. */
	public static function parseVector4(string:String) {
		if (string == null)
			return new Vector();
		var parts = string.split(' ').map((part) -> Std.parseFloat(part));

		if (parts.length < 4)
			return new Vector();
		if (parts.filter(x -> !Math.isFinite(x)).length != 0)
			return new Vector();
		return new Vector(parts[0], parts[1], parts[2], parts[3]);
	}

	/** Returns a quaternion based on a rotation specified from 4 numbers. */
	public static function parseRotation(string:String) {
		if (string == null)
			return new Quat();
		var parts = string.split(' ').map((part) -> Std.parseFloat(part));
		if (parts.length < 4)
			return new Quat();
		if (parts.filter(x -> !Math.isFinite(x)).length != 0)
			return new Quat();
		var quaternion = new Quat();
		// The first 3 values represent the axis to rotate on, the last represents the negative angle in degrees.
		quaternion.initRotateAxis(parts[0], parts[1], parts[2], -parts[3] * Math.PI / 180);
		return quaternion;
	}

	/** Parses a numeric value. */
	public static function parseNumber(string:String):Float {
		if (string == null)
			return 0;
		// Strange thing here, apparently you can supply lists of numbers. In this case tho, we just take the first value.
		var val = Std.parseFloat(string.split(',')[0]);
		if (Math.isNaN(val))
			return 0;
		return val;
	}

	/** Parses a list of space-separated numbers. */
	public static function parseNumberList(string:String) {
		var parts = string.split(' ');
		var result = [];
		for (part in parts) {
			var number = Std.parseFloat(part);
			if (!Math.isNaN(number)) {
				// The number parsed without issues; simply add it to the array.
				result.push(number);
			} else {
				// Since we got NaN, we assume the number did not parse correctly and we have a case where the space between multiple numbers are missing. So "0.0000000 1.0000000" turning into "0.00000001.0000000".
				final assumedDecimalPlaces = 7; // Reasonable assumption
				// Scan the part to try to find all numbers contained in it
				while (part.length > 0) {
					var dotIndex = part.indexOf('.');
					if (dotIndex == -1)
						break;
					var section = part.substring(0, cast Math.min(dotIndex + assumedDecimalPlaces + 1, part.length));
					result.push(Std.parseFloat(section));
					part = part.substring(dotIndex + assumedDecimalPlaces + 1);
				}
			}
		}
		return result;
	}

	/** Parses a boolean value. */
	public static function parseBoolean(string:String) {
		if (string == "true")
			return true;
		if (string == "false")
			return false;
		if (string == null)
			return false;
		if (string == "")
			return false;
		if (string == "0")
			return false;
		return true;
	}
}
