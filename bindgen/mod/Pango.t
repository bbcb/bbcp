MODULE @@sub@@Pango ["@@lib pango@@"];
	@@setup pkg=pango inc=pango/pango.h@@

	IMPORT SYSTEM, GLib:= @@sub@@GLib, GObject:=@@sub@@GObject;

	TYPE
		gunichar = GLib.gunichar; 
		gpointer = GLib.gpointer;
		gboolean = GLib.gboolean;
		String = ARRAY [untagged] OF SHORTCHAR;
		PString = POINTER TO String;
		GSList = GLib.GSList;
		GList = GLib.GList;

	CONST 
		@@const t=int map=/PANGO_: SCALE*@@
		
		(* CSS scale factors (1.2 factor between each size) *)
		SCALE_XX_SMALL = 0.578703703703700000000000000000;
		SCALE_X_SMALL = 0.644444444444400000000000000000;
		SCALE_SMALL = 0.833333333333300000000000000000;
		SCALE_MEDIUM = 1.000000000000000000000000000000;
		SCALE_LARGE = 1.200000000000000000000000000000;
		SCALE_X_LARGE = 1.439999999999900000000000000000;
		SCALE_XX_LARGE = 1.728000000000000000000000000000;

	TYPE
		@@record PangoRectangle* c="PangoRectangle"@@
			x*, y*, width*, height*: INTEGER;
		@@endrecord@@

		@@record PangoColor* c="PangoColor"@@
			red*, green, blue*: SHORTINT;
		@@endrecord@@

		@@record PangoMatrix* c="PangoMatrix"@@
			xx*, xy*,
			yx*, yy*,
			x0*, y0*: REAL;
		@@endrecord@@

		PangoLanguage* = PString ;
		PangoCoverage* = POINTER TO LIMITED RECORD [untagged] END;
		
	TYPE PangoCoverageLevel = INTEGER;
	CONST
		@@const t=int map=/PANGO_: COVERAGE_NONE, COVERAGE_FALLBACK, COVERAGE_APPROXIMATE, COVERAGE_EXACT@@

	TYPE PangoDirection* = INTEGER;
	CONST
		@@const t=int map=/PANGO_:
			DIRECTION_LTR, DIRECTION_RTL, DIRECTION_TTB_LTR, DIRECTION_TTB_RTL, DIRECTION_WEAK_LTR, DIRECTION_WEAK_RTL
			DIRECTION_NEUTRAL
		@@

	(* PangoFontDescription *)
	TYPE PangoFontDescription* = POINTER TO LIMITED RECORD [untagged] END;
	TYPE PangoStyle* = INTEGER;
	CONST
		@@const t=int map=/PANGO_: STYLE_NORMAL*, STYLE_OBLIQUE*, STYLE_ITALIC*@@

	TYPE PangoVariant = INTEGER;
	CONST
		@@const t=int map=/PANGO_: VARIANT_NORMAL, VARIANT_SMALL_CAPS@@

	TYPE PangoWeight = INTEGER;
	CONST
		@@const t=int map=/PANGO_:
			WEIGHT_ULTRALIGHT, WEIGHT_LIGHT, WEIGHT_NORMAL, WEIGHT_SEMIBOLD, WEIGHT_BOLD, WEIGHT_ULTRABOLD
			WEIGHT_HEAVY
		@@

	TYPE PangoStretch = INTEGER;
	CONST
		@@const t=int map=/PANGO_:
			STRETCH_ULTRA_CONDENSED, STRETCH_EXTRA_CONDENSED, STRETCH_CONDENSED, STRETCH_SEMI_CONDENSED, STRETCH_NORMAL, STRETCH_SEMI_EXPANDED
			STRETCH_EXPANDED, STRETCH_EXTRA_EXPANDED, STRETCH_ULTRA_EXPANDED
		@@

	TYPE PangoFontMask = SET;
	CONST
		@@const t=set map=/PANGO_:
			FONT_MASK_FAMILY, FONT_MASK_STYLE, FONT_MASK_VARIANT, FONT_MASK_WEIGHT, FONT_MASK_STRETCH, FONT_MASK_SIZE
		@@

	TYPE
		PangoFontMetrics* = POINTER TO LIMITED RECORD [untagged] (*..*) END;
		PangoFontFace = POINTER TO LIMITED RECORD (GObject.GObject) END;
		PangoFontFamily = POINTER TO LIMITED RECORD (GObject.GObject) END;
		PangoFont* = POINTER TO LIMITED RECORD (GObject.GObject) END;
		PangoFontset = POINTER TO LIMITED RECORD (GObject.GObject) END;
		PangoFontsetForeachFunc = PROCEDURE (fontset:PangoFontset; font:PangoFont; data:gpointer):gboolean;
		PangoFontMap* = POINTER TO LIMITED RECORD (GObject.GObject) END;
		PangoContext* = POINTER TO LIMITED RECORD [untagged] END;

	(* Attributes *)
	TYPE PangoAttrType* = INTEGER;
	CONST
		@@const t=int map=/PANGO_: ATTR_INVALID@@ (* invalid attribute type *)
		@@const t=int map=/PANGO_: ATTR_LANGUAGE@@ (* PangoAttrLanguage *)
		@@const t=int map=/PANGO_: ATTR_FAMILY@@ (* PangoAttrString *)
		@@const t=int map=/PANGO_: ATTR_STYLE@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_WEIGHT@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_VARIANT@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_STRETCH@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_SIZE@@ (* PangoAttrSize *)
		@@const t=int map=/PANGO_: ATTR_FONT_DESC@@ (* PangoAttrFontDesc *)
		@@const t=int map=/PANGO_: ATTR_FOREGROUND@@ (* PangoAttrColor *)
		@@const t=int map=/PANGO_: ATTR_BACKGROUND@@ (* PangoAttrColor *)
		@@const t=int map=/PANGO_: ATTR_UNDERLINE@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_STRIKETHROUGH@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_RISE@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_SHAPE@@ (* PangoAttrShape *)
		@@const t=int map=/PANGO_: ATTR_SCALE@@ (* PangoAttrFloat *)
		@@const t=int map=/PANGO_: ATTR_FALLBACK@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_LETTER_SPACING@@ (* PangoAttrInt *)
		@@const t=int map=/PANGO_: ATTR_UNDERLINE_COLOR@@ (* PangoAttrColor *)
		@@const t=int map=/PANGO_: ATTR_STRIKETHROUGH_COLOR@@ (* PangoAttrColor *)
		@@const t=int map=/PANGO_: ATTR_ABSOLUTE_SIZE@@ (* PangoAttrSize *)

	TYPE PangoUnderline* = INTEGER;
	CONST
		@@const t=int map=/PANGO_:
			UNDERLINE_NONE, UNDERLINE_SINGLE, UNDERLINE_DOUBLE, UNDERLINE_LOW, UNDERLINE_ERROR
		@@

	TYPE 
		PangoAttrClass = POINTER TO RECORD [untagged] 
			type: PangoAttrType;
			copy: PROCEDURE (attr: PangoAttribute): PangoAttribute;
			destroy: PROCEDURE (attr: PangoAttribute);
			equal: PROCEDURE (attr1, attr2: PangoAttribute): gboolean;
		END;

		PangoAttribute* = POINTER TO ABSTRACT RECORD [untagged] 
			klass: PangoAttrClass;
			start_index*: INTEGER; (* in bytes *)
			end_index*: INTEGER; (* in bytes. The character at this index is not included *)
		END;

		PangoAttrString = POINTER TO LIMITED RECORD (PangoAttribute)
			value: PString;
		END;

		PangoAttrInt = POINTER TO LIMITED RECORD (PangoAttribute)
			value: INTEGER;
		END;

		PangoAttrLanguage = POINTER TO LIMITED RECORD (PangoAttribute)
			value: PangoLanguage;
		END;

		PangoAttrFontDesc = POINTER TO LIMITED RECORD (PangoAttribute)
			value: PangoFontDescription;
		END;

		PangoAttrSize = POINTER TO LIMITED RECORD (PangoAttribute)
			size: INTEGER;
			absolute: SET; (* bit field. absolute:1. *)
		END;

		PangoAttrFloat = POINTER TO LIMITED RECORD (PangoAttribute)
			attr: PangoAttribute;
			value: REAL;
		END;

		PangoAttrColor = POINTER TO LIMITED RECORD (PangoAttribute)
			color: PangoColor;
		END;

		PangoAttrDataCopyFunc = PROCEDURE (data: gpointer): gpointer;
		PangoAttrShape = POINTER TO LIMITED RECORD (PangoAttribute)
			ink_rect: PangoRectangle;
			logical_rect: PangoRectangle;
			data: gpointer;
			copy_func: PangoAttrDataCopyFunc;
			destroy_func: GLib.GDestroyNotify;
		END;

		PangoAttrList* = POINTER TO LIMITED RECORD [untagged] END;
		PangoAttrIterator = POINTER TO LIMITED RECORD [untagged] END;
		PangoAttrFilterFunc = PROCEDURE (attribute: PangoAttribute; data:gpointer): gboolean;

		PangoEngine = POINTER TO LIMITED RECORD (GObject.GObject) END;
		PangoEngineShape = POINTER TO LIMITED RECORD (PangoEngine) END;
		PangoEngineLang = POINTER TO LIMITED RECORD (PangoEngine) END;

		(* [align8]: the same text for 32-bit and 64-bit targets *)
		@@record PangoAnalysis c="PangoAnalysis" flag=align8@@
			shape_engine: PangoEngine;
			lang_engine: PangoEngine;
			font: PangoFont;
			level: BYTE;
			language: PangoLanguage ;
			extra_attrs: GSList;
		@@endrecord@@

		PangoItem = POINTER TO LIMITED RECORD [untagged]
			offset: INTEGER;
			length: INTEGER;
			num_chars: INTEGER;
			analysis: PangoAnalysis;
		END;

		PangoGlyphItem = POINTER TO LIMITED RECORD (PangoItem) 
			glyphs: PangoGlyphString;
		END;

		(* Logical attributes of a character *)
		@@record PangoLogAttr c="PangoLogAttr"@@
			is_line_break: SET @ -;
			(* bit field. 
				is_line_break:1, is_mandatory_break:1, is_char_break:1, 
				is_white:1, is_cursor_position:1, is_word_start:1, 
				is_word_end:1, is_sentence_boundary:1, is_sentence_start:1, 
				is_sentence_end:1, backspace_deletes_character:1. *)
		@@endrecord@@
		
		PangoLogAttrs = ARRAY [untagged] OF PangoLogAttr; 
			
		(* Glyph storage *)
		PangoGlyph* = INTEGER;
		PangoGlyphUnit = INTEGER; (* in 1/SCALE of a device unit *)

		@@record PangoGlyphGeometry c="PangoGlyphGeometry"@@
			width: PangoGlyphUnit;
			x_offset: PangoGlyphUnit;
			y_offset: PangoGlyphUnit;
		@@endrecord@@

		@@record PangoGlyphVisAttr c="PangoGlyphVisAttr"@@
			is_cluster_start: SET @ -; (* bit field. is_cluster_start:1. *)
		@@endrecord@@

		@@record PangoGlyphInfo c="PangoGlyphInfo"@@
			glyph: PangoGlyph;
			geometry: PangoGlyphGeometry;
			attr: PangoGlyphVisAttr;
		@@endrecord@@
 
		PangoGlyphString* = POINTER TO LIMITED RECORD [untagged]
			num_glyphs: INTEGER;
			glyphs: POINTER TO ARRAY [untagged] OF PangoGlyphInfo;
			log_clusters: POINTER TO ARRAY [untagged] OF INTEGER;
			space: INTEGER;
		END;
 
		PangoTabArray = POINTER TO LIMITED RECORD [untagged] END;

	TYPE PangoTabAlign = INTEGER;
	CONST
		@@const t=int map=/PANGO_: TAB_LEFT@@
		(* These are not supported now, but may be in the future:TAB_RIGHT,TAB_CENTER,TAB_NUMERIC *)

	TYPE PangoAlignment = INTEGER;
	CONST
		@@const t=int map=/PANGO_: ALIGN_LEFT, ALIGN_CENTER, ALIGN_RIGHT@@

	TYPE PangoWrapMode = INTEGER;
	CONST
		@@const t=int map=/PANGO_: WRAP_WORD, WRAP_CHAR, WRAP_WORD_CHAR@@

	TYPE PangoEllipsizeMode = INTEGER;
	CONST
		@@const t=int map=/PANGO_: ELLIPSIZE_NONE, ELLIPSIZE_START, ELLIPSIZE_MIDDLE, ELLIPSIZE_END@@
	
	TYPE PangoLayout* = POINTER TO LIMITED RECORD (GObject.GObject) END;
	PangoLayoutLine* = POINTER TO LIMITED RECORD [untagged] 
		layout: PangoLayout;
		start_index: INTEGER; (* start of line as byte index into layout->text *)
		length: INTEGER; (* length of line in bytes *)
		runs: GSList;
		is_paragraph_start: SET; (* bit field. is_paragraph_start:1, resolved_dir:3. *)
	END;

	TYPE PangoLayoutIter = POINTER TO LIMITED RECORD [untagged] END;

	(* PangoScript *)
	TYPE PangoScript = INTEGER;
	CONST
		(* ISO 15924 code *)
		@@const t=int map=/PANGO_: SCRIPT_INVALID_CODE@@
		@@const t=int map=/PANGO_: SCRIPT_COMMON@@ (* Zyyy *)
		@@const t=int map=/PANGO_: SCRIPT_INHERITED@@ (* Qaai *)
		@@const t=int map=/PANGO_: SCRIPT_ARABIC@@ (* Arab *)
		@@const t=int map=/PANGO_: SCRIPT_ARMENIAN@@ (* Armn *)
		@@const t=int map=/PANGO_: SCRIPT_BENGALI@@ (* Beng *)
		@@const t=int map=/PANGO_: SCRIPT_BOPOMOFO@@ (* Bopo *)
		@@const t=int map=/PANGO_: SCRIPT_CHEROKEE@@ (* Cher *)
		@@const t=int map=/PANGO_: SCRIPT_COPTIC@@ (* Qaac *)
		@@const t=int map=/PANGO_: SCRIPT_CYRILLIC@@ (* Cyrl (Cyrs) *)
		@@const t=int map=/PANGO_: SCRIPT_DESERET@@ (* Dsrt *)
		@@const t=int map=/PANGO_: SCRIPT_DEVANAGARI@@ (* Deva *)
		@@const t=int map=/PANGO_: SCRIPT_ETHIOPIC@@ (* Ethi *)
		@@const t=int map=/PANGO_: SCRIPT_GEORGIAN@@ (* Geor (Geon, Geoa) *)
		@@const t=int map=/PANGO_: SCRIPT_GOTHIC@@ (* Goth *)
		@@const t=int map=/PANGO_: SCRIPT_GREEK@@ (* Grek *)
		@@const t=int map=/PANGO_: SCRIPT_GUJARATI@@ (* Gujr *)
		@@const t=int map=/PANGO_: SCRIPT_GURMUKHI@@ (* Guru *)
		@@const t=int map=/PANGO_: SCRIPT_HAN@@ (* Hani *)
		@@const t=int map=/PANGO_: SCRIPT_HANGUL@@ (* Hang *)
		@@const t=int map=/PANGO_: SCRIPT_HEBREW@@ (* Hebr *)
		@@const t=int map=/PANGO_: SCRIPT_HIRAGANA@@ (* Hira *)
		@@const t=int map=/PANGO_: SCRIPT_KANNADA@@ (* Knda *)
		@@const t=int map=/PANGO_: SCRIPT_KATAKANA@@ (* Kana *)
		@@const t=int map=/PANGO_: SCRIPT_KHMER@@ (* Khmr *)
		@@const t=int map=/PANGO_: SCRIPT_LAO@@ (* Laoo *)
		@@const t=int map=/PANGO_: SCRIPT_LATIN@@ (* Latn (Latf, Latg) *)
		@@const t=int map=/PANGO_: SCRIPT_MALAYALAM@@ (* Mlym *)
		@@const t=int map=/PANGO_: SCRIPT_MONGOLIAN@@ (* Mong *)
		@@const t=int map=/PANGO_: SCRIPT_MYANMAR@@ (* Mymr *)
		@@const t=int map=/PANGO_: SCRIPT_OGHAM@@ (* Ogam *)
		@@const t=int map=/PANGO_: SCRIPT_OLD_ITALIC@@ (* Ital *)
		@@const t=int map=/PANGO_: SCRIPT_ORIYA@@ (* Orya *)
		@@const t=int map=/PANGO_: SCRIPT_RUNIC@@ (* Runr *)
		@@const t=int map=/PANGO_: SCRIPT_SINHALA@@ (* Sinh *)
		@@const t=int map=/PANGO_: SCRIPT_SYRIAC@@ (* Syrc (Syrj, Syrn, Syre) *)
		@@const t=int map=/PANGO_: SCRIPT_TAMIL@@ (* Taml *)
		@@const t=int map=/PANGO_: SCRIPT_TELUGU@@ (* Telu *)
		@@const t=int map=/PANGO_: SCRIPT_THAANA@@ (* Thaa *)
		@@const t=int map=/PANGO_: SCRIPT_THAI@@ (* Thai *)
		@@const t=int map=/PANGO_: SCRIPT_TIBETAN@@ (* Tibt *)
		@@const t=int map=/PANGO_: SCRIPT_CANADIAN_ABORIGINAL@@ (* Cans *)
		@@const t=int map=/PANGO_: SCRIPT_YI@@ (* Yiii *)
		@@const t=int map=/PANGO_: SCRIPT_TAGALOG@@ (* Tglg *)
		@@const t=int map=/PANGO_: SCRIPT_HANUNOO@@ (* Hano *)
		@@const t=int map=/PANGO_: SCRIPT_BUHID@@ (* Buhd *)
		@@const t=int map=/PANGO_: SCRIPT_TAGBANWA@@ (* Tagb *)
		(* Unicode-4.0 additions *)
		@@const t=int map=/PANGO_: SCRIPT_BRAILLE@@ (* Brai *)
		@@const t=int map=/PANGO_: SCRIPT_CYPRIOT@@ (* Cprt *)
		@@const t=int map=/PANGO_: SCRIPT_LIMBU@@ (* Limb *)
		@@const t=int map=/PANGO_: SCRIPT_OSMANYA@@ (* Osma *)
		@@const t=int map=/PANGO_: SCRIPT_SHAVIAN@@ (* Shaw *)
		@@const t=int map=/PANGO_: SCRIPT_LINEAR_B@@ (* Linb *)
		@@const t=int map=/PANGO_: SCRIPT_TAI_LE@@ (* Tale *)
		@@const t=int map=/PANGO_: SCRIPT_UGARITIC@@ (* Ugar *)
		(* Unicode-4.1 additions *)
		@@const t=int map=/PANGO_: SCRIPT_NEW_TAI_LUE@@ (* Talu *)
		@@const t=int map=/PANGO_: SCRIPT_BUGINESE@@ (* Bugi *)
		@@const t=int map=/PANGO_: SCRIPT_GLAGOLITIC@@ (* Glag *)
		@@const t=int map=/PANGO_: SCRIPT_TIFINAGH@@ (* Tfng *)
		@@const t=int map=/PANGO_: SCRIPT_SYLOTI_NAGRI@@ (* Sylo *)
		@@const t=int map=/PANGO_: SCRIPT_OLD_PERSIAN@@ (* Xpeo *)
		@@const t=int map=/PANGO_: SCRIPT_KHAROSHTHI@@ (* Khar *)

	TYPE 
		PangoScriptIter = POINTER TO LIMITED RECORD [untagged] END;


	PROCEDURE [ccall16] language_from_string* ["pango_language_from_string"] (IN language: String): PangoLanguage;
	PROCEDURE [ccall16] pango_language_matches (language: PangoLanguage; range_list: PString): BOOLEAN;

	PROCEDURE [ccall16] pango_coverage_new (): PangoCoverage;
	PROCEDURE [ccall16] pango_coverage_ref (coverage: PangoCoverage): PangoCoverage;
	PROCEDURE [ccall16] pango_coverage_unref (coverage: PangoCoverage);
	PROCEDURE [ccall16] pango_coverage_copy (coverage: PangoCoverage): PangoCoverage;
	PROCEDURE [ccall16] pango_coverage_get (coverage: PangoCoverage; index: INTEGER): PangoCoverageLevel;
	PROCEDURE [ccall16] pango_coverage_set (coverage: PangoCoverage; index: INTEGER; level: PangoCoverageLevel);
	PROCEDURE [ccall16] pango_coverage_max (coverage: PangoCoverage; other: PangoCoverage);
	PROCEDURE [ccall16] pango_coverage_to_bytes (coverage: PangoCoverage; OUT bytes: POINTER TO ARRAY [untagged] OF BYTE; OUT n_bytes: INTEGER);
	PROCEDURE [ccall16] pango_coverage_from_bytes (IN bytes: ARRAY [untagged] OF BYTE; n_bytes: INTEGER): PangoCoverage;

	PROCEDURE [ccall16] pango_get_mirror_char (ch: gunichar; OUT mirrored_ch: gunichar): BOOLEAN;
	PROCEDURE [ccall16] pango_unichar_direction (ch: gunichar): PangoDirection;
	PROCEDURE [ccall16] pango_find_base_dir (text: PString; length: INTEGER): PangoDirection;

	(* PangoFontDescription *)
	PROCEDURE [ccall16] font_description_new* ["pango_font_description_new"] (): PangoFontDescription;
	PROCEDURE [ccall16] pango_font_description_copy (desc: PangoFontDescription): PangoFontDescription;
	PROCEDURE [ccall16] pango_font_description_copy_static (desc: PangoFontDescription): PangoFontDescription;
	PROCEDURE [ccall16] font_description_from_string* ["pango_font_description_from_string"] (IN str: String): PangoFontDescription;
	PROCEDURE [ccall16] font_description_free* ["pango_font_description_free"] (desc: PangoFontDescription);
	PROCEDURE [ccall16] pango_font_descriptions_free (IN descs: ARRAY [untagged] OF PangoFontDescription; n_descs: INTEGER); 

	PROCEDURE [ccall16] pango_font_description_hash (desc: PangoFontDescription): INTEGER;
	PROCEDURE [ccall16] pango_font_description_equal (desc1, desc2: PangoFontDescription): BOOLEAN;
	PROCEDURE [ccall16] font_description_get_family* ["pango_font_description_get_family"] (desc: PangoFontDescription): PString;
	PROCEDURE [ccall16] font_description_get_size* ["pango_font_description_get_size"] (desc: PangoFontDescription): INTEGER;
	PROCEDURE [ccall16] font_description_get_size_is_absolute* ["pango_font_description_get_size_is_absolute"] (desc: PangoFontDescription): BOOLEAN;
	PROCEDURE [ccall16] font_description_get_weight* ["pango_font_description_get_weight"] (desc: PangoFontDescription): PangoWeight;
	PROCEDURE [ccall16] font_description_get_style* ["pango_font_description_get_style"] (desc: PangoFontDescription): PangoStyle;
	PROCEDURE [ccall16] pango_font_description_get_variant (desc: PangoFontDescription): PangoVariant;
	PROCEDURE [ccall16] pango_font_description_get_stretch (desc: PangoFontDescription): PangoStretch;
	PROCEDURE [ccall16] pango_font_description_get_set_fields (desc: PangoFontDescription): PangoFontMask;
	
	PROCEDURE [ccall16] font_description_set_family* ["pango_font_description_set_family"] (desc: PangoFontDescription; IN family: String);
	PROCEDURE [ccall16] pango_font_description_set_family_static (desc: PangoFontDescription; family: PString);
	PROCEDURE [ccall16] font_description_set_style* ["pango_font_description_set_style"] (desc: PangoFontDescription; style: PangoStyle);
	PROCEDURE [ccall16] font_description_set_variant* ["pango_font_description_set_variant"] (desc: PangoFontDescription; variant: PangoVariant);
	PROCEDURE [ccall16] font_description_set_weight* ["pango_font_description_set_weight"] (desc: PangoFontDescription; weight: PangoWeight);
	PROCEDURE [ccall16] font_description_set_stretch* ["pango_font_description_set_stretch"] (desc: PangoFontDescription; stretch: PangoStretch);
	PROCEDURE [ccall16] font_description_set_size* ["pango_font_description_set_size"] (desc: PangoFontDescription; size: INTEGER);
	PROCEDURE [ccall16] font_description_set_absolute_size* ["pango_font_description_set_absolute_size"] (desc: PangoFontDescription; size: REAL);
	
	PROCEDURE [ccall16] pango_font_description_unset_fields (desc: PangoFontDescription; to_unset: PangoFontMask);
	PROCEDURE [ccall16] pango_font_description_merge (desc, desc_to_merge: PangoFontDescription; replace_existing: gboolean);
	PROCEDURE [ccall16] pango_font_description_merge_static (desc, desc_to_merge: PangoFontDescription; replace_existing: gboolean);
	PROCEDURE [ccall16] pango_font_description_better_match (desc, old_match, new_match: PangoFontDescription): BOOLEAN;
	PROCEDURE [ccall16] pango_font_description_to_string (desc: PangoFontDescription): PString;
	PROCEDURE [ccall16] pango_font_description_to_filename (desc: PangoFontDescription): PString;

