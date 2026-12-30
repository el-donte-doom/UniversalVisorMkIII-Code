// Runtime GLDEFS dynamic light definitions
//
// GLDEFS object/frame lights are kept as internal FDynamicLight instances
// attached to actors, not as DynamicLight actors. A ThinkerIterator can't see them
// So we have to parse the same light/object associations from the loaded GLDEFS lumps

class UV_GldefsLightDef {
	int r, g, b;
	int intensity;
	Vector3 offset; // engine-local: x = forward, y = right, z = up
	double lightDefIntensity;
	bool sectorLight;
	bool subtractive;
	bool dontLightSelf;
	bool dontLightActors;
	bool dontLightOthers;
	bool spot;
	double spotInnerAngle;
	double spotOuterAngle;
}

class UV_GldefsBinding {
	int sprite;
	int frame; // -1 means every frame
	int defIndex;
}

class UV_GldefsAssociation {
	Name actorClass;
	String frameName;
	Name lightName;
}

class UV_GldefsClassGroup {
	Array<UV_GldefsBinding> bindings;
}

class UV_GldefsLights {

	const MAX_INCLUDE_DEPTH = 32;
	const MIN_LIGHT_SIZE = 1;
	const MAX_LIGHT_SIZE = 1024;
	const DEFAULT_SPOT_INNER_ANGLE = 10.0;
	const DEFAULT_SPOT_OUTER_ANGLE = 25.0;

	Array<UV_GldefsLightDef> defs;
	Map<Name, int> defIndex;
	Array<UV_GldefsAssociation> rawAssociations;
	Map<Name, UV_GldefsClassGroup> groups;
	Array<bool> boundSpriteFlags;
	bool parsed;
	bool hasBindings;

	// Scanner state
	String src;
	int pos;
	String token;

	UV_GldefsClassGroup GetGroup(Name className) {
		return groups.GetIfExists(className);
	}

	play void ParseAll() {
		defs.Clear();
		defIndex.Clear();
		rawAssociations.Clear();
		groups.Clear();
		boundSpriteFlags.Clear();
		parsed = false;
		hasBindings = false;

		String alias = GetGameDefsLumpName();
		int lumpCount = Wads.GetNumLumps();
		for (int i = 0; i < lumpCount; i++) {
			String lumpName = Wads.GetLumpName(i);
			if (UV_SmallUtils.CompareNoCase(lumpName, "GLDEFS") == 0
			        || (alias.Length() > 0 && UV_SmallUtils.CompareNoCase(lumpName, alias) == 0)) {
				ParseLump(i, 1.0, 0);
			}
		}

		FinalizeBindings();
		defIndex.Clear();
		rawAssociations.Clear();
		parsed = true;
	}

	private String GetGameDefsLumpName() {
		switch (gameinfo.gametype) {
		    case GAME_Doom: return "DOOMDEFS";
			case GAME_Heretic: return "HTICDEFS";
			case GAME_Hexen: return "HEXNDEFS";
			case GAME_Strife: return "STRFDEFS";
			case GAME_Chex: return "CHEXDEFS";
		}
		return "";
	}

	private void ParseLump(int lump, double sizeFactor, int depth) {
		if (depth > MAX_INCLUDE_DEPTH || lump < 0)
			return;
		// Save the parent scanner state for recursive #include parsing
		String savedSrc = src;
		int savedPos = pos;
		src = Wads.ReadLump(lump);
		pos = 0;
		ParseLumpContents(sizeFactor, depth);
		src = savedSrc;
		pos = savedPos;
	}

	private void ParseLumpContents(double sizeFactor, int depth) {
		while (NextToken()) {
			String keyword = token.MakeLower();
			if (keyword == "pointlight"
				|| keyword == "pulselight"
				|| keyword == "flickerlight"
				|| keyword == "flickerlight2"
				|| keyword == "sectorlight") {
				ParseLight(sizeFactor, keyword == "sectorlight");
			} else if (keyword == "object") {
				ParseObject();
			} else if (keyword == "#include") {
				if (NextToken()) {
					int includeLump = Wads.CheckNumForFullName(token);
					if (includeLump < 0 && token.Length() <= 8
						    && token.IndexOf(".") < 0 && token.IndexOf("/") < 0) {
						includeLump = Wads.CheckNumForName(token, Wads.ns_global);
					}
					if (includeLump >= 0) {
						ParseLump(includeLump, sizeFactor, depth + 1);
                    }
				}
			} else if (keyword == "lightsizefactor") {
				if (NextToken())
					sizeFactor = token.ToDouble();
			} else if (keyword != "clearlights"
				&& keyword != "clearshaders"
				&& keyword != "disable_fullbright") {
                    // these take no arguments and have no block, so they are excluded here
			        // (SkipUnknownDefinition() would otherwise scan for the next '{' and discard the next declaration)
				SkipUnknownDefinition();
			}
		}
	}

