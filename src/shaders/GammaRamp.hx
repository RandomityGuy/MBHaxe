package shaders;

import h3d.shader.ScreenShader;

class GammaRamp extends ScreenShader {
	static var SRC = {
		@param var texture:Sampler2D;
		function srgbToLinear(c:Float):Float {
			return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
		}
		function linearToBt709(c:Float):Float {
			return c < 0.018 ? c * 4.5 : 1.099 * pow(c, 0.45) - 0.099;
		}
		function fragment() {
			var color = texture.get(calculatedUV);
			// Xbox 360 default display gamma: sRGB decode followed by BT.709 encode.
			pixelColor = vec4(linearToBt709(srgbToLinear(clamp(color.r, 0, 1))), linearToBt709(srgbToLinear(clamp(color.g, 0, 1))),
				linearToBt709(srgbToLinear(clamp(color.b, 0, 1))), 1);
		}
	};

	public function new(texture) {
		super();
		this.texture = texture;
	}
}
