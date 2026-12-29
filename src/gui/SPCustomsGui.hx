package gui;

import src.Gamepad;
import gui.GuiControl.MouseState;
import modes.GameMode.ScoreType;
import src.Marbleland;
import src.Console;
import net.Net;
import net.Net.ServerInfo;
import net.MasterServerClient;
import hxd.res.BitmapFont;
import h3d.Vector;
import src.ResourceLoader;
import src.MarbleGame;
import src.Settings;
import src.Mission;
import src.MissionList;
import src.Util;

class SPCustomsGui extends GuiImage {
	var innerCtrl:GuiControl;
	var serverWnd:GuiImage;

	static var currentScrollPosition:Float = 0;
	static var currentSelectionIndex:Int = 0;

	#if js
	var previewTimeoutHandle:Option<Int> = None;
	#end
	#if hl
	var previewToken:Int = 0;
	#end

	var cycleSorting:() -> Void;

	public function new() {
		var res = ResourceLoader.getImage("data/ui/xbox/BG_fadeOutSoftEdge.png").resource.toTile();
		super(res);

		var arial14fontdata = ResourceLoader.getFileEntry("data/font/Arial Bold.fnt");
		var arial14b = new BitmapFont(arial14fontdata.entry);
		@:privateAccess arial14b.loader = ResourceLoader.loader;
		var arial14 = arial14b.toSdfFont(cast 21 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);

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

		var custWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/helpWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		custWnd.horizSizing = Right;
		custWnd.vertSizing = Bottom;
		custWnd.position = new Vector(330, 58);
		custWnd.extent = new Vector(500, 380);
		innerCtrl.addChild(custWnd);

		var previewWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/helpWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		previewWnd.horizSizing = Right;
		previewWnd.vertSizing = Bottom;
		previewWnd.position = new Vector(830, 58);
		previewWnd.extent = new Vector(300, 250);
		innerCtrl.addChild(previewWnd);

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
		innerCtrl.addChild(descWnd);

		var descText = new GuiMLText(arial14, null);
		descText.position = new Vector(15, 16);
		descText.extent = new Vector(270, 75);
		descWnd.addChild(descText);

		var customListScroll = new GuiConsoleScrollCtrl(ResourceLoader.getResource("data/ui/common/osxscroll.png", ResourceLoader.getImage, this.imageResources)
			.toTile());
		customListScroll.position = new Vector(25, 42);
		customListScroll.extent = new Vector(460, 310);
		customListScroll.scrollToBottom = false;
		custWnd.addChild(customListScroll);

		var sortMode = 0; // 0 - relevant, 1 - all, 2 - alphabetical

		var ultraMissions = Marbleland.getMissionList(["relevant", "all", "alphabetical"][sortMode]);

		var customListHeader = new GuiMLText(arial14, null);
		customListHeader.position = new Vector(25, 22);
		customListHeader.extent = new Vector(370, 30);
		customListHeader.text.text = '<offset value="0">Title</offset><offset value="250">Sort:</offset><offset value="310"><a href="sortChange"><font color="#F29515">Relevant</font></a></offset>';
		custWnd.addChild(customListHeader);

		var curMission = ultraMissions[0];

		var customList = new GuiTextListCtrl(arial14, ultraMissions.map(x -> x.title), 0xFFFFFF);
		customList.selectedColor = 0xF29515;
		customList.selectedFillColor = 0x858585;
		customList.textColor = 0xFFFFFF;
		customList.position = new Vector(0, 0);
		customList.extent = new Vector(440, 2880);
		customList.scrollable = true;
		customListScroll.addChild(customList);
		customListScroll.setScrollMax(customList.calculateFullHeight());
		customListScroll.setScrollPercentage(currentScrollPosition);

		cycleSorting = () -> {
			sortMode = (sortMode + 1) % 3;
			ultraMissions = Marbleland.getMissionList(["relevant", "all", "alphabetical"][sortMode]);

			var txt = ["Relevant", "All", "Alphabetical"][sortMode];

			currentScrollPosition = 0;
			customListHeader.text.text = '<offset value="0">Title</offset><offset value="250">Sort:</offset><offset value="310"><a href="sortChange"><font color="#F29515">${txt}</font></a></offset>';
			customList.setTexts(ultraMissions.map(x -> x.title));
			customListScroll.setScrollMax(customList.calculateFullHeight());
			customListScroll.setScrollPercentage(currentScrollPosition);
		}

		customListHeader.text.onHyperlink = (link) -> {
			cycleSorting();
		};

		var bottomBar = new GuiControl();
		bottomBar.position = new Vector(0, 590);
		bottomBar.extent = new Vector(640, 200);
		bottomBar.horizSizing = Width;
		bottomBar.vertSizing = Bottom;
		innerCtrl.addChild(bottomBar);

		var backButton = new GuiXboxButton("Back", 160);
		backButton.position = new Vector(400, 0);
		backButton.vertSizing = Bottom;
		backButton.horizSizing = Right;
		backButton.gamepadAccelerator = [Settings.gamepadSettings.back];
		backButton.accelerators = [hxd.Key.ESCAPE, hxd.Key.BACKSPACE];
		backButton.pressedAction = (e) -> MarbleGame.canvas.setContent(new DifficultySelectGui());
		bottomBar.addChild(backButton);

		var recordButton = new GuiXboxButton("Record", 200);
		recordButton.position = new Vector(560, 0);
		recordButton.vertSizing = Bottom;
		recordButton.horizSizing = Right;
		recordButton.gamepadAccelerator = [Settings.gamepadSettings.alt1];
		recordButton.pressedAction = (e) -> {
			MarbleGame.instance.toRecord = true;
			MarbleGame.canvas.pushDialog(new MessageBoxOkDlg("The next mission you play will be recorded."));
		}
		bottomBar.addChild(recordButton);

		var lbButton = new GuiXboxButton("Leaderboard", 220);
		lbButton.position = new Vector(750, 0);
		lbButton.vertSizing = Bottom;
		lbButton.gamepadAccelerator = [Settings.gamepadSettings.alt2];
		lbButton.horizSizing = Right;
		lbButton.pressedAction = (e) -> MarbleGame.canvas.setContent(new LeaderboardsGui(curMission.id, "customs", true));
		bottomBar.addChild(lbButton);

		var nextButton = new GuiXboxButton("Play", 160);
		nextButton.position = new Vector(960, 0);
		nextButton.vertSizing = Bottom;
		nextButton.horizSizing = Right;
		nextButton.accelerators = [hxd.Key.ENTER];
		nextButton.gamepadAccelerator = [Settings.gamepadSettings.alt1];
		nextButton.pressedAction = (e) -> {
			MarbleGame.instance.playMission(curMission);
		};
		bottomBar.addChild(nextButton);

		var levelWnd = new GuiImage(ResourceLoader.getResource("data/ui/xbox/levelPreviewWindow.png", ResourceLoader.getImage, this.imageResources).toTile());
		levelWnd.position = new Vector(555, 469);
		levelWnd.extent = new Vector(535, 137);
		levelWnd.vertSizing = Bottom;
		levelWnd.horizSizing = Right;
		innerCtrl.addChild(levelWnd);

		var statIcon = new GuiImage(ResourceLoader.getResource("data/ui/xbox/statIcon.png", ResourceLoader.getImage, this.imageResources).toTile());
		statIcon.position = new Vector(29, 54);
		statIcon.extent = new Vector(20, 20);
		levelWnd.addChild(statIcon);

		var eggIcon = new GuiImage(ResourceLoader.getResource("data/ui/xbox/eggIcon.png", ResourceLoader.getImage, this.imageResources).toTile());
		eggIcon.position = new Vector(29, 79);
		eggIcon.extent = new Vector(20, 20);
		levelWnd.addChild(eggIcon);

		var c0 = 0xEBEBEB;
		var c1 = 0x8DFF8D;
		var c2 = 0x88BCEE;
		var c3 = 0xFF7575;

		var arial14fontdata = ResourceLoader.getFileEntry("data/font/Arial Bold.fnt");
		var arial14b = new BitmapFont(arial14fontdata.entry);
		@:privateAccess arial14b.loader = ResourceLoader.loader;
		var arial14 = arial14b.toSdfFont(cast 21 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);
		function mlFontLoader(text:String) {
			return arial14;
		}

		var levelInfoLeft = new GuiMLText(arial14, mlFontLoader);
		levelInfoLeft.position = new Vector(69, 54);
		levelInfoLeft.extent = new Vector(180, 100);
		levelInfoLeft.text.text = '<p align="right"><font color="#EBEBEB">My Best Time:</font><br/><font color="#EBEBEB">Par Time:</font></p>';
		levelInfoLeft.text.lineSpacing = 6;
		levelWnd.addChild(levelInfoLeft);

		var levelInfoMid = new GuiMLText(arial14, mlFontLoader);
		levelInfoMid.position = new Vector(269, 54);
		levelInfoMid.extent = new Vector(180, 100);
		levelInfoMid.text.text = '<p align="left"><font color="#EBEBEB">None</font><br/><font color="#88BCEE">99:59:99</font></p>';
		levelInfoMid.text.lineSpacing = 6;
		levelWnd.addChild(levelInfoMid);

		function setLevel(idx:Int) {
			curMission = ultraMissions[idx];
			currentSelectionIndex = idx;
			var misPath = 'custom/mbu/${curMission.id}';
			if (Settings.easterEggs.exists(misPath))
				eggIcon.bmp.visible = true;
			else
				eggIcon.bmp.visible = false;

			var scoreType = curMission.customSource == "MPCustoms" ? ScoreType.Score : ScoreType.Time;

			var myScore = Settings.getScores(misPath);
			var scoreDisp = "None";
			if (myScore.length != 0)
				scoreDisp = scoreType == Time ? Util.formatTime(myScore[0].time) : Util.formatScore(myScore[0].time);
			var isPar = myScore.length != 0 && myScore[0].time < curMission.qualifyTime;
			var scoreColor = "#EBEBEB";
			if (isPar)
				scoreColor = "#8DFF8D";
			if (scoreType == Score && myScore.length == 0)
				scoreColor = "#EBEBEB";
			if (scoreType == Time) {
				levelInfoLeft.text.text = '<p align="right"><font color="#EBEBEB">My Best Time:</font><br/><font color="#EBEBEB">Par Time:</font></p>';
				levelInfoMid.text.text = '<p align="left"><font color="${scoreColor}">${scoreDisp}</font><br/><font color="#88BCEE">${Util.formatTime(curMission.qualifyTime)}</font></p>';
			}
			if (scoreType == Score) {
				levelInfoLeft.text.text = '<p align="right"><font color="#EBEBEB">My Best Score:</font></p>';
				levelInfoMid.text.text = '<p align="left"><font color="${scoreColor}">${scoreDisp}</font></p>';
			}
			descText.text.text = StringTools.htmlEscape(curMission.description);
			authorText.text.text = "By " + StringTools.htmlEscape(curMission.artist);

			#if js
			switch (previewTimeoutHandle) {
				case None:
					previewTimeoutHandle = Some(js.Browser.window.setTimeout(() -> {
						var prevpath = currentMission.getPreviewImage(prevImg -> {
							pmPreview.bmp.tile = prevImg;
						});
						if (prevpath != pmPreview.bmp.tile.getTexture().name) {
							pmPreview.bmp.tile = tmpprevtile;
						}
					}, 75));
				case Some(previewTimeoutHandle_id):
					js.Browser.window.clearTimeout(previewTimeoutHandle_id);
					previewTimeoutHandle = Some(js.Browser.window.setTimeout(() -> {
						var prevpath = currentMission.getPreviewImage(prevImg -> {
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
			var prevpath = curMission.getPreviewImage(prevImg -> {
				if (pTok + 1 != previewToken)
					return;
				pmPreview.bmp.tile = prevImg;
			}); // Shit be sync
			if (prevpath != pmPreview.bmp.tile.getTexture().name) {
				pmPreview.bmp.tile = tmpprevtile;
			}
			#end
			return true;
		}

		var levelSelectOpts = new GuiXboxOptionsList(6, "Level", ultraMissions.map(x -> x.title));
		levelSelectOpts.position = new Vector(380, 435);
		levelSelectOpts.extent = new Vector(815, 94);
		levelSelectOpts.vertSizing = Bottom;
		levelSelectOpts.horizSizing = Right;
		levelSelectOpts.alwaysActive = true;
		levelSelectOpts.onChangeFunc = setLevel;
		levelSelectOpts.setCurrentOption(currentSelectionIndex);
		setLevel(currentSelectionIndex);
		innerCtrl.addChild(levelSelectOpts);

		@:privateAccess customList._prevSelected = currentSelectionIndex;

		customList.onSelectedFunc = (idx) -> {
			if (idx < 0)
				idx = 0;
			setLevel(idx);
			levelSelectOpts.setCurrentOption(idx);
			customListScroll.setScrollPercentage(customList.getScrollPercentage());
			currentScrollPosition = customListScroll.getScrollPercentage();
			currentSelectionIndex = idx;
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

	override function update(dt:Float, mouseState:MouseState) {
		super.update(dt, mouseState);

		if (Gamepad.isPressed(["back"])) {
			cycleSorting();
		}
	}
}
