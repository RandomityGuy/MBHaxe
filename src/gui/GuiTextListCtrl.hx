package gui;

import src.Gamepad;
import hxd.Key;
import h2d.Flow;
import h3d.Engine;
import h2d.Tile;
import h2d.Bitmap;
import h3d.mat.Texture;
import shaders.GuiClipFilter;
import h2d.Graphics;
import gui.GuiControl.MouseState;
import h2d.Scene;
import h2d.Text;
import h2d.Font;
import src.MarbleGame;
import src.Settings;

class GuiTextListCtrl extends GuiControl {
	public var texts:Array<String>;
	public var onSelectedFunc:Int->Void;

	var font:Font;
	var textObjs:Array<Text>;
	var g:Graphics;
	var _prevSelected:Int = -1;

	public var selectedColor:Int = 0x206464;
	public var selectedFillColor:Int = 0xC8C8C8;
	public var textColor:Int = 0;

	public var textYOffset:Int = 0;

	public var scroll:Float = 0;

	public var scrollable:Bool = false;

	var usedGamepad:Bool = false;

	var flow:Flow;

	public function new(font:Font, texts:Array<String>, textColor:Int = 0) {
		super();
		this.font = font;
		this.texts = texts;
		this.textObjs = [];
		this.textColor = textColor;
		for (text in texts) {
			var tobj = new Text(font);
			tobj.text = text;
			tobj.textColor = textColor;
			textObjs.push(tobj);
		}
		this.g = new Graphics();
	}

	public function setTexts(texts:Array<String>) {
		var renderRect = this.getRenderRectangle();
		for (textObj in this.textObjs) {
			textObj.remove();
		}
		this.textObjs = [];
		for (text in texts) {
			var tobj = new Text(font);
			tobj.text = text;
			tobj.textColor = textColor;
			textObjs.push(tobj);

			if (this.scrollable) {
				if (this.flow.contains(tobj))
					this.flow.removeChild(tobj);

				this.flow.addChild(tobj);

				this.flow.getProperties(tobj).isAbsolute = true;
			}
		}
		this.texts = texts;
		this._prevSelected = -1;
		if (this.onSelectedFunc != null)
			this.onSelectedFunc(-1);

		redrawSelectionRect(renderRect);

		for (i in 0...textObjs.length) {
			var text = textObjs[i];
			text.setPosition(Math.floor((!scrollable ? renderRect.position.x : 0) + 5),
				Math.floor((!scrollable ? renderRect.position.y : 0) + (i * (text.font.size + 4) + 5 + textYOffset * Settings.uiScale - this.scroll)));

			if (_prevSelected == i) {
				text.textColor = selectedColor;
			}
		}
	}

	public override function render(scene2d:Scene) {
		var renderRect = this.getRenderRectangle();
		var htr = this.getHitTestRect();

		if (scene2d.contains(g))
			scene2d.removeChild(g);
		scene2d.addChild(g);
		g.setPosition(renderRect.position.x, renderRect.position.y - this.scroll);

		if (scrollable) {
			this.flow = new Flow();

			this.flow.maxWidth = cast htr.extent.x;
			this.flow.maxHeight = cast htr.extent.y;
			this.flow.multiline = true;
			this.flow.layout = Stack;
			this.flow.overflow = FlowOverflow.Hidden;
			if (scene2d.contains(this.flow))
				scene2d.removeChild(this.flow);

			scene2d.addChild(this.flow);

			this.flow.setPosition(htr.position.x, htr.position.y);
		}

		for (i in 0...textObjs.length) {
			var text = textObjs[i];
			if (!scrollable) {
				if (scene2d.contains(text))
					scene2d.removeChild(text);
				scene2d.addChild(text);
			} else {
				if (this.flow.contains(text))
					this.flow.removeChild(text);
				this.flow.addChild(text);

				this.flow.getProperties(text).isAbsolute = true;
			}

			text.setPosition(Math.floor((!scrollable ? renderRect.position.x : 0) + 5),
				Math.floor((!scrollable ? renderRect.position.y : 0) + (i * (text.font.size + 4) + 5 + textYOffset * Settings.uiScale - this.scroll)));

			if (_prevSelected == i) {
				text.textColor = selectedColor;
			}
		}

		redrawSelectionRect(htr);
		super.render(scene2d);
	}

