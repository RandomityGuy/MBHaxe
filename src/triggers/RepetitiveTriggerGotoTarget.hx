package triggers;

import src.PathedInterior;
import mis.MissionElement.MissionElementTrigger;
import src.TimeState;
import mis.MisParser;
import src.Marble;
import src.MarbleWorld;
import triggers.MustChangeTrigger.IPathedInteriorTrigger;

class RepetitiveTriggerGotoTarget extends Trigger implements IPathedInteriorTrigger {
	public var enterCount:Int = 0;
	public var triggered:Bool = false;

	var interiors:Array<PathedInterior>;

	public function new(element:MissionElementTrigger, level:MarbleWorld) {
		super(element, level);
		this.interiors = [];
	}

	public override function reset() {
		super.reset();
		this.triggered = false;
		this.enterCount = 0;
	}

	public function addInterior(interior:PathedInterior) {
		this.interiors.push(interior);
	}

	public override function onMarbleEnter(marble:Marble, time:TimeState) {
		var numTimesToTriggerField = this.element.fields.get("numtimestotrigger");
		var numTimesToTrigger = numTimesToTriggerField != null ? MisParser.parseNumber(numTimesToTriggerField[0]) : 0;
		var triggerOnceField = this.element.fields.get("triggeronce");
		var triggerOnce = triggerOnceField == null || MisParser.parseBoolean(triggerOnceField[0]);
		var numTimesToRepeatField = this.element.fields.get("numtimestorepeat");
		var numTimesToRepeat = numTimesToRepeatField != null ? Std.int(MisParser.parseNumber(numTimesToRepeatField[0])) : 0;

		var count = ++this.enterCount;

		if (count < numTimesToTrigger)
			return;
		if (triggerOnce && count > numTimesToTrigger)
			return;
		if (this.triggered && numTimesToRepeat != 0 && (count - numTimesToTrigger) % numTimesToRepeat != 0)
			return;

		var delayField = this.element.fields.get("delaytargettime");
		if (delayField != null && delayField[0] != "")
			for (interior in this.interiors) {
				interior.delayTargetTime = MisParser.parseNumber(delayField[0]) / 1000;
			}

		var targetTimeField = this.element.fields.get("targettime");
		var targetTime = targetTimeField != null ? MisParser.parseNumber(targetTimeField[0]) : 999999;
		if (targetTime > 0)
			targetTime /= 1000;
		for (interior in this.interiors) {
			interior.setTargetTime(time, targetTime);
		}
		this.triggered = true;
	}
}