(* PangoFontMetrics *)

	PROCEDURE [ccall16] pango_font_metrics_ref (metrics: PangoFontMetrics): PangoFontMetrics;
	PROCEDURE [ccall16] font_metrics_unref* ["pango_font_metrics_unref"] (metrics: PangoFontMetrics);
	PROCEDURE [ccall16] font_metrics_get_ascent* ["pango_font_metrics_get_ascent"] (metrics: PangoFontMetrics): INTEGER;
	PROCEDURE [ccall16] font_metrics_get_descent* ["pango_font_metrics_get_descent"] (metrics: PangoFontMetrics): INTEGER;
	PROCEDURE [ccall16] font_metrics_get_approximate_char_width* ["pango_font_metrics_get_approximate_char_width"] (metrics: PangoFontMetrics): INTEGER;
	PROCEDURE [ccall16] pango_font_metrics_get_approximate_digit_width (metrics: PangoFontMetrics): INTEGER;
	PROCEDURE [ccall16] pango_font_metrics_get_underline_position (metrics: PangoFontMetrics): INTEGER;
	PROCEDURE [ccall16] pango_font_metrics_get_underline_thickness (metrics: PangoFontMetrics): INTEGER;
	PROCEDURE [ccall16] pango_font_metrics_get_strikethrough_position (metrics: PangoFontMetrics): INTEGER;
	PROCEDURE [ccall16] pango_font_metrics_get_strikethrough_thickness (metrics: PangoFontMetrics): INTEGER;

