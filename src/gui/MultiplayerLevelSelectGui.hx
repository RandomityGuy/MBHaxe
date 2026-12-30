package gui;

import net.ClientConnection.NetPlatform;
import net.ClientConnection.DummyConnection;
import net.Net;
import net.NetCommands;
import modes.GameMode.GameModeFactory;
import modes.TeamInfo;
import modes.GameMode.ScoreType;
import src.Util;
import haxe.io.Path;
import h2d.filter.DropShadow;
import src.MarbleGame;
import gui.GuiControl.MouseState;
import hxd.res.BitmapFont;
import h3d.Vector;
import src.ResourceLoader;
import src.Settings;
import src.MissionList;
import src.MPCustoms;
import src.Console;
import src.Marbleland;

class MultiplayerLevelSelectGui extends GuiImage {
	static var currentSelectionStatic:Int = 0;

	static var setLevelFn:Int->Void;
	static var playSelectedLevel:String->Void;
	static var setLevelStr:String->Void;

	var playerList:GuiMLTextListCtrl;
	var customList:GuiTextListCtrl;
	var updatePlayerCountFn:(Int, Int, Int, Int) -> Void;
	var innerCtrl:GuiControl;
	var inviteVisibility:Bool = true;
	var chatWnd:ChatCtrl;
	var bottomBar:BottomNavBar;
	var teamOption:GuiXboxOptionsList;

	static var custSelected:Bool = false;
	static var custPath:String;

	var showingCustoms = false;

	#if js
	var previewTimeoutHandle:Option<Int> = None;
	#end
	#if hl
	var previewToken:Int = 0;
	#end

