package shapes;

import mis.MissionElement.MissionElementStaticShape;
import src.DtsObject;

class Glass extends DtsObject {
	public function new(element:MissionElementStaticShape) {
		super();

		var datablockLowercase = element.datablock.toLowerCase();
		switch (datablockLowercase) {
			case "glass_3shape":
			case "glass_3shape_mbu":
				this.dtsPath = "data/shapes/glass/3x3.dts";
			case "glass_6shape":
			case "glass_6shape_mbu":
				this.dtsPath = "data/shapes/glass/6x3.dts";
			case "glass_9shape":
			case "glass_9shape_mbu":
				this.dtsPath = "data/shapes/glass/9x3.dts";
			case "glass_12shape":
			case "glass_12shape_mbu":
				this.dtsPath = "data/shapes/glass/12x3.dts";
			case "glass_15shape":
			case "glass_15shape_mbu":
				this.dtsPath = "data/shapes/glass/15x3.dts";
			case "glass_18shape":
			case "glass_18shape_mbu":
				this.dtsPath = "data/shapes/glass/18x3.dts";
		}

		this.isCollideable = true;
		this.useInstancing = true;

		this.identifier = datablockLowercase;
	}
}
