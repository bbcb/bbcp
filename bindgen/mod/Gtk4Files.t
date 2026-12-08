MODULE @@sub@@Gtk4Files ["@@lib gtk@@"];
	@@setup pkg=gtk4 inc=gtk/gtk.h@@

	IMPORT S := SYSTEM, G := @@sub@@GLib;

	PROCEDURE [ccall16] gdk_file_list_get_type* (): S.ADDRESS;

	PROCEDURE [ccall16] gdk_file_list_get_files* (list: S.ADDRESS): G.GSList;

	PROCEDURE [ccall16] g_value_get_boxed* (value: S.ADDRESS): S.ADDRESS;

END @@sub@@Gtk4Files.