	public function calculateFullHeight() {
		return (this.texts.length * (font.size + 4));
	}

	public override function dispose() {
		super.dispose();
		for (text in textObjs) {
			text.remove();
		}
		this.g.remove();
		if (this.scrollable) {
			this.flow.remove();
		}
	}

	public override function onRemove() {
		super.onRemove();
		for (text in textObjs) {
			if (MarbleGame.canvas.scene2d.contains(text)) {
				MarbleGame.canvas.scene2d.removeChild(text); // Refresh "layer"
			}
		}
		if (MarbleGame.canvas.scene2d.contains(g))
			MarbleGame.canvas.scene2d.removeChild(g);

		if (this.scrollable) {
			if (MarbleGame.canvas.scene2d.contains(this.flow))
				MarbleGame.canvas.scene2d.removeChild(this.flow);
		}
	}

	public override function onMouseMove(mouseState:MouseState) {
		var mousePos = mouseState.position;
		var renderRect = this.getRenderRectangle();
		var yStart = renderRect.position.y;
		var dy = mousePos.y - yStart;
		var hoverIndex = Math.floor((dy + this.scroll) / (font.size + 4));
		if (hoverIndex >= this.texts.length) {
			hoverIndex = -1;
		}

		// Update the texts
		for (i in 0...textObjs.length) {
			var selected = i == hoverIndex || i == this._prevSelected;
			var text = textObjs[i];
			text.textColor = selected ? selectedColor : textColor;
			// fill color = 0xC8C8C8
		}
		// obviously in renderRect
	}

	public override function onMouseLeave(mouseState:MouseState) {
		for (i in 0...textObjs.length) {
			if (i == this._prevSelected)
				continue;
			var text = textObjs[i];
			text.textColor = textColor;
			// fill color = 0xC8C8C8
		}
	}

	public override function onMousePress(mouseState:MouseState) {
		super.onMousePress(mouseState);

		var mousePos = mouseState.position;
		var renderRect = this.getRenderRectangle();
		var yStart = renderRect.position.y;
		var dy = mousePos.y - yStart;
		var selectedIndex = Math.floor((dy + this.scroll) / (font.size + 4));
		if (selectedIndex >= this.texts.length) {
			selectedIndex = -1;
		}
		if (_prevSelected != selectedIndex) {
			_prevSelected = selectedIndex;

			redrawSelectionRect(renderRect);
		}

		if (onSelectedFunc != null) {
			onSelectedFunc(selectedIndex);
		}
	}

	function redrawSelectionRect(renderRect:Rect) {
		if (_prevSelected != -1) {
			g.clear();
			g.beginFill(selectedFillColor);

			// Check if we are between the top and bottom, render normally in that case
			var topY = 2 + (_prevSelected * (font.size + 4)) + g.y;
			var bottomY = 2 + (_prevSelected * (font.size + 4)) + g.y + font.size + 4;
			var topRectY = renderRect.position.y;
			var bottomRectY = renderRect.position.y + renderRect.extent.y;

			if (topY >= topRectY && bottomY <= bottomRectY)
				g.drawRect(0, 5 + (_prevSelected * (font.size + 4)) - 3, renderRect.extent.x, font.size + 4);
			// We need to do math the draw the partially visible top selected
			if (topY <= topRectY && bottomY >= topRectY) {
				g.drawRect(0, this.scroll, renderRect.extent.x, topY + font.size + 4 - renderRect.position.y);
			}
			// Same for the bottom
			if (topY <= bottomRectY && bottomY >= bottomRectY) {
				g.drawRect(0, this.scroll
					+ renderRect.extent.y
					- font.size
					- 4
					+ (topY + font.size + 4 - bottomRectY), renderRect.extent.x,
					renderRect.position.y
					+ renderRect.extent.y
					- (topY));
			}
			g.endFill();
		} else {
			g.clear();
		}
	}

