// Discovers helmet style folders in loaded archives and provides style ids,
// texture checks for each part and localized display names

class UV_HelmetStyleManager : UV_StyleManagerBase {

	const HELMETS_FOLDER = "/helmets/";
	
	// Old hardcoded style lists kept for backwards compatibility with old numeric cvars in presets
	static const String legacyTopStyleIds[] = {
		"none", "Classic", "MkII", "Dark_Ages", "Republic_Commando",
		"Space_Marine", "Simple", "Simple_No_Top_Middle", "Metroid",
		"Plain_Glass", "Hood"
	};
	static const String legacyBottomStyleIds[] = {
		"none", "Classic", "MkII", "Dark_Ages", "Space_Marine",
		"Simple", "Classic_Top_As_Bottom", "Plain_Glass"
	};
	static const String legacyCornersStyleIds[] = {
		"none", "Classic", "MkII", "Dark_Ages", "Republic_Commando",
		"Space_Marine", "Simple", "Metroid"
	};
	static const String legacySideStyleIds[] = {
		"none", "Plain_Glass"
	};

	Array<String> legacyTopStyles;
	Array<String> legacyBottomStyles;
	Array<String> legacyCornersStyles;
	Array<String> legacySideStyles;
	
	override void OnRegister() {
		InitLegacyStyles();
		ScanStyles("$UVISOR_STYLE_");
	}

	private void InitLegacyStyles() {
		for (int i = 0; i < legacyTopStyleIds.Size(); i++) legacyTopStyles.Push(legacyTopStyleIds[i]);
		for (int i = 0; i < legacyBottomStyleIds.Size(); i++) legacyBottomStyles.Push(legacyBottomStyleIds[i]);
		for (int i = 0; i < legacyCornersStyleIds.Size(); i++) legacyCornersStyles.Push(legacyCornersStyleIds[i]);
		for (int i = 0; i < legacySideStyleIds.Size(); i++) legacySideStyles.Push(legacySideStyleIds[i]);
	}

	override bool ParseStyleLump(String origLumpPath, out String styleId) {
		String folderAndFile;
		if (!TryParseStylePath(origLumpPath, HELMETS_FOLDER, false, folderAndFile)) {
			return false;
		}
		int slashIndex = folderAndFile.IndexOf("/");
		if (slashIndex <= 0) {
			return false;
		}

		styleId = folderAndFile.Left(slashIndex);
		String fileName = folderAndFile.Mid(slashIndex + 1);
		if (styleId.Length() == 0 || fileName.Length() == 0) {
			return false;
		}

		return true;
	}
	
	ui String ResolveStyleId(Array<UV_Style> styleList, String styleCvarValue, int part) {
		switch (part) {
			case UV_HudVisorDraw.PART_TOP:
				return ResolveStyleIdFromLegacyList(styleList, styleCvarValue, legacyTopStyles);
			case UV_HudVisorDraw.PART_BOTTOM:
				return ResolveStyleIdFromLegacyList(styleList, styleCvarValue, legacyBottomStyles);
			case UV_HudVisorDraw.PART_CORNER:
				return ResolveStyleIdFromLegacyList(styleList, styleCvarValue, legacyCornersStyles);
			case UV_HudVisorDraw.PART_SIDE:
				return ResolveStyleIdFromLegacyList(styleList, styleCvarValue, legacySideStyles);
		}
		return "none";
	}

	private ui String GetHelmetGraphicsPath() {
		return GetUvisorGraphicsPath() .. "Helmets/";
	}

	override bool StyleIsAvailable(String id, int part) {
		if (id.Length() == 0 || id ~== "none") {
			return false;
		}
		String basePath = GetHelmetGraphicsPath() .. id .. "/";
		switch (part) {
			case UV_HudVisorDraw.PART_TOP:
				return TexMan.CheckForTexture(basePath .. "Piece_Top.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glass_Top.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glow_Top.png").Exists();
			case UV_HudVisorDraw.PART_BOTTOM:
				return TexMan.CheckForTexture(basePath .. "Piece_Bottom.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glass_Bottom.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glow_Bottom.png").Exists();
			case UV_HudVisorDraw.PART_CORNER:
				return TexMan.CheckForTexture(basePath .. "Piece_Corner_Left.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Piece_Corner_Right.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glass_Corner_Left.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glass_Corner_Right.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glow_Corner_Left.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glow_Corner_Right.png").Exists();
			case UV_HudVisorDraw.PART_SIDE:
				return TexMan.CheckForTexture(basePath .. "Piece_Side_Left.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Piece_Side_Right.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glow_Side_Left.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glow_Side_Right.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glass_Side_Left.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glass_Side_Right.png").Exists();
		}
		return false;
	}
}

class UV_Style  {
	String id; // folder name or overlay file name
	String styleNameKey;
}
