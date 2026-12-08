MODULE @@sub@@Gtk4X11 ["@@lib gtk@@"];
	@@setup pkg=gtk4-x11 inc=gdk/x11/gdkx.h@@

	IMPORT S := SYSTEM;

	PROCEDURE [ccall16] gdk_x11_surface_get_type* (): S.ADDRESS;

	PROCEDURE [ccall16] gdk_x11_surface_get_xid* (surface: S.ADDRESS): S.ADDRESS;

	PROCEDURE [ccall16] gdk_x11_display_get_xdisplay* (display: S.ADDRESS): S.ADDRESS;

END @@sub@@Gtk4X11.
