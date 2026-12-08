MODULE @@sub@@GdkPixbuf ["@@lib gdk_pixbuf@@"];
	@@setup pkg=gdk-pixbuf-2.0 inc=gdk-pixbuf/gdk-pixbuf.h@@

	IMPORT SYSTEM,
		Glib := @@sub@@GLib, Gdk := @@sub@@Gtk4Gdk, GObject := @@sub@@GObject;

	CONST
		(* GdkInterpType *)
		@@const t=int: GDK_INTERP_NEAREST*, GDK_INTERP_TILES*, GDK_INTERP_BILINEAR*, GDK_INTERP_HYPER*@@

	TYPE
		UPointer* = POINTER TO RECORD [untagged] END;
		PString* = POINTER TO ARRAY [untagged] OF SHORTCHAR;
		
		GInputStream* = POINTER TO ABSTRACT RECORD [untagged] (GObject.GObject) END;
		GBytes* = POINTER TO RECORD [untagged] END;
		
		GDestroyNotify* = PROCEDURE (user_data: SYSTEM.PTR);

	PROCEDURE [ccall] get_option* ["gdk_pixbuf_get_option"] (pixbuf: Gdk.GdkPixbuf; key: PString): PString;

	PROCEDURE [ccall] new_from_stream* ["gdk_pixbuf_new_from_stream"] (stream: GInputStream; cancellable: UPointer; VAR error: Glib.GError): Gdk.GdkPixbuf;

	PROCEDURE [ccall] get_width* ["gdk_pixbuf_get_width"] (pixbuf: Gdk.GdkPixbuf): INTEGER;

	PROCEDURE [ccall] get_height* ["gdk_pixbuf_get_height"] (pixbuf: Gdk.GdkPixbuf): INTEGER;

	PROCEDURE [ccall] scale_simple* ["gdk_pixbuf_scale_simple"] (src: Gdk.GdkPixbuf; w, h, interp_type: INTEGER): Gdk.GdkPixbuf;

	PROCEDURE [ccall] g_memory_input_stream_new_from_bytes* (bytes: GBytes): GInputStream;

	PROCEDURE [ccall] g_bytes_new_with_free_func* (IN data: ARRAY [untagged] OF BYTE; size: Glib.gsize; free_func: GDestroyNotify; user_data: SYSTEM.PTR): GBytes;

	PROCEDURE [ccall] g_bytes_new* (IN data: ARRAY [untagged] OF BYTE; size: Glib.gsize): GBytes;

	PROCEDURE [ccall] g_bytes_unref* (bytes: GBytes);

END @@sub@@GdkPixbuf.
