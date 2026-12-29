package gui;

import h2d.Tile;
import hxd.BitmapData;
import h2d.filter.DropShadow;
import src.Settings;
import hxd.res.BitmapFont;
import h3d.Vector;
import src.ResourceLoader;
import src.MarbleGame;
import src.Gamepad;

class EnterNameDlg extends GuiImage {
	public function new() {
		var res = ResourceLoader.getImage("data/ui/xbox/roundedBG.png").resource.toTile();
		super(res);
		this.horizSizing = Width;
		this.vertSizing = Height;
		this.position = new Vector();
		this.extent = new Vector(640, 480);

		var arial14fontdata = ResourceLoader.getFileEntry("data/font/Arial Bold.fnt");
		var arial14b = new BitmapFont(arial14fontdata.entry);
		@:privateAccess arial14b.loader = ResourceLoader.loader;
		var arial14 = arial14b.toSdfFont(cast 21 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);

		var yesNoFrame = new GuiImage(ResourceLoader.getResource("data/ui/xbox/popupGUI.png", ResourceLoader.getImage, this.imageResources).toTile());
		yesNoFrame.horizSizing = Center;
		yesNoFrame.vertSizing = Center;
		yesNoFrame.position = new Vector(70, 30);
		yesNoFrame.extent = new Vector(512, 400);
		this.addChild(yesNoFrame);

		var text = "Enter your name";

		var yesNoText = new GuiMLText(arial14, null);
		yesNoText.position = new Vector(103, 85);
		yesNoText.extent = new Vector(313, 186);
		yesNoText.text.text = text;
		yesNoText.text.textColor = 0xEBEBEB;
		yesNoFrame.addChild(yesNoText);

		var textFrame = new GuiControl();
		textFrame.position = new Vector(33, 107);
		textFrame.extent = new Vector(232, 40);
		textFrame.horizSizing = Center;
		yesNoFrame.addChild(textFrame);

		var textInput = new GuiTextInput(arial14);
		textInput.position = new Vector(6, 5);
		textInput.extent = new Vector(216, 40);
		textInput.horizSizing = Width;
		textInput.vertSizing = Height;
		textInput.text.textColor = 0xEBEBEB;
		textInput.setCaretColor(0xEBEBEB);
		textInput.text.selectionColor.setColor(0x8DFF8D);
		textInput.text.selectionTile = h2d.Tile.fromColor(0x88BCEE, 0, hxd.Math.ceil(textInput.text.font.lineHeight));
		textFrame.addChild(textInput);

		textInput.text.text = Settings.highscoreName == "" ? "Player Name" : Settings.highscoreName;
		// textInput.text.onFocus = (e) -> {
		// 	dlg.vertSizing = Bottom;
		// 	dlg.position = new Vector(110, 56);
		// 	dlg.render(MarbleGame.canvas.scene2d);
		// }
		// textInput.text.onFocusLost = (e) -> {
		// 	dlg.vertSizing = Center;
		// 	dlg.position = new Vector(110, 112);
		// 	dlg.render(MarbleGame.canvas.scene2d);
		// }

		var showConsoleUi = Settings.optionsSettings.uiStyle == 2 || (Settings.optionsSettings.uiStyle == 0 && Gamepad.gamepadConnected);

		if (showConsoleUi) {
			var arial30 = arial14b.toSdfFont(cast 25 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);
			var arial24 = arial14b.toSdfFont(cast 20 * Settings.uiScale, h2d.Font.SDFChannel.MultiChannel);

			var aImg = ResourceLoader.getResource('data/ui/xbox/pad_button_a.png', ResourceLoader.getImage, this.imageResources).toTile();

			var aBtn = new GuiButton([aImg, aImg, aImg]);
			aBtn.position = new Vector(355, 288);
			aBtn.extent = new Vector(45, 45);
			aBtn.gamepadAccelerator = [Settings.gamepadSettings.ok];
			aBtn.accelerators = [hxd.Key.ENTER];
			aBtn.pressedAction = (e) -> {
				Settings.highscoreName = textInput.text.text.substr(0, 15); // Max 15 pls
				Settings.save();
				MarbleGame.canvas.setContent(new MultiplayerGui());
			}

			yesNoFrame.addChild(aBtn);

			var aTxt = new GuiText(arial30);
			aTxt.position = new Vector(-81 + 2, 293 + 5);
			aTxt.extent = new Vector(437, 34);
			aTxt.text.text = "Ok";
			aTxt.justify = Right;
			aTxt.text.dropShadow = {
				dx: 2,
				dy: 2,
				color: 0,
				alpha: 1
			};
			yesNoFrame.addChild(aTxt);

			var bImg = ResourceLoader.getResource('data/ui/xbox/pad_smallbutton_b.png', ResourceLoader.getImage, this.imageResources).toTile();

			var bBtn = new GuiButton([bImg, bImg, bImg]);
			bBtn.position = new Vector(388, 258);
			bBtn.extent = new Vector(35, 35);
			bBtn.gamepadAccelerator = [Settings.gamepadSettings.back];
			bBtn.accelerators = [hxd.Key.ESCAPE, hxd.Key.BACKSPACE];
			bBtn.pressedAction = (e) -> {
				MarbleGame.canvas.setContent(new MultiplayerGui());
			};

			yesNoFrame.addChild(bBtn);

			var bTxt = new GuiText(arial24);
			bTxt.position = new Vector(-48 + 1, 248 + 5 + 12);
			bTxt.extent = new Vector(437, 34);
			bTxt.text.text = "Cancel";
			bTxt.justify = Right;
			bTxt.text.dropShadow = {
				dx: 2,
				dy: 2,
				color: 0,
				alpha: 1
			};
			yesNoFrame.addChild(bTxt);
		} else {
			var okButton = new GuiXboxButton("Ok", 120);
			okButton.position = new Vector(211, 248);
			okButton.extent = new Vector(120, 94);
			okButton.vertSizing = Top;
			okButton.accelerators = [hxd.Key.ENTER];
			okButton.gamepadAccelerator = [Settings.gamepadSettings.ok];
			okButton.pressedAction = (sender) -> {
				Settings.highscoreName = textInput.text.text.substr(0, 15); // Max 15 pls
				Settings.save();
				MarbleGame.canvas.setContent(new MultiplayerGui());
			}
			yesNoFrame.addChild(okButton);

			var cancelButton = new GuiXboxButton("Cancel", 120);
			cancelButton.position = new Vector(321, 248);
			cancelButton.extent = new Vector(120, 94);
			cancelButton.vertSizing = Top;
			cancelButton.accelerators = [hxd.Key.ENTER];
			cancelButton.gamepadAccelerator = [Settings.gamepadSettings.ok];
			cancelButton.pressedAction = (sender) -> {
				MarbleGame.canvas.setContent(new MultiplayerGui());
			}
			yesNoFrame.addChild(cancelButton);
		}
	}
}
