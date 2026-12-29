package gui;

import h3d.Vector;
import src.Settings;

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

		this.position = new Vector(0, 590);
		this.extent = new Vector(640, 200);
		this.horizSizing = Width;
		this.vertSizing = Bottom;

		if (props.a != null || props.aClick != null) {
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

		if (props.b != null || props.bClick != null) {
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

		if (props.x != null || props.xClick != null) {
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

		if (props.y != null || props.yClick != null) {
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