	public function new(isHost:Bool) {
		var res = ResourceLoader.getImage("data/ui/game/CloudBG.jpg").resource.toTile();
		super(res);

		var arial14fontdata = ResourceLoader.getFileEntry("data/font/Arial Bold.fnt");
		var arial14b = new BitmapFont(arial14fontdata.entry);
		@:privateAccess arial14b.loader = ResourceLoader.loader;
		var arial14 = arial14b.toSdfFont(cast 21 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);
		var arial12 = arial14b.toSdfFont(cast 16 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);
		function mlFontLoader(text:String) {
			switch (text) {
				case "arial14":
					return arial14;
				case "arial12":
					return arial12;
			}
			return null;
		}

		MarbleGame.instance.toRecord = false;

		var fadeEdge = new GuiImage(ResourceLoader.getResource("data/ui/xbox/BG_fadeOutSoftEdge.png", ResourceLoader.getImage, this.imageResources).toTile());
		fadeEdge.position = new Vector(0, 0);
		fadeEdge.extent = new Vector(640, 480);
		fadeEdge.vertSizing = Height;
		fadeEdge.horizSizing = Width;
		this.addChild(fadeEdge);

		var loadAnim = new GuiLoadAnim();
		loadAnim.position = new Vector(610, 253);
		loadAnim.extent = new Vector(63, 63);
		loadAnim.horizSizing = Center;
		loadAnim.vertSizing = Bottom;
		this.addChild(loadAnim);

		var loadTextBg = new GuiText(arial14);
		loadTextBg.position = new Vector(608, 335);
		loadTextBg.extent = new Vector(63, 40);
		loadTextBg.horizSizing = Center;
		loadTextBg.vertSizing = Bottom;
		loadTextBg.justify = Center;
		loadTextBg.text.text = "Loading";
		loadTextBg.text.textColor = 0;
		this.addChild(loadTextBg);

		var loadText = new GuiText(arial14);
		loadText.position = new Vector(610, 334);
		loadText.extent = new Vector(63, 40);
		loadText.horizSizing = Center;
		loadText.vertSizing = Bottom;
		loadText.justify = Center;
		loadText.text.text = "Loading";
		this.addChild(loadText);

		var difficultyMissions = MissionList.missionList['ultra']["multiplayer"];
		if (currentSelectionStatic >= difficultyMissions.length)
			currentSelectionStatic = 0;
		var curMission = difficultyMissions[currentSelectionStatic];

		var lock = true;
		var currentToken = 0;
		var requestToken = 0;

		// var misFile = Path.withoutExtension(Path.withoutDirectory(curMission.path));
		// MarbleGame.instance.setPreviewMission(misFile, () -> {
		// 	lock = false;
		// 	if (currentToken != requestToken)
		// 		return;
		// 	this.bmp.visible = false;
		// 	loadAnim.anim.visible = false;
		// 	loadText.text.visible = false;
		// 	loadTextBg.text.visible = false;
		// });

		var domcasual32fontdata = ResourceLoader.getFileEntry("data/font/DomCasualD.fnt");
		var domcasual32b = new BitmapFont(domcasual32fontdata.entry);
		@:privateAccess domcasual32b.loader = ResourceLoader.loader;
		var domcasual32 = domcasual32b.toSdfFont(cast 42 * Settings.uiScale, MultiChannel);

		this.horizSizing = Width;
		this.vertSizing = Height;
		this.position = new Vector();
		this.extent = new Vector(640, 480);
		#if hl
		var scene2d = hxd.Window.getInstance();
		#end
		#if (js || uwp)
		var scene2d = MarbleGame.instance.scene2d;
		#end

		var offsetX = (scene2d.width - 1280) / 2;
		var offsetY = (scene2d.height - 720) / 2;

		var subX = 640 - (scene2d.width - offsetX) * 640 / scene2d.width;
		var subY = 480 - (scene2d.height - offsetY) * 480 / scene2d.height;

		innerCtrl = new GuiControl();

		innerCtrl.position = new Vector(offsetX, offsetY);
		innerCtrl.extent = new Vector(640 - subX, 480 - subY);
		innerCtrl.horizSizing = Width;
		innerCtrl.vertSizing = Height;
		this.addChild(innerCtrl);
		var coliseumfontdata = ResourceLoader.getFileEntry("data/font/ColiseumRR.fnt");
		var coliseumb = new BitmapFont(coliseumfontdata.entry);
		@:privateAccess coliseumb.loader = ResourceLoader.loader;
		var coliseum = coliseumb.toSdfFont(cast 44 * Settings.uiScale, MultiChannel);

		var rootTitle = new GuiText(coliseum);

		rootTitle.position = new Vector(100, 30);
		rootTitle.extent = new Vector(1120, 80);
		rootTitle.text.textColor = 0xFFFFFF;
		rootTitle.text.text = "LOBBY";
		rootTitle.text.alpha = 0.5;
		innerCtrl.addChild(rootTitle);

		var playerWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/achievementWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		playerWnd.horizSizing = Right;
		playerWnd.vertSizing = Bottom;
		playerWnd.position = new Vector(330, 58);
		playerWnd.extent = new Vector(640, 480);
		innerCtrl.addChild(playerWnd);

		var playerListArr = [];
		if (Net.isHost) {
			playerListArr.push({
				name: Settings.highscoreName,
				state: Net.lobbyHostReady,
				platform: Net.getPlatform(),
				team: Net.hostTeam
			});
		}
		if (Net.isClient) {
			playerListArr.push({
				name: Settings.highscoreName,
				state: Net.clientConnection.lobbyReady,
				platform: Net.getPlatform(),
				team: Net.clientTeam
			});
		}

		if (Net.clientIdMap != null) {
			for (c => v in Net.clientIdMap) {
				if (v is DummyConnection) {
					var vDummy = cast(v, DummyConnection);
					if (vDummy.isNPC)
						continue;
				}
				playerListArr.push({
					name: v.name,
					state: v.lobbyReady,
					platform: v.platform,
					team: v.teamId
				});
			}
		}

		function imgLoader(path:String) {
			var t = switch (path) {
				case "ready":
					ResourceLoader.getResource("data/ui/xbox/Ready.png", ResourceLoader.getImage, this.imageResources).toTile();
				case "notready":
					ResourceLoader.getResource("data/ui/xbox/NotReady.png", ResourceLoader.getImage, this.imageResources).toTile();
				case "pc":
					ResourceLoader.getResource("data/ui/xbox/platform_desktop.png", ResourceLoader.getImage, this.imageResources).toTile();
				case "mac":
					ResourceLoader.getResource("data/ui/xbox/platform_mac.png", ResourceLoader.getImage, this.imageResources).toTile();
				case "web":
					ResourceLoader.getResource("data/ui/xbox/platform_web.png", ResourceLoader.getImage, this.imageResources).toTile();
				case "android":
					ResourceLoader.getResource("data/ui/xbox/platform_android.png", ResourceLoader.getImage, this.imageResources).toTile();
				case "unknown":
					ResourceLoader.getResource("data/ui/xbox/platform_unknown.png", ResourceLoader.getImage, this.imageResources).toTile();
				case _:
					return null;
			}
			if (t != null)
				t.scaleToSize(t.width * (Settings.uiScale), t.height * (Settings.uiScale));

			return t;
		}

		chatWnd = new ChatCtrl();
		chatWnd.horizSizing = Left;
		chatWnd.position = new Vector(330 - subX, 58);
		chatWnd.extent = new Vector(200, 250);
		innerCtrl.addChild(chatWnd);

		playerList = new GuiMLTextListCtrl(arial14, playerListArr.map(player -> {
			return
				'<img src="${player.state ? "ready" : "notready"}"></img><img src="${platformToString(player.platform)}"></img>${teamTag(player.team)}${StringTools.htmlEscape(player.name)}';
		}), imgLoader);
		playerList.selectedColor = 0xF29515;
		playerList.selectedFillColor = 0xEBEBEB;
		playerList.position = new Vector(25, 22);
		playerList.extent = new Vector(550, 480);
		playerList.scrollable = true;
		playerList.onSelectedFunc = (sel) -> {}
		playerWnd.addChild(playerList);

		var custWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/helpWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		custWnd.horizSizing = Right;
		custWnd.vertSizing = Bottom;
		custWnd.position = new Vector(330, 58);
		custWnd.extent = new Vector(500, 380);

		var previewWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/helpWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		previewWnd.horizSizing = Right;
		previewWnd.vertSizing = Bottom;
		previewWnd.position = new Vector(830, 58);
		previewWnd.extent = new Vector(300, 250);

		var temprev = new hxd.BitmapData(1, 1);
		temprev.setPixel(0, 0, 0);
		var tmpprevtile = h2d.Tile.fromBitmap(temprev);

		var pmPreview = new GuiImage(tmpprevtile);
		pmPreview.position = new Vector(15, 16);
		pmPreview.extent = new Vector(270, 164); // 256, 194

		previewWnd.addChild(pmPreview);

		var authorText = new GuiMLText(arial14, null);
		authorText.position = new Vector(15, 183);
		authorText.extent = new Vector(270, 75);
		previewWnd.addChild(authorText);

		var descWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/helpWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		descWnd.horizSizing = Right;
		descWnd.vertSizing = Bottom;
		descWnd.position = new Vector(830, 308);
		descWnd.extent = new Vector(300, 130);

		var descText = new GuiMLText(arial14, null);
		descText.position = new Vector(15, 16);
		descText.extent = new Vector(270, 75);
		descWnd.addChild(descText);

		var customListHeader = new GuiMLText(arial12, null);
		customListHeader.position = new Vector(25, 22);
		customListHeader.extent = new Vector(370, 30);
		customListHeader.text.text = 'Title';
		custWnd.addChild(customListHeader);

		var customListScroll = new GuiConsoleScrollCtrl(ResourceLoader.getResource("data/ui/common/osxscroll.png", ResourceLoader.getImage, this.imageResources)
			.toTile());
		customListScroll.position = new Vector(25, 42);
		customListScroll.extent = new Vector(460, 310);
		customListScroll.scrollToBottom = false;
		custWnd.addChild(customListScroll);

		customList = new GuiTextListCtrl(arial14, MPCustoms.missionList.map(mission -> {
			return mission.title;
		}), 0xFFFFFF);
		customList.selectedColor = 0xF29515;
		customList.selectedFillColor = 0x858585;
		customList.textColor = 0xFFFFFF;
		customList.position = new Vector(0, 0);
		customList.extent = new Vector(440, 2880);
		customList.scrollable = true;
		customList.onSelectedFunc = (idx) -> {
			NetCommands.setLobbyCustLevelName(MPCustoms.missionList[idx].path);
			custSelected = true;
			custPath = MPCustoms.missionList[idx].path;
			updateLobbyNames();

			if (Net.isHost) {
				var mis = Marbleland.missions.get(MPCustoms.missionList[idx].id);
				descText.text.text = StringTools.htmlEscape(mis.description);
				authorText.text.text = "By " + StringTools.htmlEscape(mis.artist);

				#if js
				switch (previewTimeoutHandle) {
					case None:
						previewTimeoutHandle = Some(js.Browser.window.setTimeout(() -> {
							var prevpath = mis.getPreviewImage(prevImg -> {
								pmPreview.bmp.tile = prevImg;
							});
							if (prevpath != pmPreview.bmp.tile.getTexture().name) {
								pmPreview.bmp.tile = tmpprevtile;
							}
						}, 75));
					case Some(previewTimeoutHandle_id):
						js.Browser.window.clearTimeout(previewTimeoutHandle_id);
						previewTimeoutHandle = Some(js.Browser.window.setTimeout(() -> {
							var prevpath = mis.getPreviewImage(prevImg -> {
								pmPreview.bmp.tile = prevImg;
							});
							if (prevpath != pmPreview.bmp.tile.getTexture().name) {
								pmPreview.bmp.tile = tmpprevtile;
							}
						}, 75));
				}
				#end
				#if hl
				var pTok = previewToken++;
				var prevpath = mis.getPreviewImage(prevImg -> {
					if (pTok + 1 != previewToken)
						return;
					pmPreview.bmp.tile = prevImg;
				}); // Shit be sync
				if (prevpath != pmPreview.bmp.tile.getTexture().name) {
					pmPreview.bmp.tile = tmpprevtile;
				}
				#end
			}
		}
		customListScroll.addChild(customList);
		customListScroll.setScrollMax(customList.calculateFullHeight());
		// playerWnd.addChild(customList);

		var showingOptions = false;
		var levelSelectOpts:GuiXboxOptionsList = null;

		var leaveFunction = () -> {
			Net.disconnect();
			if (Net.isHost) {
				MarbleGame.canvas.setContent(new CreateMatchGui());
			} else {
				MarbleGame.canvas.setContent(new MultiplayerGui());
			}
		};
		var readyFunction = () -> {
			NetCommands.toggleReadiness(Net.isClient ? Net.clientId : 0);
		};

		if (Net.isHost) {
			// Options panel
			var optionsCollection = new GuiXboxOptionsListCollection();

			optionsCollection.position = new Vector(380, 160);
			optionsCollection.extent = new Vector(815, 500);
			optionsCollection.vertSizing = Bottom;
			optionsCollection.horizSizing = Right;

			var gameModeInitIdx = ["scrum", "competitive", "king", "teamhunt"].indexOf(Net.selectedGameMode);
			var gameModeOpt = optionsCollection.addOption(0, "Game Mode", ["Gem Hunt", "Competitive", "King", "Team Gem Hunt"], (idx) -> {
				var newMode = ["scrum", "competitive", "king", "teamhunt"][idx];
				NetCommands.setLobbyGameMode(newMode);
				return true;
			}, 0.5, 118);
			gameModeOpt.setCurrentOption(gameModeInitIdx);

			var inviteInitIdx = inviteVisibility ? 0 : 1;
			var inviteOpt = optionsCollection.addOption(0, "Invite Visibility", ["On", "Off"], (idx) -> {
				inviteVisibility = idx == 0;
				updateLobbyNames();
				return true;
			}, 0.5, 118);
			inviteOpt.setCurrentOption(inviteInitIdx);

			var spectateOpt = optionsCollection.addOption(0, "Spectate", ["On", "Off"], (idx) -> {
				NetCommands.setSpectate(Net.isHost ? 0 : Net.clientId, idx == 0);
				updateLobbyNames();
				return true;
			}, 0.5, 118);
			spectateOpt.setCurrentOption(Net.isHost ? (Net.hostSpectate ? 0 : 1) : 0);

			var teamOpt = optionsCollection.addOption(0, "Team", ["Auto", "Red", "Blue"], (idx) -> {
				NetCommands.setTeam(0, idx - 1);
				updateLobbyNames();
				return true;
			}, 0.5, 118);
			teamOpt.setCurrentOption(Net.hostTeam + 1);
			teamOption = teamOpt;

			bottomBar = new BottomNavBar({
				a: "Ready",
				aClick: readyFunction,
				b: "Leave",
				bClick: leaveFunction,
				x: "Customs",
				xClick: () -> {
					showingCustoms = !showingCustoms;
					if (showingCustoms) {
						innerCtrl.removeChild(playerWnd);
						innerCtrl.addChild(custWnd);
						innerCtrl.addChild(descWnd);
						innerCtrl.addChild(previewWnd);
						if (showingOptions) {
							showingOptions = false;
							innerCtrl.removeChild(optionsCollection);
						}
					} else {
						innerCtrl.addChild(playerWnd);
						innerCtrl.removeChild(custWnd);
						innerCtrl.removeChild(descWnd);
						innerCtrl.removeChild(previewWnd);
						updateLobbyNames();
					}
					MarbleGame.canvas.render(MarbleGame.canvas.scene2d);
				},
				y: "Options",
				yClick: () -> {
					showingOptions = !showingOptions;
					if (showingOptions) {
						innerCtrl.removeChild(playerWnd);
						innerCtrl.addChild(optionsCollection);
						levelSelectOpts.alwaysActive = false;
						levelSelectOpts.selected = false;
						if (showingCustoms) {
							showingCustoms = false;
							innerCtrl.removeChild(custWnd);
							updateLobbyNames();
						}
					} else {
						levelSelectOpts.alwaysActive = true;
						levelSelectOpts.selected = true;
						innerCtrl.addChild(playerWnd);
						innerCtrl.removeChild(optionsCollection);
						updateLobbyNames();
					}
					MarbleGame.canvas.render(MarbleGame.canvas.scene2d);
				}
			});

			innerCtrl.addChild(bottomBar);
		} else {
			bottomBar = new BottomNavBar({
				a: "Ready",
				aClick: readyFunction,
				b: "Leave",
				bClick: leaveFunction,
				x: "Team: Auto",
				xClick: () -> {
					var next = switch (Net.clientTeam) {
						case 0: 1;
						case 1: -1;
						default: 0;
					}
					NetCommands.setTeam(Net.clientId, next);
					updateTeamButton();
				},
				y: "Spectate",
				yClick: () -> {
					NetCommands.setSpectate(Net.isHost ? 0 : Net.clientId, !Net.clientSpectate);
					updateLobbyNames();
				}
			});
		}

		playSelectedLevel = (missionPath:String) -> {
			var mission = MissionList.findMultiplayerMissionByPath(missionPath);
			if (mission == null) {
				Console.error("Failed to find multiplayer mission locally: " + missionPath);
				return;
			}
			curMission = mission;
			MarbleGame.instance.playMission(curMission, true);
		}

		var levelWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/levelPreviewWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		levelWnd.position = new Vector(555, 469);
		levelWnd.extent = new Vector(535, 137);
		levelWnd.vertSizing = Bottom;
		levelWnd.horizSizing = Right;
		innerCtrl.addChild(levelWnd);

		var c0 = 0xEBEBEB;
		var c1 = 0x8DFF8D;
		var c2 = 0x88BCEE;
		var c3 = 0xFF7575;

		var levelInfoLeft = new GuiMLText(arial14, mlFontLoader);
		levelInfoLeft.position = new Vector(33, 40);
		levelInfoLeft.extent = new Vector(480, 100);
		levelInfoLeft.text.text = '';
		levelInfoLeft.text.lineSpacing = 0;
		levelInfoLeft.text.filter = new h2d.filter.DropShadow(2, 0.785, 0x000000, 1, 0, 0.4, 1, true);
		levelWnd.addChild(levelInfoLeft);

		var levelNames = difficultyMissions.map(x -> x.title);
		levelSelectOpts = new GuiXboxOptionsList(6, "Level", levelNames, 0.3, 155.5, isHost);

		function setLevel(idx:Int) {
			// if (lock)
			//	return false;
			custSelected = false;
			levelSelectOpts.currentOption = idx;
			this.bmp.visible = true;
			loadAnim.anim.visible = true;
			loadText.text.visible = true;
			loadTextBg.text.visible = true;
			lock = true;
			curMission = difficultyMissions[idx];
			currentSelectionStatic = idx;
			if (Net.isHost) {
				if (isTeamsMission(curMission))
					Net.assignTeams();
				else
					Net.clearTeams();
			}
			currentToken++;
			var misFile = Path.withoutExtension(Path.withoutDirectory(curMission.path));
			var mis = difficultyMissions[idx];
			var requestToken = currentToken;
			MarbleGame.instance.setPreviewMission(misFile, () -> {
				lock = false;
				if (requestToken != currentToken)
					return;
				this.bmp.visible = false;
				loadAnim.anim.visible = false;
				loadText.text.visible = false;
				loadTextBg.text.visible = false;
			});
			var hostName = Settings.highscoreName;
			if (!Net.isHost) {
				hostName = Net.clientIdMap[0].getName();
			}

			if (Net.isHost) {
				updatePlayerCountFn = (pub:Int, priv:Int, publicTotal:Int, privateTotal:Int) -> {
					if (inviteVisibility)
						levelInfoLeft.text.text = '<p><font face="arial14">Host: ${hostName}</font></p>'
							+ '<p><font face="arial14">Level: ${levelSelectOpts.optionText.text.text}</font></p>'
							+
							'<p><font face="arial12">Public Slots: ${pub}/${publicTotal}, Private Slots: ${priv}/${privateTotal}, Invite Code: ${Net.serverInfo.inviteCode}</font></p>';
					else
						levelInfoLeft.text.text = '<p><font face="arial14">Host: ${hostName}</font></p>'
							+ '<p><font face="arial14">Level: ${levelSelectOpts.optionText.text.text}</font></p>'
							+ '<p><font face="arial12">Public Slots: ${pub}/${publicTotal}, Private Slots: ${priv}/${privateTotal}</font></p>';
				}
				var pubCount = 1; // 1 for host
				var privCount = 0;
				for (cid => cc in Net.clientIdMap) {
					if (cc is DummyConnection) {
						var vDummy = cast(cc, DummyConnection);
						if (vDummy.isNPC)
							continue;
					}
					if (cc.isPrivate) {
						privCount++;
					} else {
						pubCount++;
					}
				}

				updatePlayerCountFn(pubCount, privCount, Net.serverInfo.maxPlayers - Net.serverInfo.privateSlots, Net.serverInfo.privateSlots);
			}
			if (Net.isClient) {
				updatePlayerCountFn = (pub:Int, priv:Int, publicTotal:Int, privateTotal:Int) -> {
					levelInfoLeft.text.text = '<p><font face="arial14">Host: ${hostName}</font></p>'
						+ '<p><font face="arial14">Level: ${levelSelectOpts.optionText.text.text}</font></p>';
				}
				updatePlayerCountFn(0, 0, 0, 0);
			}
			return true;
		}

		levelSelectOpts.position = new Vector(380, 430);
		levelSelectOpts.extent = new Vector(815, 94);
		levelSelectOpts.vertSizing = Bottom;
		levelSelectOpts.horizSizing = Right;
		levelSelectOpts.alwaysActive = true;
		levelSelectOpts.onChangeFunc = (i) -> {
			var missions = MissionList.missionList['ultra']["multiplayer"];
			if (i >= 0 && i < missions.length)
				NetCommands.setLobbyLevelPath(missions[i].path);
			return true;
		};

		setLevelFn = (idx) -> {
			levelSelectOpts.setCurrentOption(idx);
			setLevel(idx);
		};

		setLevelStr = (str) -> {
			var cust = MPCustoms.missionList.filter(x -> x.path == str)[0];
			levelSelectOpts.optionText.text.text = cust.title;
			custSelected = true;
			custPath = str;

			if (cust.gameMode != null && GameModeFactory.isTeamsMode(cust.gameMode))
				Net.assignTeams();
			else
				Net.clearTeams();

			if (Net.isHost) {
				syncTeamsForCurrentSelection();
				updateLobbyNames();
			} else
				updatePlayerCountFn(0, 0, 0, 0);
		}

		var customIsSelected = custSelected == true;
		levelSelectOpts.setCurrentOption(currentSelectionStatic);
		setLevel(currentSelectionStatic);
		innerCtrl.addChild(levelSelectOpts);

		if (customIsSelected) {
			setLevelStr(custPath);
		}
	}

