package gui;

import h3d.Vector;
import src.Settings;
import src.ResourceLoader;
import src.Gamepad;

@:publicFields
typedef BottomNavBarProps = {
	var ?a:String;
	var ?aClick:() -> Void;
	var ?b:String;
	var ?bClick:() -> Void;
	var ?x:String;
	var ?xClick:() -> Void;
	var ?y:String;
	var ?yClick:() -> Void;
}

class BottomNavBar extends GuiControl {
	public var setAText:String->Void = null;
	public var setBText:String->Void = null;
	public var setXText:String->Void = null;
	public var setYText:String->Void = null;

	public function new(props:BottomNavBarProps) {
		super();

		var arial14fontdata = ResourceLoader.getFileEntry("data/font/Arial Bold.fnt");
		var arial14b = new hxd.res.BitmapFont(arial14fontdata.entry);
		@:privateAccess arial14b.loader = ResourceLoader.loader;
		var arial30 = arial14b.toSdfFont(cast 25 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);
		var arial24 = arial14b.toSdfFont(cast 20 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);

		this.position = new Vector(0, 590);
		this.extent = new Vector(640, 200);
		this.horizSizing = Width;
		this.vertSizing = Bottom;
		this.clipChildren = false;

		var showConsoleUi = Settings.optionsSettings.uiStyle == 2 || (Settings.optionsSettings.uiStyle == 0 && Gamepad.gamepadConnected);

		if (showConsoleUi) {
			// Add the bg
			var abBg = new GuiImage(ResourceLoader.getResource('data/ui/xbox/BG_NavBarUnderButtons.png', ResourceLoader.getImage, this.imageResources)
				.toTile());
			abBg.position = new Vector(615, -10);
			abBg.extent = new Vector(512, 128);
			this.addChild(abBg);

			// Add the bg
			var xyBg = new GuiImage(ResourceLoader.getResource('data/ui/xbox/BG_NavBarUnderButtonsLeft.png', ResourceLoader.getImage, this.imageResources)
				.toTile());
			xyBg.position = new Vector(75, -59);
			xyBg.extent = new Vector(512, 128);
			this.addChild(xyBg);
		}

		if (props.a != null || props.aClick != null) {
			if (showConsoleUi) {
				var bg = new GuiControl();
				bg.horizSizing = Right;
				bg.vertSizing = Top;
				bg.position = new Vector(542, 50);
				bg.extent = new Vector(500, 60);
				this.addChild(bg);

				var aImg = ResourceLoader.getResource('data/ui/xbox/pad_button_a.png', ResourceLoader.getImage, this.imageResources).toTile();

				var aBtn = new GuiButton([aImg, aImg, aImg]);
				aBtn.position = new Vector(440, 0);
				aBtn.extent = new Vector(45, 45);
				aBtn.gamepadAccelerator = [Settings.gamepadSettings.ok];
				aBtn.accelerators = [hxd.Key.ENTER];
				if (props.aClick != null)
					aBtn.pressedAction = (e) -> props.aClick();

				bg.addChild(aBtn);

				var aTxt = new GuiText(arial30);
				aTxt.position = new Vector(0 + 2, 5 + 5);
				aTxt.extent = new Vector(437, 34);
				aTxt.text.text = props.a ?? "Ok";
				aTxt.justify = Right;
				aTxt.text.dropShadow = {
					dx: 2,
					dy: 2,
					color: 0,
					alpha: 1
				};
				bg.addChild(aTxt);

				setAText = (txt) -> aTxt.text.text = txt;
			} else {
				var nextButton = new GuiXboxButton(props.a ?? "Ok", 160);
				nextButton.position = new Vector(960, 0);
				nextButton.vertSizing = Bottom;
				nextButton.horizSizing = Right;
				nextButton.gamepadAccelerator = [Settings.gamepadSettings.ok];
				nextButton.accelerators = [hxd.Key.ENTER];
				if (props.aClick != null)
					nextButton.pressedAction = (e) -> props.aClick();
				this.addChild(nextButton);
				setAText = (txt) -> nextButton.setText(txt);
			}
		}

		if (props.b != null || props.bClick != null) {
			if (showConsoleUi) {
				var bg = new GuiControl();
				bg.horizSizing = Right;
				bg.vertSizing = Top;
				bg.position = new Vector(567, 5);
				bg.extent = new Vector(500, 60);
				this.addChild(bg);

				var bImg = ResourceLoader.getResource('data/ui/xbox/pad_smallbutton_b.png', ResourceLoader.getImage, this.imageResources).toTile();

				var bBtn = new GuiButton([bImg, bImg, bImg]);
				bBtn.position = new Vector(440, 5);
				bBtn.extent = new Vector(35, 35);
				bBtn.gamepadAccelerator = [Settings.gamepadSettings.back];
				bBtn.accelerators = [hxd.Key.ESCAPE, hxd.Key.BACKSPACE];
				if (props.bClick != null)
					bBtn.pressedAction = (e) -> props.bClick();

				bg.addChild(bBtn);

				var bTxt = new GuiText(arial24);
				bTxt.position = new Vector(0 + 1, 5 + 7);
				bTxt.extent = new Vector(437, 34);
				bTxt.text.text = props.b ?? "Back";
				bTxt.justify = Right;
				bTxt.text.dropShadow = {
					dx: 2,
					dy: 2,
					color: 0,
					alpha: 1
				};
				bg.addChild(bTxt);

				setBText = (txt) -> bTxt.text.text = txt;
			} else {
				var backButton = new GuiXboxButton(props.b ?? "Back", 160);
				backButton.position = new Vector(400, 0);
				backButton.vertSizing = Bottom;
				backButton.horizSizing = Right;
				backButton.gamepadAccelerator = [Settings.gamepadSettings.back];
				backButton.accelerators = [hxd.Key.ESCAPE, hxd.Key.BACKSPACE];
				if (props.bClick != null)
					backButton.pressedAction = (e) -> props.bClick();
				this.addChild(backButton);
				setBText = (txt) -> backButton.setText(txt);
			}
		}

		if (props.x != null || props.xClick != null) {
			if (showConsoleUi) {
				var bg = new GuiControl();
				bg.horizSizing = Right;
				bg.vertSizing = Top;
				bg.position = new Vector(262, 50);
				bg.extent = new Vector(500, 60);
				this.addChild(bg);

				var xImg = ResourceLoader.getResource('data/ui/xbox/pad_button_x.png', ResourceLoader.getImage, this.imageResources).toTile();

				var xBtn = new GuiButton([xImg, xImg, xImg]);
				xBtn.position = new Vector(6, 0);
				xBtn.extent = new Vector(45, 45);
				xBtn.gamepadAccelerator = [Settings.gamepadSettings.alt1];
				xBtn.accelerators = [hxd.Key.X];
				if (props.xClick != null)
					xBtn.pressedAction = (e) -> props.xClick();

				bg.addChild(xBtn);

				var xTxt = new GuiText(arial30);
				xTxt.position = new Vector(55 + 2, 5 + 5);
				xTxt.extent = new Vector(437, 34);
				xTxt.text.text = props.x ?? "Alt 1";
				xTxt.text.dropShadow = {
					dx: 2,
					dy: 2,
					color: 0,
					alpha: 1
				};
				bg.addChild(xTxt);

				setXText = (txt) -> xTxt.text.text = txt;
			} else {
				var altButton = new GuiXboxButton(props.x ?? "Alt 1", 200);
				altButton.position = new Vector(560, 0);
				altButton.vertSizing = Bottom;
				altButton.horizSizing = Right;
				altButton.gamepadAccelerator = [Settings.gamepadSettings.alt1];
				altButton.accelerators = [hxd.Key.X];
				if (props.xClick != null)
					altButton.pressedAction = (e) -> props.xClick();
				this.addChild(altButton);
				setXText = (txt) -> altButton.setText(txt);
			}
		}

		if (props.y != null || props.yClick != null) {
			if (showConsoleUi) {
				var bg = new GuiControl();
				bg.horizSizing = Right;
				bg.vertSizing = Top;
				bg.position = new Vector(235, 5);
				bg.extent = new Vector(500, 60);
				this.addChild(bg);

				var yImg = ResourceLoader.getResource('data/ui/xbox/pad_smallbutton_y.png', ResourceLoader.getImage, this.imageResources).toTile();

				var yBtn = new GuiButton([yImg, yImg, yImg]);
				yBtn.position = new Vector(6, 5);
				yBtn.extent = new Vector(35, 35);
				yBtn.gamepadAccelerator = [Settings.gamepadSettings.alt2];
				yBtn.accelerators = [hxd.Key.Y];
				if (props.yClick != null)
					yBtn.pressedAction = (e) -> props.yClick();

				bg.addChild(yBtn);

				var yTxt = new GuiText(arial24);
				yTxt.position = new Vector(45 + 1, 5 + 7);
				yTxt.extent = new Vector(437, 34);
				yTxt.text.text = props.y ?? "Alt 2";
				yTxt.text.dropShadow = {
					dx: 2,
					dy: 2,
					color: 0,
					alpha: 1
				};
				bg.addChild(yTxt);

				setXText = (txt) -> yTxt.text.text = txt;
			} else {
				var alt2Button = new GuiXboxButton(props.y ?? "Alt 2", 220);
				alt2Button.position = new Vector(750, 0);
				alt2Button.vertSizing = Bottom;
				alt2Button.horizSizing = Right;
				alt2Button.gamepadAccelerator = [Settings.gamepadSettings.alt2];
				alt2Button.accelerators = [hxd.Key.Y];
				if (props.yClick != null)
					alt2Button.pressedAction = (e) -> props.yClick();
				this.addChild(alt2Button);
				setYText = (txt) -> alt2Button.setText(txt);
			}
		}
	}
}