(* PangoFontFace *)
	PROCEDURE [ccall16] pango_font_face_describe (face: PangoFontFace): PangoFontDescription;
	PROCEDURE [ccall16] pango_font_face_get_face_name (face:PangoFontFace ): PString;
	PROCEDURE [ccall16] pango_font_face_list_sizes (face: PangoFontFace; OUT sizes: POINTER TO ARRAY [untagged] OF INTEGER; OUT n_sizes: INTEGER);

(* PangoFontFamily *)

	PROCEDURE [ccall16] pango_font_family_list_faces (family: PangoFontFamily; OUT faces: POINTER TO ARRAY [untagged] OF PangoFontFace; OUT n_faces: INTEGER);
	PROCEDURE [ccall16] pango_font_family_get_name (family: PangoFontFamily): PString;
	PROCEDURE [ccall16] pango_font_family_is_monospace (family: PangoFontFamily): BOOLEAN;

(* PangoFont *)
	
	PROCEDURE [ccall16] font_describe* ["pango_font_describe"] (font: PangoFont): PangoFontDescription;
	PROCEDURE [ccall16] pango_font_get_font_map (font: PangoFont): PangoFontMap;
	PROCEDURE [ccall16] pango_font_get_coverage (font: PangoFont; language: PangoLanguage): PangoCoverage;
	PROCEDURE [ccall16] pango_font_get_metrics (font: PangoFont; language: PangoLanguage):PangoFontMetrics ;
	PROCEDURE [ccall16] pango_font_get_glyph_extents (font: PangoFont; glyph: PangoGlyph; OUT ink_rect, logical_rect: PangoRectangle);

	PROCEDURE [ccall16] pango_font_map_load_font (fontmap: PangoFontMap; context: PangoContext; desc: PangoFontDescription):PangoFont ;
	PROCEDURE [ccall16] pango_font_map_load_fontset (fontmap: PangoFontMap; context: PangoContext; desc: PangoFontDescription; language: PangoLanguage):PangoFontset;
	PROCEDURE [ccall16] pango_font_map_list_families (fontmap: PangoFontMap; OUT families: POINTER TO ARRAY [untagged] OF PangoFontFamily ; OUT n_families: INTEGER);


