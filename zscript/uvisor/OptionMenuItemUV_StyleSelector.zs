// Lists the styles for the current part in the current tex res with "none" first
// The choices come from UV_HelmetStyleManager which scans all lumps (from all loaded archives)

class OptionMenuItemUV_StyleSelector : OptionMenuItem {

	CVar mStyleCvar;
	int mPart;

	OptionMenuItemUV_StyleSelector Init(String label, Name cvarName) {
		Super.Init(label, cvarName);
		mStyleCvar = CVar.FindCVar(cvarName);
		mPart = PartFromCvar(cvarName);
		return self;
	}

	override bool MenuEvent(int mkey, bool fromcontroller) {
		Array<String> availableIds;
		GetAvailableStyleIds(availableIds);
		if (availableIds.Size() == 0) {
			return Super.MenuEvent(mkey, fromcontroller);
		}

		String currentId = GetCurrentId();
		int currentIndex = 0;
		for (int i = 0; i < availableIds.Size(); i++) {
			if (availableIds[i] ~== currentId) {
				currentIndex = i;
				break;
			}
		}

		if (mkey == Menu.MKEY_Left) {
			currentIndex--;
			if (currentIndex < 0) {
				currentIndex = availableIds.Size() - 1;
			}
		} else if (mkey == Menu.MKEY_Right || mkey == Menu.MKEY_Enter) {
			currentIndex++;
			if (currentIndex >= availableIds.Size()) {
				currentIndex = 0;
			}
		} else {
			return Super.MenuEvent(mkey, fromcontroller);
		}

		if (mStyleCvar != null) {
			mStyleCvar.SetString(availableIds[currentIndex]);
		}

		Menu.MenuSound("menu/change");
		return true;
	}

    override int Draw(OptionMenuDescriptor desc, int y, int indent, bool selected) {
        drawLabel(indent, y, selected ? OptionMenuSettings.mFontColorSelection : OptionMenuSettings.mFontColor);
        String displayedName = "none";
        UV_HelmetStyleManager manager = GetManager();
        if (manager != null) {
            displayedName = manager.GetStyleDisplayedName(manager.styles, GetCurrentId());
        }
        drawValue(indent, y, OptionMenuSettings.mFontColorValue, displayedName);
        return indent;
    }

	private static int PartFromCvar(Name cvarName) {
		switch (cvarName) {
			case 'uvisor_style_helmet_top': return UV_HudVisorDraw.PART_TOP;
			case 'uvisor_style_helmet_bottom': return UV_HudVisorDraw.PART_BOTTOM;
			case 'uvisor_style_helmet_corners': return UV_HudVisorDraw.PART_CORNER;
			case 'uvisor_style_side_glass': return UV_HudVisorDraw.PART_SIDE;
		}
		return UV_HudVisorDraw.PART_TOP;
	}

	private void GetAvailableStyleIds(out Array<String> ids) {
		ids.Clear();
		ids.Push("none");
		UV_HelmetStyleManager manager = GetManager();
		if (manager != null) {
			Array<String> styleIds;
			manager.GetStyleIdsForPart(manager.styles, mPart, styleIds);
			for (int i = 0; i < styleIds.Size(); i++) {
				ids.Push(styleIds[i]);
			}
		}
	}

	private String GetCurrentId() {
		UV_HelmetStyleManager manager = GetManager();
		if (manager == null) {
			return "none";
		}
		String cvarValue = mStyleCvar != null ? mStyleCvar.GetString() : "";
		return manager.ResolveStyleId(manager.styles, cvarValue, mPart);
	}

	private UV_HelmetStyleManager GetManager() {
		return UV_HelmetStyleManager(StaticEventHandler.Find("UV_HelmetStyleManager"));
	}
}