	private void SkipUnknownDefinition() {
		while (NextToken()) {
			if (token == "{") {
				SkipBalancedBlock();
				return;
			}
		}
	}

	private void SkipBalancedBlock() {
		int depth = 1;
		while (depth > 0 && NextToken()) {
			if (token == "{") {
				depth++;
            }
			else if (token == "}") {
				depth--;
            }
		}
	}

	private void ParseLight(double sizeFactor, bool isSectorLight) {
		if (!NextToken())
			return;
		String lightName = token;
		if (!NextToken() || token != "{")
			return;

		UV_GldefsLightDef def = new("UV_GldefsLightDef");
		def.r = 0;
		def.g = 0;
		def.b = 0;
		def.offset = (0.0, 0.0, 0.0);
		def.lightDefIntensity = 1.0;
		def.sectorLight = isSectorLight;
		def.subtractive = false;
		def.dontLightSelf = false;
		def.dontLightActors = false;
		def.dontLightOthers = false;
		def.spot = false;
		def.spotInnerAngle = DEFAULT_SPOT_INNER_ANGLE;
		def.spotOuterAngle = DEFAULT_SPOT_OUTER_ANGLE;
		int attenuate = -1;
		int primaryIntensity = 0;
		int secondaryIntensity = 0;

		int depth = 1;
		while (depth > 0 && NextToken()) {
			if (token == "{") {
				depth++;
				continue;
			}
			if (token == "}") {
				depth--;
				if (depth == 0)
					break;
				continue;
			}
			if (depth != 1)
				continue;

			String tag = token.MakeLower();
			if (tag == "color") {
				def.r = clamp(int(NextDouble() * 255.0), 0, 255);
				def.g = clamp(int(NextDouble() * 255.0), 0, 255);
				def.b = clamp(int(NextDouble() * 255.0), 0, 255);
			} else if (tag == "size") {
				primaryIntensity = clamp(NextInt(), MIN_LIGHT_SIZE, MAX_LIGHT_SIZE);
			} else if (tag == "secondarysize") {
				secondaryIntensity = clamp(NextInt(), MIN_LIGHT_SIZE, MAX_LIGHT_SIZE);
			} else if (tag == "offset") {
				double x = NextDouble();
				double y = NextDouble();
				double z = NextDouble();
				// GLDEFS Y is up and Z is depth. The engine stores (x, z, y)
				def.offset = (x, z, y);
			} else if (tag == "scale") {
				primaryIntensity = clamp(int(NextDouble() * 255.0), MIN_LIGHT_SIZE, MAX_LIGHT_SIZE);
			} else if (tag == "subtractive") {
				def.subtractive = NextInt() != 0;
			} else if (tag == "dontlightself") {
				def.dontLightSelf = NextInt() != 0;
			} else if (tag == "dontlightactors") {
				def.dontLightActors = NextInt() != 0;
			} else if (tag == "dontlightothers") {
				def.dontLightOthers = NextInt() != 0;
			} else if (tag == "attenuate") {
				attenuate = NextInt() != 0 ? 1 : 0;
			} else if (tag == "spot") {
				def.spot = true;
				def.spotInnerAngle = NextDouble();
				def.spotOuterAngle = NextDouble();
			} else if (tag == "intensity") {
				def.lightDefIntensity = NextDouble();
			}
		}

		// Flicker/pulse phases are not reproduced, so use the maximum size
		int intensity = max(primaryIntensity, secondaryIntensity);
		// lightsizefactor applies to lights that didn't explicitly disable attenuation
		if (attenuate != 0) {
			intensity = int(intensity * sizeFactor);
        }
		def.intensity = intensity;

		Name defName = name(lightName);
		if (defIndex.CheckKey(defName)) {
			defs[defIndex.GetIfExists(defName)] = def;
		} else {
			int idx = defs.Size();
			defs.Push(def);
			defIndex.Insert(defName, idx);
		}
	}

	private void ParseObject() {
		if (!NextToken())
			return;
		Name className = name(token);
		if (!NextToken() || token != "{")
			return;

		int depth = 1;
		while (depth > 0 && NextToken()) {
			if (token == "{") {
				depth++;
				continue;
			}
			if (token == "}") {
				depth--;
				if (depth == 0)
					break;
				continue;
			}
			if (depth != 1)
				continue;

			if (token.MakeLower() != "frame")
				continue;

			if (!NextToken())
				break;
			String frameName = token.MakeUpper();
			if (!NextToken() || token != "{")
				continue;

			String lightName = "";
			int frameDepth = 1;
			while (frameDepth > 0 && NextToken()) {
				if (token == "{") {
					frameDepth++;
					continue;
				}
				if (token == "}") {
					frameDepth--;
					if (frameDepth == 0)
						break;
					continue;
				}
				if (frameDepth != 1)
					continue;

				if (token.MakeLower() == "light") {
					if (!NextToken())
						break;
					lightName = token;
				}
			}

			if (lightName.Length() > 0) {
				AddAssociation(className, frameName, lightName);
            }
		}
	}

