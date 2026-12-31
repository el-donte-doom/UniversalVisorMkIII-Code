class UV_AmmoReader : Object {

	private PlayerInfo playerinf;
	private UV_AmmoData amData;

	virtual UV_AmmoData GetAmmoData(PlayerInfo currentPlayerinf, UV_HudVisorStaticGlobals globals) {
		playerinf = currentPlayerinf;
		Weapon currentWeapon = playerinf.ReadyWeapon;
		amData = new("UV_AmmoData");
		if (!currentWeapon) {
			return amData;
		}
		amData.weaponClassName = currentWeapon.GetClassName();
		if (globals.isPB_Loaded && amData.weaponClassName == 'PBX_RideableCaco') {
			return amData;
		}
// 		console.printf("weaponClassName: " .. amData.weaponClassName);
		Ammo am1 = Ammo(playerinf.mo.FindInventory(currentWeapon.ammotype1));
		if (am1) {
			amData.ammo1_ClassName = am1.GetClassName();
			amData.am1amt = am1.Amount;
			amData.am1max = am1.maxamount;
// 			console.printf(" ammo1_ClassName: " .. amData.ammo1_ClassName);
// 			console.printf(" am1amt: " .. amData.am1amt);
// 			console.printf(" am1max: " .. amData.am1max);
		}
		Ammo am2 = Ammo(playerinf.mo.FindInventory(currentWeapon.ammotype2));
		if (am2) {
			bool skip = false;
			if (globals.isBD64_Loaded) {
				Cvar BD64VoH_NoReloadCvar = Cvar.GetCvar("NoReloadCvar", playerinf); // firstly check if cvar exists to avoid crash in old BD64
				if (BD64VoH_NoReloadCvar != null && BD64VoH_NoReloadCvar.GetBool()) {
					skip = true; // When "Skip Reload Sequence" enabled with Tactical and Modern classes, am2 still has mag ammo, so skip it
				}
			} else if (globals.isFunnyProjectLoaded) {
				name ammo2_ClassNameN = am2.GetClassName();
				if (ammo2_ClassNameN == 'RotacionCH' && am1) { // used for rotation speed, don't trigger warning from it
					amData.ammo2_ClassName = "";
					amData.am2amt = 0;
					amData.am2max = 0;
					skip = true;
				}
			}
			if (!skip) { // Regular case
				amData.ammo2_ClassName = am2.GetClassName();
				amData.am2amt = am2.Amount;
				amData.am2max = am2.maxamount;
			}
// 			console.printf(" ammo2_ClassName: " .. amData.ammo2_ClassName);
// 			console.printf(" am2amt: " .. amData.am2amt);
// 			console.printf(" am2max: " .. amData.am2max);
		}
		if (globals.isBD64_Loaded && amData.ammo1_ClassName) {
			name ammo1_ClassNameN = amData.ammo1_ClassName; // faster comparison
			name ammo2_ClassNameN = amData.ammo2_ClassName;
			if (ammo1_ClassNameN == 'SawGas' 
					&& amData.ammo2_ClassName && ammo2_ClassNameN == 'SSGAmmo') {
				// Chainsaw alt in BD64 is supershotgun, don't notify if its barrels are empty, might be annoying when no shells
				// Also keep fuel indication on both ammo types selected
				amData.am2amt = amData.am1amt;
				amData.am2max = amData.am1max;
				amData.ammo2_ClassName = amData.ammo1_ClassName;
			} else if (ammo1_ClassNameN == 'AltPunchCharge' || ammo1_ClassNameN == 'AxeCharge') {
				// Don't notify or change colors when hands or axe are selected
				amData.am1amt = 0;
				amData.am1max = 0;
				amData.ammo1_ClassName = "";
			}
		}
		if (amData.weaponClassName) {
			if (am1 || am2) {
				if (IsBeautifulDoomModernWeapons(globals)) {
					SetBeautifulDoomData();
				}
			} else if (globals.isLitDOOM_Loaded) {
				SetLitDoomData();
			}
		}
		return amData;
	}
	
	void SetLitDoomData() {
		name wClassN = amData.weaponClassName;
		if (wClassN == 'LitRifle') {
			SetAm1DataCustom("minigunammo");
			SetAm2DataCustom("rifleammo");
		} else if (wClassN == 'shot_gun') {
			SetAm1DataCustom("ammoslug");
			SetAm2DataCustom("shotgunammo");
		} else if (wClassN == 'GRENADELAUNCHER') {
			string ammo1Name = "flareloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("flare");
			}
			ammo1Name = "acidloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("acidmistammo");
			}
			ammo1Name = "hellfireloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("hellfireammo");
			}
			ammo1Name = "syringeloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("pheromones");
			}
			ammo1Name = "metalloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("scrapmetal");
			}
			ammo1Name = "grenadeloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("grenadeammo");
			}
			ammo1Name = "clusterloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("clusterammo");
			}
			ammo1Name = "mineloaded";
			if (playerinf.mo.FindInventory(ammo1Name)) {
				SetAm1DataCustom("PROXBOMBAMMO");
			}
			SetAm2DataCustom("glammo");
		}
	}
	
	bool IsBeautifulDoomModernWeapons(UV_HudVisorStaticGlobals globals) {
		if (globals.isBeautifulDoomLoaded) {
			bool bdoom_replaceweapons_cvar = Cvar.GetCvar("bdoom_replaceweapons", playerinf).GetBool();
			int bdoom_weapons_cvar = Cvar.GetCvar("bdoom_weapons", playerinf).GetInt();
			return bdoom_replaceweapons_cvar && bdoom_weapons_cvar == 2;
		}
		return false;
	}
	
	void SetBeautifulDoomData() {
		name wClassN = amData.weaponClassName;
		if (wClassN == 'BD_Pistol') {
			SetAm2DataCustom("BD_PistolClip");
		} else  if (wClassN == 'BD_Shotgun') {
			SetAm2DataCustom("BD_ShotgunClip");
		} else if (wClassN == 'BD_SuperShotgun') {
			SetAm2DataCustom("BD_SSGClip");
		} else if (wClassN == 'BD_Chaingun') {
			SetAm2DataCustom("RifleClip"); // not a typo
		} else if (wClassN == 'BD_RocketLauncher') {
			SetAm2DataCustom("BD_RLClip");
		}
	}
	
	void SetAm1DataCustom(string ammoClassName) {
		Ammo am1 = Ammo(playerinf.mo.FindInventory(ammoClassName));
		if (am1) {
			amData.ammo1_ClassName = am1.GetClassName();
// 			console.printf(" ammo1_ClassName: " .. amData.ammo1_ClassName);
			amData.am1amt = am1.Amount;
// 			console.printf(" am1amt: " .. amData.am1amt);
			amData.am1max = am1.maxamount;
// 			console.printf(" am1max: " .. amData.am1max);
		}
	}
	
	void SetAm2DataCustom(string ammoClassName) {
		Ammo am2 = Ammo(playerinf.mo.FindInventory(ammoClassName));
		if (am2) {
			amData.ammo2_ClassName = am2.GetClassName();
// 			console.printf(" ammo2_ClassName: " .. amData.ammo2_ClassName);
			amData.am2amt = am2.Amount;
// 			console.printf(" am2amt: " .. amData.am2amt);
			amData.am2max = am2.maxamount;
// 			console.printf(" am2max: " .. amData.am2max);
		}
	}
}
