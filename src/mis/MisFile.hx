package mis;

import mis.MissionElement.MissionElementSimGroup;
import src.ParticleSystem.ParticleEmitterOptions;

@:publicFields
class MisFile {
	var root:MissionElementSimGroup;

	/** The custom marble attributes overrides specified in the file. */
	var marbleAttributes:Map<String, String>;

	var activatedPackages:Array<String>;

	var customParticles:Map<String, ParticleEmitterOptions>;

	public function new() {}
}
