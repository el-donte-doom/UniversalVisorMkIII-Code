// Shared style discovery data/helpers

class UV_StyleManagerBase : StaticEventHandler {

	const HIGH_RES_FOLDER = "graphics/uvisor/high_res";
	const MED_RES_FOLDER = "graphics/uvisor/med_res";
	const LOW_RES_FOLDER = "graphics/uvisor/low_res";

	Array<UV_Style> styles;

	UV_Style GetOrCreateStyle(String styleId, String keyPrefix) {
		for (int i = 0; i < styles.Size(); i++) {
			if (styles[i].id ~== styleId) {
				return styles[i];
			}
		}
		UV_Style style = new("UV_Style");
		style.id = styleId;
		style.styleNameKey = keyPrefix .. styleId.MakeUpper();
		styles.Push(style);
		return style;
	}

	virtual bool ParseStyleLump(String origLumpPath, out String styleId) {
		return false;
	}

	void ScanStyles(String keyPrefix) {
		int numLumps = Wads.GetNumLumps();
		for (int i = 0; i < numLumps; i++) {
			String origLumpPath = Wads.GetLumpFullName(i);
			String styleId;
			if (!ParseStyleLump(origLumpPath, styleId)) {
				continue;
			}
			GetOrCreateStyle(styleId, keyPrefix);
		}
	}

	bool TryParseStylePath(String origLumpPath, String marker, bool requireCommon, out String relativePath) {
		if (origLumpPath.Length() == 0) {
			return false;
		}
		String lowerLumpPath = origLumpPath.MakeLower();
		int markerIndex = lowerLumpPath.IndexOf(marker);
		if (markerIndex < 0) {
			return false;
		}
		String prefix = lowerLumpPath.Left(markerIndex);
		if (requireCommon) {
			if (prefix != (HIGH_RES_FOLDER .. "/common")
					&& prefix != (MED_RES_FOLDER .. "/common")
					&& prefix != (LOW_RES_FOLDER .. "/common")) {
				return false;
			}
		} else if (prefix != HIGH_RES_FOLDER
				&& prefix != MED_RES_FOLDER
				&& prefix != LOW_RES_FOLDER) {
			return false;
		}
		relativePath = lowerLumpPath.Mid(markerIndex + marker.Length());
		return true;
	}

	ui int IndexOfStyleId(Array<UV_Style> styleList, String id) {
		for (int i = 0; i < styleList.Size(); i++) {
			if (styleList[i].id ~== id) {
				return i;
			}
		}
		return -1;
	}

	ui String ResolveStyleIdFromLegacyList(Array<UV_Style> styleList, String styleCvarValue, Array<String> legacyStyles) {
		if (styleList.Size() == 0 || styleCvarValue.Length() == 0) {
			return "none";
		}
		if (UV_SmallUtils.IsNumeric(styleCvarValue)) {
			int index = styleCvarValue.ToInt(10);
			if (index >= 0 && index < legacyStyles.Size()) {
				return legacyStyles[index].MakeLower();
			}
		}
		int index = IndexOfStyleId(styleList, styleCvarValue);
		if (index >= 0) {
			return styleList[index].id;
		}
		return "none";
	}

	ui String GetStyleDisplayedName(Array<UV_Style> styleList, String id) {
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
					localized = pretty;
				}
				return localized;
			}
		}
		return id;
	}

	ui void SortStyleIdsByDisplayedName(Array<UV_Style> styleList, out Array<String> ids) {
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

	virtual ui bool StyleIsAvailable(String id, int part) {
		return false;
	}

	ui void GetStyleIds(int part, out Array<String> ids) {
		ids.Clear();
		for (int i = 0; i < styles.Size(); i++) {
			if (StyleIsAvailable(styles[i].id, part)) {
				ids.Push(styles[i].id);
			}
		}
		// Re-sort by the localized name every time the list is built, so the order follows a language change
		SortStyleIdsByDisplayedName(styles, ids);
	}

	ui String GetUvisorGraphicsPath() {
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
		return "graphics/uvisor/" .. resFolder .. "/";
	}
}