	private void AddAssociation(Name className, String frameName, String lightName) {
		Name light = name(lightName);
		for (int i = 0; i < rawAssociations.Size(); i++) {
			if (rawAssociations[i].actorClass == className && rawAssociations[i].frameName == frameName) {
				rawAssociations[i].lightName = light;
				return;
			}
		}

		UV_GldefsAssociation association = new("UV_GldefsAssociation");
		association.actorClass = className;
		association.frameName = frameName;
		association.lightName = light;
		rawAssociations.Push(association);
	}

	private play void FinalizeBindings() {
		for (int i = 0; i < rawAssociations.Size(); i++) {
			UV_GldefsAssociation association = rawAssociations[i];
			if (!defIndex.CheckKey(association.lightName))
				continue;
			int defIdx = defIndex.GetIfExists(association.lightName);

			String frameName = association.frameName;
			if (frameName.Length() < 4)
				continue;

			int spriteIdx = Actor.GetSpriteIndex(name(frameName.Left(4)));
			if (spriteIdx < 0)
				continue;

			int frameIdx = -1;
			if (frameName.Length() == 5 || (frameName.Length() > 5 && frameName.Mid(5, 1) == "0")) {
				frameIdx = frameName.ByteAt(4) - 65;
				if (frameIdx < 0 || frameIdx > 25)
					continue;
            }

			UV_GldefsBinding binding = new("UV_GldefsBinding");
			binding.sprite = spriteIdx;
			binding.frame = frameIdx;
			binding.defIndex = defIdx;
			if (spriteIdx >= boundSpriteFlags.Size()) {
				boundSpriteFlags.Resize(spriteIdx + 1);
            }
			boundSpriteFlags[spriteIdx] = true;

			UV_GldefsClassGroup group = groups.GetIfExists(association.actorClass);
			if (!group) {
				group = new("UV_GldefsClassGroup");
				groups.Insert(association.actorClass, group);
			}
			group.bindings.Push(binding);
			hasBindings = true;
		}
	}

	private double NextDouble() {
		if (!NextToken())
			return 0.0;
		return token.ToDouble();
	}

	private int NextInt() {
		if (!NextToken())
			return 0;
		return int(token.ToDouble());
	}

	private bool NextToken() {
		SkipWhitespaceAndComments();
		int length = src.Length();
		if (pos >= length)
			return false;

		int c = src.ByteAt(pos);
		if (c == 123 || c == 125) {
			token = src.Mid(pos, 1);
			pos++;
			return true;
		}
		if (c == 34) {
			pos++;
			int start = pos;
			while (pos < length && src.ByteAt(pos) != 34) {
				pos++;
            }
			token = src.Mid(start, pos - start);
			if (pos < length)
				pos++;
			return true;
		}

		int start = pos;
		while (pos < length) {
			int ch = src.ByteAt(pos);
			if (ch == 123 || ch == 125 || ch == 34 || ch == 32 || ch == 9 || ch == 10 || ch == 13)
				break;
			if (ch == 47 && pos + 1 < length) {
				int next = src.ByteAt(pos + 1);
				if (next == 47 || next == 42)
					break;
			}
			pos++;
		}
		if (pos == start) {
			token = src.Mid(start, 1);
			pos++;
			return true;
		}
		token = src.Mid(start, pos - start);
		return true;
	}

	private void SkipWhitespaceAndComments() {
		int length = src.Length();
		while (pos < length) {
			int c = src.ByteAt(pos);
			if (c == 32 || c == 9 || c == 10 || c == 13) {
				pos++;
				continue;
			}
			if (c == 47 && pos + 1 < length) {
				int next = src.ByteAt(pos + 1);
				if (next == 47) {
					pos += 2;
					while (pos < length && src.ByteAt(pos) != 10) {
						pos++;
                    }
					continue;
				}
				if (next == 42) {
					pos += 2;
					while (pos + 1 < length && !(src.ByteAt(pos) == 42 && src.ByteAt(pos + 1) == 47)) {
						pos++;
                    }
					if (pos + 1 < length) {
						pos += 2;
                    }
					continue;
				}
			}
			break;
		}
	}
}
