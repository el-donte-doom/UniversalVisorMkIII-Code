// Discovers helmet style folders in loaded archives and provides style ids,
// texture checks for each part and localized display names

class UV_HelmetStyleManager : StaticEventHandler {

	const HELMETS_FOLDER = "/helmets/";
	const HIGH_RES_FOLDER = "graphics/uvisor/high_res";
	const MED_RES_FOLDER = "graphics/uvisor/med_res";
	const LOW_RES_FOLDER = "graphics/uvisor/low_res";
	
	// Old hardcoded style lists kept for backwards compatibility with old numeric cvars in presets
	static const String legacyTopStyles[] = {
		"none", "Classic", "MkII", "Dark_Ages", "Republic_Commando",
		"Space_Marine", "Simple", "Simple_No_Top_Middle", "Metroid",
		"Plain_Glass", "Hood"
	};
	static const String legacyBottomStyles[] = {
		"none", "Classic", "MkII", "Dark_Ages", "Space_Marine",
		"Simple", "Classic_Top_As_Bottom", "Plain_Glass"
	};
	static const String legacyCornersStyles[] = {
		"none", "Classic", "MkII", "Dark_Ages", "Republic_Commando",
		"Space_Marine", "Simple", "Metroid"
	};
	static const String legacySideStyles[] = {
		"none", "Plain_Glass"
	};
	
	Array<UV_HelmetStyle> styles;
	
	
	override void OnRegister() {
		Scan();
		SortStyles(); // alphabetically
	}
	
	private void Scan() {
		int numLumps = Wads.GetNumLumps();
		for (int i = 0; i < numLumps; i++) {
			String origLumpPath = Wads.GetLumpFullName(i);
			String folderName;
			if (!ParseHelmetLump(origLumpPath, folderName)) {
				continue;
			}
			GetOrCreateStyle(folderName);
		}
	}

	private bool ParseHelmetLump(String origLumpPath, out String folderName) {
		if (origLumpPath.Length() == 0) {
			return false;
		}
		String lowerLumpPath = origLumpPath.MakeLower(); // GetLumpFullName() already returns lower, so just in case
		
		int helmetsStringIndex = lowerLumpPath.IndexOf(HELMETS_FOLDER);
		if (helmetsStringIndex < 0) {
			return false;
		}
		String texResPrefix = lowerLumpPath.Left(helmetsStringIndex);
		if (texResPrefix != HIGH_RES_FOLDER
				&& texResPrefix != MED_RES_FOLDER
				&& texResPrefix != LOW_RES_FOLDER) {
			return false;
		}

		String folderAndFile = lowerLumpPath.Mid(helmetsStringIndex + HELMETS_FOLDER.length());
		int slashIndex = folderAndFile.IndexOf("/");
		if (slashIndex <= 0) {
			return false;
		}

		folderName = folderAndFile.Left(slashIndex);
		String fileName = folderAndFile.Mid(slashIndex + 1);
		if (folderName.Length() == 0 || fileName.Length() == 0) {
			return false;
		}

		return true;
	}
	
	private UV_HelmetStyle GetOrCreateStyle(String folderName) {
		for (int i = 0; i < styles.Size(); i++) {
			if (styles[i].id ~== folderName) {
				return styles[i];
			}
		}
		UV_HelmetStyle style = new("UV_HelmetStyle");
		style.id = folderName;
		style.styleNameKey = "$UVISOR_STYLE_" .. folderName.MakeUpper(); // convention for language.txt
		style.displayedName = folderName; // fallback if the language entry is missing
		styles.Push(style);
		return style;
	}
	
	private void SortStyles() {
		for (int i = 1; i < styles.Size(); i++) {
			UV_HelmetStyle currentStyle = styles[i];
			int j = i - 1;
			while (j >= 0 && UV_SmallUtils.CompareNoCase(styles[j].displayedName, currentStyle.displayedName) > 0) {
				styles[j + 1] = styles[j];
				j--;
			}
			styles[j + 1] = currentStyle;
		}
	}
	