	override function onResize(width:Int, height:Int) {
		var offsetX = (width - 1280) / 2;
		var offsetY = (height - 720) / 2;

		var subX = 640 - (width - offsetX) * 640 / width;
		var subY = 480 - (height - offsetY) * 480 / height;
		innerCtrl.position = new Vector(offsetX, offsetY);
		innerCtrl.extent = new Vector(640 - subX, 480 - subY);

		super.onResize(width, height);
	}

	inline function platformToString(platform:NetPlatform) {
		return switch (platform) {
			case Unknown | NetPlatformCount: return "unknown";
			case Android: return "android";
			case MacOS: return "mac";
			case PC: return "pc";
			case Web: return "web";
			case _: return "unknown";
		}
	}

	inline function teamTag(team:Int) {
		if (team < 0)
			return "";
		return '<font color="${TeamInfo.toHex(TeamInfo.getColor(team))}">[${TeamInfo.getName(team).charAt(0)}]</font> ';
	}

	inline function isTeamsMission(mission:src.Mission) {
		if (GameModeFactory.isTeamsMode(Net.selectedGameMode))
			return true;
		return mission != null && mission.missionInfo != null && GameModeFactory.isTeamsMode(mission.missionInfo.gamemode);
	}

	public static function getCurrentSelectionPath():String {
		if (custSelected)
			return custPath;
		return MissionList.missionList['ultra']["multiplayer"][currentSelectionStatic].path;
	}

