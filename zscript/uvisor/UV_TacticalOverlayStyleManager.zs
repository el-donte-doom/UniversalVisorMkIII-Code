// Discovers tactical overlay textures in loaded archives and provides ids
// and localized display names

class UV_TacticalOverlayStyleManager : UV_StyleManagerBase {

	const OVERLAYS_FOLDER = "/tactical_overlays/";

	// Old hardcoded list kept for backwards compatibility with numeric cvars in presets
	static const String legacyTacticalOverlayStyleIds[] = {
		"none", "doomguy_1", "doomguy_2", "doomguy_3", "2016",
		"master_chief", "noble_six", "emile", "mister_chief",
		"republic_commando", "sidelines", "lost_in_darkness",
		"diamond_dragon", "diamond_dragon_right", "diamond_dragon_2",
		"metroid", "dirt", "dirt_clean", "corners"
	};

	Array<String> legacyTacticalOverlayStyles;

	override void OnRegister() {
		InitLegacyStyles();
		ScanStyles("$UVISOR_TACTICAL_");
	}

	private void InitLegacyStyles() {
		for (int i = 0; i < legacyTacticalOverlayStyleIds.Size(); i++) {
			legacyTacticalOverlayStyles.Push(legacyTacticalOverlayStyleIds[i]);
		}
	}

	override bool ParseStyleLump(String origLumpPath, out String styleId) {
		String fileName;
		if (!TryParseStylePath(origLumpPath, OVERLAYS_FOLDER, true, fileName)) {
			return false;
		}
		if (fileName.Length() <= 4 || fileName.IndexOf("/") >= 0) {
			return false;
		}
		if (fileName.Mid(fileName.Length() - 4) != ".png") {
			return false;
		}

		styleId = fileName.Left(fileName.Length() - 4);
		if (styleId.Length() == 0 || styleId ~== "none") {
			return false;
		}
		return true;
	}

	ui String ResolveStyleId(String styleCvarValue) {
		return ResolveStyleIdFromLegacyList(styles, styleCvarValue, legacyTacticalOverlayStyles);
	}

	private ui String GetOverlaysGraphicsPath() {
		return GetUvisorGraphicsPath() .. "Common/Tactical_Overlays/";
	}

	override bool StyleIsAvailable(String id, int part) {
		if (id.Length() == 0 || id ~== "none") {
			return false;
		}
		return TexMan.CheckForTexture(GetOverlaysGraphicsPath() .. id .. ".png").Exists();
	}
}