	ui String ResolveStyleId(Array<UV_HelmetStyle> styleList, String styleCvarValue, int part) {
		if (!styleList || styleList.Size() == 0 || styleCvarValue.Length() == 0) {
			return "none";
		}
		if (UV_SmallUtils.IsNumeric(styleCvarValue)) {
			String styleId = LegacyIndexToStyleId(part, styleCvarValue.ToInt(10));
			if (styleId.Length() > 0) {
				styleId = styleId.MakeLower();
				return styleId;
			}
		}
		if (IndexOfStyleId(styleList, styleCvarValue) >= 0) {
			return styleCvarValue;
		}
		return "none";
	}
	
	private ui String LegacyIndexToStyleId(int part, int index) {
		if (index < 0) {
			return "";
		}
		switch (part) {
			case UV_HudVisorDraw.PART_TOP:
				if (index < legacyTopStyles.Size()) {
					return legacyTopStyles[index];
				}
				break;
			case UV_HudVisorDraw.PART_BOTTOM:
				if (index < legacyBottomStyles.Size()) {
					return legacyBottomStyles[index];
				}
				break;
			case UV_HudVisorDraw.PART_CORNER:
				if (index < legacyCornersStyles.Size()) {
					return legacyCornersStyles[index];
				}
				break;
			case UV_HudVisorDraw.PART_SIDE:
				if (index < legacySideStyles.Size()) {
					return legacySideStyles[index];
				}
				break;
		}
		return "";
	}
	
	private ui int IndexOfStyleId(Array<UV_HelmetStyle> styleList, String id) {
		for (int i = 0; i < styleList.Size(); i++) {
			if (styleList[i].id ~== id) {
				return i;
			}
		}
		return -1;
	}

	private ui String GetHelmetGraphicsPath() {
		int texRes = 0;
		CVar texResCvar = CVar.FindCVar("uvisor_tex_res");
		if (texResCvar != null) {
			texRes = texResCvar.GetInt();
		}
		String resFolder = "High_Res";
		if (texRes == 1) {
			resFolder = "Med_Res";
		} else if (texRes == 2) {
			resFolder = "Low_Res";
		}
		return "graphics/uvisor/" .. resFolder .. "/Helmets/";
	}

	private ui bool StyleHasPart(String id, int part) {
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
				// Side is glass-only for now
				return TexMan.CheckForTexture(basePath .. "Glass_Side_Left.png").Exists()
					|| TexMan.CheckForTexture(basePath .. "Glass_Side_Right.png").Exists();
		}
		return false;
	}

	// Get ids of helmets that actually have textures for this part and current tex resolution
	ui void GetStyleIdsForPart(Array<UV_HelmetStyle> styleList, int part, out Array<String> ids) {
		ids.Clear();
		for (int i = 0; i < styleList.Size(); i++) {
			if (StyleHasPart(styleList[i].id, part)) {
				ids.Push(styleList[i].id);
			}
		}
		// Re-sort by the localized name every time the list is built, so the order follows a language change
		for (int i = 1; i < ids.Size(); i++) {
			String currentId = ids[i];
			String currentName = GetStyleDisplayedName(styleList, currentId);
			int j = i - 1;
			while (j >= 0 && UV_SmallUtils.CompareNoCase(GetStyleDisplayedName(styleList, ids[j]), currentName) > 0) {
				ids[j + 1] = ids[j];
				j--;
			}
			ids[j + 1] = currentId;
		}
	}

	ui String GetStyleDisplayedName(Array<UV_HelmetStyle> styleList, String id) {
		if (id.Length() == 0 || id ~== "none") {
			return StringTable.Localize("$UVISOR_NONE");
		}
		int index = IndexOfStyleId(styleList, id);
		if (index >= 0) {
			String key = styleList[index].styleNameKey;
			if (key.Length() > 0) {
				String localized = StringTable.Localize(key);
				if (localized ~== key) {
					String pretty = styleList[index].id;
					pretty.Replace("_", " ");
					return pretty;
				}
				return localized;
			}
			if (styleList[index].displayedName.Length() > 0) {
				return styleList[index].displayedName;
			}
		}
		return id;
	}
}

class UV_HelmetStyle  {
	String id; // folder name
	String styleNameKey;
	String displayedName;
}