(* PangoFontset *)
	
	PROCEDURE [ccall16] pango_fontset_get_font (fontset: PangoFontset ; wc: gunichar): PangoFont;
	PROCEDURE [ccall16] pango_fontset_get_metrics (fontset: PangoFontset): PangoFontMetrics;
	PROCEDURE [ccall16] pango_fontset_foreach (fontset:PangoFontset; func: PangoFontsetForeachFunc; data: gpointer);

(* PangoColor *)
	PROCEDURE [ccall16] pango_color_copy (IN src: PangoColor): POINTER TO PangoColor;
	PROCEDURE [ccall16] pango_color_free (color: POINTER TO PangoColor);
	PROCEDURE [ccall16] pango_color_parse (VAR color: PangoColor; IN spec: String): BOOLEAN;


	PROCEDURE [ccall16] pango_matrix_copy (IN matrix: PangoMatrix): POINTER TO PangoMatrix;
	PROCEDURE [ccall16] pango_matrix_free (matrix: POINTER TO PangoMatrix);
	PROCEDURE [ccall16] pango_matrix_translate (VAR matrix: PangoMatrix; tx, ty: REAL);
	PROCEDURE [ccall16] pango_matrix_scale (IN matrix: PangoMatrix; scale_x, scale_y: REAL);
	PROCEDURE [ccall16] pango_matrix_rotate (VAR matrix: PangoMatrix; degrees: REAL);
	PROCEDURE [ccall16] pango_matrix_concat (VAR matrix: PangoMatrix; IN new_matrix: PangoMatrix);
	PROCEDURE [ccall16] pango_matrix_get_font_scale_factor (IN matrix: PangoMatrix): REAL;

	PROCEDURE [ccall16] context_get_language* ["pango_context_get_language"] (context: PangoContext): PangoLanguage;
	PROCEDURE [ccall16] pango_context_set_language (context: PangoContext; language: PangoLanguage);
	PROCEDURE [ccall16] pango_context_set_font_description (context: PangoContext; desc: PangoFontDescription);
	PROCEDURE [ccall16] pango_context_get_font_description (context: PangoContext): PangoFontDescription;
	PROCEDURE [ccall16] pango_context_set_matrix (context: PangoContext; IN matrix: PangoMatrix);
	PROCEDURE [ccall16] pango_context_get_matrix (context: PangoContext): POINTER TO PangoMatrix;
	PROCEDURE [ccall16] pango_context_set_base_dir (context: PangoContext; direction: PangoDirection);
	PROCEDURE [ccall16] pango_context_get_base_dir (context: PangoContext): PangoDirection;

	PROCEDURE [ccall16] pango_context_get_font_map (context: PangoContext): PangoFontMap;
	PROCEDURE [ccall16] pango_context_list_families (context: PangoContext; OUT families: POINTER TO ARRAY [untagged] OF PangoFontFamily; OUT n_families: INTEGER);
	PROCEDURE [ccall16] pango_context_load_font (context: PangoContext; desc: PangoFontDescription): PangoFont;
	PROCEDURE [ccall16] pango_context_load_fontset (context: PangoContext; desc: PangoFontDescription; language:PangoLanguage ): PangoFontset;
	PROCEDURE [ccall16] context_get_metrics* ["pango_context_get_metrics"] (context: PangoContext; desc: PangoFontDescription; language:PangoLanguage ): PangoFontMetrics;


	(* Attributes *)
	PROCEDURE [ccall16] pango_attr_type_register (name: PString): PangoAttrType;

	PROCEDURE [ccall16] pango_attribute_copy (attr: PangoAttribute): PangoAttribute;
	PROCEDURE [ccall16] attribute_destroy* ["pango_attribute_destroy"] (attr: PangoAttribute);
	PROCEDURE [ccall16] pango_attribute_equal (attr1: PangoAttribute; attr2: PangoAttribute): BOOLEAN;
	PROCEDURE [ccall16] pango_attr_language_new (language:PangoLanguage ): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_family_new (family: PString): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_foreground_new (red, green, blue: SHORTINT): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_background_new (red, green, blue: SHORTINT): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_underline_color_new (red, green, blue: SHORTINT): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_size_new (size: INTEGER): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_size_new_absolute (size: INTEGER): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_style_new (style: PangoStyle): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_weight_new (weight: PangoWeight): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_variant_new (variant: PangoVariant): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_stretch_new (stretch: PangoStretch): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_font_desc_new (desc:PangoFontDescription): PangoAttribute;
	PROCEDURE [ccall16] attr_underline_new* ["pango_attr_underline_new"] (underline: PangoUnderline): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_strikethrough_new* (strikethrough: gboolean): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_strikethrough_color_new (red, green, blue: SHORTINT): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_rise_new (rise: INTEGER): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_scale_new (scale_factor: REAL): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_fallback_new (enable_fallback: gboolean): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_letter_spacing_new (letter_spacing: INTEGER): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_shape_new (IN ink_rect, logical_rect: PangoRectangle): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_shape_new_with_data (IN ink_rect, logical_rect: PangoRectangle; data: gpointer; copy_func: PangoAttrDataCopyFunc; destroy_func: GLib.GDestroyNotify): PangoAttribute;

	PROCEDURE [ccall16] attr_list_new* ["pango_attr_list_new"] ():PangoAttrList ;
	PROCEDURE [ccall16] pango_attr_list_ref (list: PangoAttrList): PangoAttrList;
	PROCEDURE [ccall16] attr_list_unref* ["pango_attr_list_unref"] (list: PangoAttrList);
	PROCEDURE [ccall16] pango_attr_list_copy (list: PangoAttrList): PangoAttrList;
	PROCEDURE [ccall16] attr_list_insert* ["pango_attr_list_insert"] (list: PangoAttrList; attr: PangoAttribute);
	PROCEDURE [ccall16] pango_attr_list_insert_before (list: PangoAttrList; attr: PangoAttribute);
	PROCEDURE [ccall16] attr_list_change* ["pango_attr_list_change"] (list: PangoAttrList; attr: PangoAttribute);
	PROCEDURE [ccall16] pango_attr_list_splice (list: PangoAttrList; other: PangoAttrList; pos: INTEGER; len: INTEGER);
	PROCEDURE [ccall16] pango_attr_list_filter (list: PangoAttrList; func: PangoAttrFilterFunc; data: gpointer): PangoAttrList;
	
