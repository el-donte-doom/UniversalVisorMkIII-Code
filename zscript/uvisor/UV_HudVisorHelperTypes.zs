// Supporting data and helper classes for UV_HudVisorDraw

class UV_BloodSplash {

	double fadeInTicker;
	double fadeOutTicker;
	int texIndex;
	Color bColor;
	double alpha;
	double prevAlpha;
	vector2 origCoords;
	vector2 coordinates;
	vector2 prevCoordinates;
	vector2 fullSize;
	vector2 size;
	vector2 prevSize;
}

class UV_AmmoData {
	
	string weaponClassName;
	string ammo1_ClassName;
	string ammo2_ClassName;
	int am1amt;
	int am2amt;
	int am1max;
	int am2max;
}

class UV_BloodColorCacheEntry {
	
	name actorClassName;
    Color col;
    bool valid;
}

class UV_DynamicLightAccumulator {
	Vector3 point;
	Vector3 playerViewDirection;
	double totalBrightness;
	Vector3 colorSum;

	void Reset(Vector3 targetPoint, Vector3 viewDirection) {
		point = targetPoint;
		playerViewDirection = viewDirection;
		totalBrightness = 0.0;
		colorSum = (0.0, 0.0, 0.0);
	}

	void AddSample(Vector3 lightPos, double effectiveRadius, Vector3 lightColor, double directionAttenuation) {
		Vector3 toLightDelta = lightPos - point;
		double distanceSquared = toLightDelta.LengthSquared();
		if (distanceSquared != distanceSquared || effectiveRadius != effectiveRadius)
			return;
		if (effectiveRadius <= 0.0 || distanceSquared >= effectiveRadius * effectiveRadius)
			return;
		if (directionAttenuation != directionAttenuation)
			return;

		double distanceToLight = sqrt(distanceSquared);
		double distanceAttenuation = 1.0 - (distanceToLight / effectiveRadius);
		double finalAttenuation = distanceAttenuation * directionAttenuation;

		// How far off the player's view this light is (0 to 180 degrees if strictly behind)
		// A light exactly at the player's position has no direction; treat it as full-facing
		Vector3 toLight = playerViewDirection;
		if (distanceToLight > 0.0001) {
			toLight = toLightDelta * (1.0 / distanceToLight);
        }
		double cosViewAngle = Clamp(playerViewDirection dot toLight, -1.0, 1.0);
		double angleDegrees = acos(cosViewAngle);
		if (angleDegrees != angleDegrees) {
			angleDegrees = 0.0;
        }

		// Full influence up to 65 degrees, then fades to 0 (up to 180 degrees)
		double behindness = UV_SmallUtils.Smoothstep(75.0, 180.0, angleDegrees);

		// Soft floor, so HUD never goes fully black
		double brightnessFacing = 0.35 + 0.75 * (1.0 - behindness);
		// Color fades harder, behind the player it's basically gone
		double colorFacing = 0.15 + 0.92 * (1.0 - behindness) ** 1.8;

		// Average (not max/sum) so colored lights aren't underweighted vs white
		double averageIntensity = (lightColor.X + lightColor.Y + lightColor.Z) / 3.0;

		// Facing applied per-light - front lights contribute fully, back ones barely
		totalBrightness += averageIntensity * finalAttenuation * brightnessFacing;

		colorSum.X += lightColor.X * finalAttenuation * colorFacing;
		colorSum.Y += lightColor.Y * finalAttenuation * colorFacing;
		colorSum.Z += lightColor.Z * finalAttenuation * colorFacing;
	}
}