	public override function onScroll(scrollX:Float, scrollY:Float) {
		super.onScroll(scrollX, scrollY);
		var renderRect = this.getRenderRectangle();

		this.scroll = scrollY;
		var hittestrect = this.getHitTestRect();
		for (i in 0...textObjs.length) {
			var text = textObjs[i];
			text.y = Math.floor((i * (text.font.size + 4) + 5 + textYOffset * Settings.uiScale - scrollY));
			g.y = renderRect.position.y - scrollY;
		}
		redrawSelectionRect(hittestrect);
	}

	public function getScrollPercentage() {
		var viewportHeight = this.getHitTestRect().extent.y;
		var fullHeight = this.calculateFullHeight();
		var scrollRange = fullHeight - viewportHeight;
		if (scrollRange <= 0)
			return 0.0;

		var uiScale = Settings.uiScale;
		var scrollExtentY = viewportHeight - 34 * uiScale;
		var scrollBarDenom = fullHeight * uiScale - 34 * uiScale;
		if (scrollExtentY <= 0 || scrollBarDenom <= 0)
			return Math.max(0, Math.min(1, this.scroll / scrollRange));

		var scrollBarYSize = scrollExtentY * scrollExtentY / scrollBarDenom;
		var maxParentScrollY = scrollExtentY - scrollBarYSize * uiScale;
		if (maxParentScrollY <= 0)
			return Math.max(0, Math.min(1, this.scroll / scrollRange));

		var maxChildScroll = maxParentScrollY * fullHeight / viewportHeight;
		if (maxChildScroll <= 0)
			return 0.0;

		var maxParentScrollYClamped = viewportHeight - viewportHeight * viewportHeight / fullHeight;
		var maxScrollPercentage = maxParentScrollYClamped / maxParentScrollY;

		return Math.max(0, Math.min(maxScrollPercentage, this.scroll / maxChildScroll));
	}

	public override function update(dt:Float, mouseState:MouseState) {
		super.update(dt, mouseState);

		var ps = _prevSelected;

		if (Key.isPressed(Key.DOWN) || Gamepad.isPressed(["dpadDown"]) || (Gamepad.getAxis('analogY') > 0.75 && !usedGamepad)) {
			_prevSelected++;
			if (_prevSelected >= this.texts.length) {
				_prevSelected = 0;
			}
		}
		if (Key.isPressed(Key.UP) || Gamepad.isPressed(["dpadUp"]) || (Gamepad.getAxis('analogY') < -0.75 && !usedGamepad)) {
			_prevSelected--;
			if (_prevSelected < 0) {
				_prevSelected = this.texts.length - 1;
			}
		}

		if (ps != _prevSelected) {
			// check if we need to scroll
			var y = 2 * Settings.uiScale + (_prevSelected * (font.size + 4 * Settings.uiScale)) + g.y;

			var renderRect = this.getRenderRectangle();
			redrawSelectionRect(renderRect);
			if (onSelectedFunc != null) {
				onSelectedFunc(_prevSelected);
			}

			var hittestrect = this.getHitTestRect();

			if (y < 0) {
				// Scroll up
				this.scroll = (font.size + 4 * Settings.uiScale) * _prevSelected;
				this.onScroll(0, this.scroll);
			} else if (y + font.size + 4 * Settings.uiScale > hittestrect.extent.y) {
				// Scroll down
				this.scroll = (font.size + 4 * Settings.uiScale) * _prevSelected;
				this.onScroll(0, this.scroll);
			}

			// Update the texts
			for (i in 0...textObjs.length) {
				var selected = i == this._prevSelected;
				var text = textObjs[i];
				text.textColor = selected ? selectedColor : textColor;
				// fill color = 0xC8C8C8
			}
		}

		if (Math.abs(Gamepad.getAxis('analogY')) > 0.75)
			usedGamepad = true;
		else
			usedGamepad = false;
	}
}