(* *)
	PROCEDURE [ccall16] pango_attr_list_get_iterator (list: PangoAttrList): PangoAttrIterator;
	PROCEDURE [ccall16] pango_attr_iterator_range (iterator: PangoAttrIterator; OUT start, end: INTEGER);
	PROCEDURE [ccall16] pango_attr_iterator_next (iterator: PangoAttrIterator): BOOLEAN;
	PROCEDURE [ccall16] pango_attr_iterator_copy (iterator: PangoAttrIterator): PangoAttrIterator;
	PROCEDURE [ccall16] pango_attr_iterator_destroy (iterator: PangoAttrIterator);
	PROCEDURE [ccall16] pango_attr_iterator_get (iterator: PangoAttrIterator; type: PangoAttrType): PangoAttribute;
	PROCEDURE [ccall16] pango_attr_iterator_get_font (iterator: PangoAttrIterator; desc:PangoFontDescription ; language: PangoLanguage; OUT extra_attrs: GSList);
	PROCEDURE [ccall16] pango_attr_iterator_get_attrs (iterator: PangoAttrIterator): GSList;
	(*
	PROCEDURE [ccall16] pango_parse_markup (markup_text: PString; length: INTEGER; accel_marker: gunichar; attr_list: PangoAttrList; OUT text: PString; OUT accel_char: gunichar; error: GError): BOOLEAN;
*)


	PROCEDURE [ccall16] pango_break (text: PString; length: INTEGER; IN analysis: PangoAnalysis; OUT attrs: PangoLogAttrs; attrs_len: INTEGER);
	PROCEDURE [ccall16] pango_find_paragraph_boundary (text: PString; length: INTEGER; OUT paragraph_delimiter_index, next_paragraph_start: INTEGER);
	PROCEDURE [ccall16] pango_get_log_attrs (text: PString; length: INTEGER; level: INTEGER; language:PangoLanguage ; OUT log_attrs: PangoLogAttrs; attrs_len: INTEGER);
	PROCEDURE [ccall16] pango_itemize (context: PangoContext; text: PString; start_index: INTEGER; length: INTEGER; attrs:PangoAttrList ; cached_iter:PangoAttrIterator ): GList;
	PROCEDURE [ccall16] pango_itemize_with_base_dir (context: PangoContext; base_dir: PangoDirection; text: PString; start_index: INTEGER; length: INTEGER; attrs: PangoAttrList; cached_iter:PangoAttrIterator):GList; (* of PangoItem *)

