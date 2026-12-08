MODULE @@sub@@CairoPango ["@@lib pangocairo@@"];
	@@setup pkg=pangocairo inc=pango/pangocairo.h@@

IMPORT SYSTEM, @@sub@@Pango, @@sub@@Cairo;

PROCEDURE [ccall16] pango_cairo_create_layout* (cr: @@sub@@Cairo.cairo_t): @@sub@@Pango.PangoLayout;

PROCEDURE [ccall16] pango_cairo_show_layout* (cr: @@sub@@Cairo.cairo_t; layout: @@sub@@Pango.PangoLayout);

PROCEDURE [ccall16] pango_cairo_show_layout_line* (cr: @@sub@@Cairo.cairo_t; line: @@sub@@Pango.PangoLayoutLine);

PROCEDURE [ccall16] pango_cairo_font_map_get_default* (): @@sub@@Pango.PangoFontMap;

END @@sub@@CairoPango.
