package triggers;

import src.PathedInterior;
import mis.MissionElement.MissionElementTrigger;
import src.TimeState;
import mis.MisParser;
import src.MarbleWorld;

interface IPathedInteriorTrigger {
	function addInterior(interior:PathedInterior):Void;
}

class MustChangeTrigger extends Trigger implements IPathedInteriorTrigger {
	var interiors:Array<PathedInterior> = [];

	public function new(element:MissionElementTrigger, level:MarbleWorld) {
		super(element, level);
	}

	public function addInterior(interior:PathedInterior) {
		this.interiors.push(interior);
	}

	public override function onMarbleEnter(marble:src.Marble, time:TimeState) {
		var delayField = this.element.fields.get("delaytargettime");
		if (delayField != null && delayField[0] != "" && delayField[0] != "0")
			for (interior in this.interiors) {
				interior.delayTargetTime = MisParser.parseNumber(delayField[0]) / 1000;
			}

		var ttime = MisParser.parseNumber(this.element.targettime);
		if (ttime > 0)
			ttime /= 1000;
		for (interior in this.interiors) {
			interior.setTargetTime(time, ttime);
		}
		if (this.element.instant == "1") {
			if (this.element.icontinuetottime != null && this.element.icontinuetottime != "0") {
				// Absolutely strange, and not sure if it's even a thing in MBG, but is implement nonetheless.
				for (interior in this.interiors) {
					interior.currentTime = interior.targetTime;
					interior.targetTime = MisParser.parseNumber(this.element.icontinuetottime) / 1000;
				}
			}
		}
		// this.level.replay.recordMarbleEnter(this);
	}
}