(* Glyph storage *)
	PROCEDURE [ccall16] glyph_string_new* ["pango_glyph_string_new"] (): PangoGlyphString;
	PROCEDURE [ccall16] glyph_string_free* ["pango_glyph_string_free"] (string: PangoGlyphString);
	PROCEDURE [ccall16] pango_glyph_string_set_size (string: PangoGlyphString; new_len: INTEGER);
	PROCEDURE [ccall16] pango_glyph_string_copy (string: PangoGlyphString): PangoGlyphString;
	PROCEDURE [ccall16] pango_glyph_string_extents (glyphs: PangoGlyphString; font:PangoFont ; IN ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_glyph_string_extents_range (glyphs: PangoGlyphString; start, end: INTEGER; font:PangoFont; IN ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_glyph_string_get_logical_widths (glyphs: PangoGlyphString; text: PString; length: INTEGER; embedding_level: INTEGER; OUT logical_widths: INTEGER);
	PROCEDURE [ccall16] pango_glyph_string_index_to_x (glyphs: PangoGlyphString; text: PString; length: INTEGER; VAR analysis: PangoAnalysis; index: INTEGER; trailing: gboolean; OUT x_pos: INTEGER);
	PROCEDURE [ccall16] pango_glyph_string_x_to_index (glyphs: PangoGlyphString; text: PString; length: INTEGER; VAR analysis: PangoAnalysis; x_pos: INTEGER; OUT index, trailing: INTEGER);
	(* Turn a string of characters into a string of glyphs *) 
	PROCEDURE [ccall16] pango_shape (IN text: String; length: INTEGER; IN analysis: PangoAnalysis; glyphs: PangoGlyphString);
	
	PROCEDURE [ccall16] pango_reorder_items (logical_items:GList (* of PangoItem*)): GList;

	PROCEDURE [ccall16] pango_item_new (): PangoItem;
	PROCEDURE [ccall16] pango_item_copy (item: PangoItem): PangoItem;
	PROCEDURE [ccall16] pango_item_free (item: PangoItem);
	PROCEDURE [ccall16] pango_item_split (orig: PangoItem; split_index, split_offset: INTEGER): PangoItem;

	PROCEDURE [ccall16] pango_glyph_item_split (orig: PangoGlyphItem; text: PString; split_index: INTEGER): PangoGlyphItem;
	PROCEDURE [ccall16] pango_glyph_item_free (glyph_item: PangoGlyphItem);
	PROCEDURE [ccall16] pango_glyph_item_apply_attrs (glyph_item: PangoGlyphItem; text: PString; list: PangoAttrList): GSList;
	PROCEDURE [ccall16] pango_glyph_item_letter_space (glyph_item: PangoGlyphItem; text: PString; IN log_attrs: PangoLogAttrs; letter_spacing: INTEGER);




	PROCEDURE [ccall16] pango_tab_array_new (initial_size: INTEGER; positions_in_pixels: gboolean):PangoTabArray ;
	(* PROCEDURE [ccall16] pango_tab_array_new_with_positions (size: INTEGER; positions_in_pixels: gboolean; first_alignment: PangoTabAlign; first_position: INTEGER; ...): ; *)
	PROCEDURE [ccall16] pango_tab_array_copy (src: PangoTabArray): PangoTabArray;
	PROCEDURE [ccall16] pango_tab_array_free (tab_array: PangoTabArray);
	PROCEDURE [ccall16] pango_tab_array_get_size (tab_array: PangoTabArray): INTEGER;
	PROCEDURE [ccall16] pango_tab_array_resize (tab_array: PangoTabArray; new_size: INTEGER);
	PROCEDURE [ccall16] pango_tab_array_set_tab (tab_array: PangoTabArray; tab_index: INTEGER; alignment: PangoTabAlign; location: INTEGER);
	PROCEDURE [ccall16] pango_tab_array_get_tab (tab_array: PangoTabArray; tab_index: INTEGER; VAR alignment: PangoTabAlign; OUT location: INTEGER);
	PROCEDURE [ccall16] pango_tab_array_get_tabs (tab_array: PangoTabArray; OUT alignments: ARRAY [untagged] OF PangoTabAlign; OUT locations: POINTER TO ARRAY [untagged] OF INTEGER);
	PROCEDURE [ccall16] pango_tab_array_get_positions_in_pixels (tab_array: PangoTabArray): BOOLEAN;

	(* PangoLayout *)
	PROCEDURE [ccall16] layout_new* ["pango_layout_new"] (context:PangoContext ): PangoLayout;
	PROCEDURE [ccall16] pango_layout_copy (src:PangoLayout ):PangoLayout ;
	PROCEDURE [ccall16] pango_layout_context_changed (layout: PangoLayout);

	PROCEDURE [ccall16] layout_get_context* ["pango_layout_get_context"] (layout: PangoLayout):PangoContext ;
	PROCEDURE [ccall16] layout_set_attributes* ["pango_layout_set_attributes"] (layout: PangoLayout; attrs: PangoAttrList);
	PROCEDURE [ccall16] pango_layout_get_attributes (layout: PangoLayout): PangoAttrList;
	PROCEDURE [ccall16] layout_set_text* ["pango_layout_set_text"] (layout: PangoLayout; text: PString; length: INTEGER);
	PROCEDURE [ccall16] layout_get_text* ["pango_layout_get_text"] (layout: PangoLayout): PString;
	PROCEDURE [ccall16] pango_layout_set_markup (layout: PangoLayout; markup: PString; length: INTEGER);
	PROCEDURE [ccall16] pango_layout_set_markup_with_accel (layout: PangoLayout; markup: PString; length: INTEGER; accel_marker: gunichar; OUT accel_char: gunichar);
	PROCEDURE [ccall16] layout_set_font_description* ["pango_layout_set_font_description"] (layout: PangoLayout; desc: PangoFontDescription);
	PROCEDURE [ccall16] pango_layout_get_font_description (layout: PangoLayout):PangoFontDescription ;
	PROCEDURE [ccall16] pango_layout_set_width (layout: PangoLayout; width: INTEGER);
	PROCEDURE [ccall16] pango_layout_get_width (layout: PangoLayout): INTEGER;
	PROCEDURE [ccall16] pango_layout_set_wrap (layout: PangoLayout; wrap: PangoWrapMode);
	PROCEDURE [ccall16] pango_layout_get_wrap (layout: PangoLayout): PangoWrapMode;
	PROCEDURE [ccall16] layout_set_indent* ["pango_layout_set_indent"] (layout: PangoLayout; indent: INTEGER);
	PROCEDURE [ccall16] pango_layout_get_indent (layout: PangoLayout): INTEGER;
	PROCEDURE [ccall16] pango_layout_set_spacing (layout: PangoLayout; spacing: INTEGER);
	PROCEDURE [ccall16] pango_layout_get_spacing (layout: PangoLayout): INTEGER;
	PROCEDURE [ccall16] pango_layout_set_justify (layout: PangoLayout; justify: gboolean);
	PROCEDURE [ccall16] pango_layout_get_justify (layout: PangoLayout): gboolean;
	PROCEDURE [ccall16] pango_layout_set_auto_dir (layout: PangoLayout; auto_dir: gboolean);
	PROCEDURE [ccall16] pango_layout_get_auto_dir (layout: PangoLayout): gboolean;
	PROCEDURE [ccall16] pango_layout_set_alignment (layout: PangoLayout; alignment: PangoAlignment);
	PROCEDURE [ccall16] pango_layout_get_alignment (layout: PangoLayout): PangoAlignment;
	PROCEDURE [ccall16] layout_set_single_paragraph_mode* ["pango_layout_set_single_paragraph_mode"] (layout: PangoLayout; setting: gboolean);
	PROCEDURE [ccall16] pango_layout_get_single_paragraph_mode (layout: PangoLayout): gboolean;
	PROCEDURE [ccall16] pango_layout_set_ellipsize (layout: PangoLayout; ellipsize: PangoEllipsizeMode);
	PROCEDURE [ccall16] pango_layout_get_ellipsize (layout: PangoLayout): PangoEllipsizeMode;
	PROCEDURE [ccall16] pango_layout_set_tabs (layout: PangoLayout; tabs:PangoTabArray );
	PROCEDURE [ccall16] pango_layout_get_tabs (layout: PangoLayout):PangoTabArray ;



	PROCEDURE [ccall16] pango_layout_get_log_attrs (layout: PangoLayout; OUT attrs: PangoLogAttrs; OUT n_attrs: INTEGER);
	PROCEDURE [ccall16] pango_layout_index_to_pos (layout: PangoLayout; index: INTEGER; OUT pos: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_get_cursor_pos (layout: PangoLayout; index: INTEGER; OUT [nil] strong_pos, weak_pos: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_move_cursor_visually (layout: PangoLayout; strong: gboolean; old_index: INTEGER; old_trailing: INTEGER; direction: INTEGER; OUT new_index, new_trailing: INTEGER);
	PROCEDURE [ccall16] pango_layout_xy_to_index (layout: PangoLayout; x, y: INTEGER; OUT index, trailing: INTEGER): BOOLEAN;
	PROCEDURE [ccall16] pango_layout_get_extents (layout: PangoLayout; OUT ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_get_pixel_extents (layout: PangoLayout; OUT [nil] ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_get_size (layout: PangoLayout; OUT width , height: INTEGER);
	PROCEDURE [ccall16] layout_get_pixel_size* ["pango_layout_get_pixel_size"] (layout: PangoLayout; OUT width , height: INTEGER);
	PROCEDURE [ccall16] pango_layout_get_line_count (layout: PangoLayout): INTEGER;

	PROCEDURE [ccall16] layout_get_line* ["pango_layout_get_line"] (layout: PangoLayout; line: INTEGER): PangoLayoutLine;
	PROCEDURE [ccall16] pango_layout_get_lines (layout: PangoLayout): GSList;

	PROCEDURE [ccall16] pango_layout_line_ref (line: PangoLayoutLine): PangoLayoutLine;
	PROCEDURE [ccall16] pango_layout_line_unref (line: PangoLayoutLine);
	PROCEDURE [ccall16] layout_line_x_to_index* ["pango_layout_line_x_to_index"] (line: PangoLayoutLine; x_pos: INTEGER; OUT index, trailing: INTEGER): BOOLEAN;
	PROCEDURE [ccall16] layout_line_index_to_x* ["pango_layout_line_index_to_x"] (line: PangoLayoutLine; index: INTEGER; trailing: gboolean; OUT x_pos: INTEGER);
	PROCEDURE [ccall16] pango_layout_line_get_x_ranges (line: PangoLayoutLine; start_index: INTEGER; end_index: INTEGER; OUT ranges: POINTER TO ARRAY [untagged] OF INTEGER; OUT n_ranges: INTEGER);
	PROCEDURE [ccall16] pango_layout_line_get_extents (line: PangoLayoutLine; OUT [nil] ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] layout_line_get_pixel_extents* ["pango_layout_line_get_pixel_extents"] (layout_line: PangoLayoutLine; OUT [nil] ink_rect, logical_rect: PangoRectangle);

	PROCEDURE [ccall16] pango_layout_get_iter (layout: PangoLayout): PangoLayoutIter;
	PROCEDURE [ccall16] pango_layout_iter_free (iter: PangoLayoutIter);
	PROCEDURE [ccall16] pango_layout_iter_get_index (iter: PangoLayoutIter): INTEGER;
	PROCEDURE [ccall16] pango_layout_iter_get_run (iter: PangoLayoutIter): PangoGlyphItem;
	PROCEDURE [ccall16] pango_layout_iter_get_line (iter: PangoLayoutIter): PangoLayoutLine;
	PROCEDURE [ccall16] pango_layout_iter_at_last_line (iter: PangoLayoutIter): BOOLEAN;
	PROCEDURE [ccall16] pango_layout_iter_next_char (iter: PangoLayoutIter): BOOLEAN;
	PROCEDURE [ccall16] pango_layout_iter_next_cluster (iter: PangoLayoutIter): BOOLEAN;
	PROCEDURE [ccall16] pango_layout_iter_next_run (iter: PangoLayoutIter): BOOLEAN;
	PROCEDURE [ccall16] pango_layout_iter_next_line (iter: PangoLayoutIter): BOOLEAN;
	PROCEDURE [ccall16] pango_layout_iter_get_char_extents (iter: PangoLayoutIter; OUT logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_iter_get_cluster_extents (iter: PangoLayoutIter; OUT [nil] ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_iter_get_run_extents (iter: PangoLayoutIter; OUT [nil] ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_iter_get_line_extents (iter: PangoLayoutIter; OUT [nil] ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_iter_get_line_yrange (iter: PangoLayoutIter; OUT y0, y1: INTEGER);
	PROCEDURE [ccall16] pango_layout_iter_get_layout_extents (iter: PangoLayoutIter; OUT [nil] ink_rect, logical_rect: PangoRectangle);
	PROCEDURE [ccall16] pango_layout_iter_get_baseline (iter: PangoLayoutIter): INTEGER;

(* PangoScript *)
	PROCEDURE [ccall16] pango_script_iter_new (text: PString; length: INTEGER): PangoScriptIter;
	PROCEDURE [ccall16] pango_script_for_unichar (ch: gunichar): PangoScript;
	PROCEDURE [ccall16] pango_script_iter_free (iter:PangoScriptIter );

	PROCEDURE [ccall16] pango_script_iter_get_range (iter: PangoScriptIter; OUT start, end: PString; VAR script: PangoScript);
	PROCEDURE [ccall16] pango_script_iter_next (iter:PangoScriptIter ): BOOLEAN;
	PROCEDURE [ccall16] pango_script_get_sample_language (script: PangoScript): PangoLanguage ;

	PROCEDURE [ccall16] pango_language_includes_script (language: PangoLanguage; script: PangoScript): BOOLEAN;
	PROCEDURE [ccall16] pango_font_find_shaper (font: PangoFont; language: PangoLanguage; ch: gunichar): PangoEngineShape;


	PROCEDURE [ccall16] font_map_create_context* ["pango_font_map_create_context"] (map: PangoFontMap): PangoContext;
END @@sub@@Pango.
