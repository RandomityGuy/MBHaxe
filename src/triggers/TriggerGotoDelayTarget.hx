package triggers;

import src.PathedInterior;
import mis.MissionElement.MissionElementTrigger;
import src.TimeState;
import src.MarbleWorld;
import triggers.MustChangeTrigger.IPathedInteriorTrigger;

class TriggerGotoDelayTarget extends Trigger implements IPathedInteriorTrigger {
	var interiors:Array<PathedInterior>;

	public function new(element:MissionElementTrigger, level:MarbleWorld) {
		super(element, level);
		this.interiors = [];
	}

	public function addInterior(interior:PathedInterior) {
		this.interiors.push(interior);
	}

	public override function onMarbleEnter(marble:src.Marble, time:TimeState) {
		for (interior in this.interiors) {
			interior.setTargetTime(time, interior.delayTargetTime);
		}
	}
}