	/**
	 * Re-evaluates whether the current lobby selection uses teams and updates
	 * the host-side team assignments accordingly.
	 */
	public static function syncTeamsForCurrentSelection() {
		if (!Net.isHost)
			return;
		var teams = GameModeFactory.isTeamsMode(Net.selectedGameMode);
		if (!teams && !custSelected) {
			var missions = MissionList.missionList['ultra']["multiplayer"];
			if (currentSelectionStatic >= 0 && currentSelectionStatic < missions.length) {
				var mission = missions[currentSelectionStatic];
				teams = mission != null && mission.missionInfo != null && GameModeFactory.isTeamsMode(mission.missionInfo.gamemode);
			}
		}
		if (custSelected) {
			teams = GameModeFactory.isTeamsMode(MPCustoms.missionList.filter(x -> x.path == custPath)[0].gameMode);
		}
		if (teams)
			Net.assignTeams();
		else
			Net.clearTeams();
	}

	function updateTeamButton() {
		if (bottomBar != null && bottomBar.setXText != null && !Net.isHost)
			bottomBar.setXText('Team: ${Net.clientTeam < 0 ? "Auto" : TeamInfo.getName(Net.clientTeam)}');
	}

	public function updateLobbyNames() {
		var playerListArr = [];
		if (Net.isHost) {
			playerListArr.push({
				name: Settings.highscoreName,
				state: Net.lobbyHostReady,
				platform: Net.getPlatform(),
				spectate: Net.hostSpectate,
				team: Net.hostTeam
			});
		}
		if (Net.isClient) {
			playerListArr.push({
				name: Settings.highscoreName,
				state: Net.lobbyClientReady,
				platform: Net.getPlatform(),
				spectate: Net.clientSpectate,
				team: Net.clientTeam
			});
		}
		if (Net.clientIdMap != null) {
			for (c => v in Net.clientIdMap) {
				if (v is DummyConnection) {
					var vDummy = cast(v, DummyConnection);
					if (vDummy.isNPC)
						continue;
				}
				playerListArr.push({
					name: v.name,
					state: v.lobbyReady,
					platform: v.platform,
					spectate: v.spectator,
					team: v.teamId
				});
			}
		}

		if (!showingCustoms)
			playerList.setTexts(playerListArr.map(player -> {
				var spectateStr = player.spectate ? "[S] " : "";
				return
					'<img src="${player.state ? "ready" : "notready"}"></img><img src="${platformToString(player.platform)}"></img>${teamTag(player.team)}${spectateStr}${StringTools.htmlEscape(player.name)}';
			}));

		updateTeamButton();
		if (Net.isHost && teamOption != null)
			teamOption.setCurrentOption(Net.hostTeam + 1);

		var pubCount = 1; // Self
		var privCount = 0;
		for (cid => cc in Net.clientIdMap) {
			if (cc is DummyConnection) {
				var vDummy = cast(cc, DummyConnection);
				if (vDummy.isNPC)
					continue;
			}
			if (cc.isPrivate) {
				privCount++;
			} else {
				pubCount++;
			}
		}

		if (Net.isHost && updatePlayerCountFn != null) {
			updatePlayerCountFn(pubCount, privCount, Net.serverInfo.maxPlayers - Net.serverInfo.privateSlots, Net.serverInfo.privateSlots);
		}
	}

	public function updatePlayerCount(pub:Int, priv:Int, publicTotal:Int, privateTotal:Int) {
		updatePlayerCountFn(pub, priv, publicTotal, privateTotal);
	}

	public function addChatMessage(str:String) {
		this.chatWnd.addChatMessage(str);
	}

	override function dispose() {
		super.dispose();
		playSelectedLevel = null;
		setLevelFn = null;
	}

	override function update(dt:Float, mouseState:MouseState) {
		this.chatWnd.updateChat(dt);
		super.update(dt, mouseState);
	}
}
