MODULE @@sub@@Gtk4Gdk ["@@lib gtk@@"];
	@@setup pkg=gtk4 inc=gdk/gdk.h@@

	IMPORT SYSTEM, GObject := @@sub@@GObject, GLib := @@sub@@GLib;

	TYPE
		String = ARRAY [untagged] OF SHORTCHAR;
		PString* = POINTER TO String;
		t* = POINTER TO LIMITED RECORD [untagged] END;
		GdkWindow* = POINTER TO LIMITED RECORD (GObject.GObject) END;
		GdkDisplay* = POINTER TO LIMITED RECORD (GObject.GObject) END;
		GdkPixbuf* = POINTER TO RECORD (GObject.GObject) END;
		GdkCursor* = POINTER TO LIMITED RECORD (GObject.GObject) END;
		GdkTexture* = POINTER TO LIMITED RECORD (GObject.GObject) END;
		NativeKeyvals* = POINTER TO ARRAY [untagged] OF INTEGER;
		@@record GdkRectangle* c="GdkRectangle"@@
			x*, y*, width*, height*: INTEGER;
		@@endrecord@@

	CONST
		GDK_SHIFT_BIT* = 0;
		GDK_CONTROL_BIT* = 2;
		GDK_MOD1_BIT* = 3;
		GDK_MOD5_BIT* = 7;
		GDK_BUTTON1_BIT* = 8;
		GDK_BUTTON2_BIT* = 9;
		GDK_BUTTON3_BIT* = 10;
		(* GdkModifierType: the bit numbers of the masks *)
		@@assert: GDK_SHIFT_MASK == 1 << 0 && GDK_CONTROL_MASK == 1 << 2 && GDK_ALT_MASK == 1 << 3@@
		@@assert: GDK_BUTTON1_MASK == 1 << 8 && GDK_BUTTON2_MASK == 1 << 9 && GDK_BUTTON3_MASK == 1 << 10@@
		(* GDK_MOD5_BIT: GTK 4 has no GDK_MOD5_MASK *)
		@@const t=int:
			GDK_SCROLL_UP*, GDK_SCROLL_DOWN*, GDK_SCROLL_LEFT*, GDK_SCROLL_RIGHT*, GDK_KEY_PRESS*
		@@
		(* GdkMemoryFormat *)
		@@const t=int: GDK_MEMORY_B8G8R8A8_PREMULTIPLIED*@@

	PROCEDURE [ccall16] gdk_display_beep*(display: GdkDisplay);

	PROCEDURE [ccall16] gdk_display_get_default*(): GdkDisplay;

	PROCEDURE [ccall16] gdk_event_get_time* (event: SYSTEM.ADDRESS):  INTEGER;

	PROCEDURE [ccall16] gdk_keyval_to_lower* (keyval: INTEGER): INTEGER;

	PROCEDURE [ccall16] gdk_keyval_to_unicode*(keyval: INTEGER): INTEGER;

	PROCEDURE [ccall16] gdk_cairo_set_source_pixbuf* (cr:t; pixbuf: GdkPixbuf; x, y: REAL);

	PROCEDURE [ccall16] gdk_surface_get_device_position* (surface: GdkWindow; device: SYSTEM.ADDRESS; OUT x, y: REAL; OUT state: SET): INTEGER;

	PROCEDURE [ccall16] gdk_surface_get_display* (surface: GdkWindow): GdkDisplay;

	PROCEDURE [ccall16] gdk_display_get_default_seat* (display: GdkDisplay): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gdk_seat_get_pointer* (seat: SYSTEM.ADDRESS): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gdk_device_get_surface_at_position* (device: SYSTEM.ADDRESS; OUT x, y: REAL): GdkWindow;

	PROCEDURE [ccall16] gdk_display_get_monitors* (display: GdkDisplay): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gdk_monitor_get_geometry* (monitor: SYSTEM.ADDRESS; VAR rect: GdkRectangle);

	PROCEDURE [ccall16] gdk_event_get_event_type* (event: SYSTEM.ADDRESS): INTEGER;

	PROCEDURE [ccall16] gdk_event_get_modifier_state* (event: SYSTEM.ADDRESS): SET;

	PROCEDURE [ccall16] gdk_event_get_position* (event: SYSTEM.ADDRESS; OUT x, y: REAL): INTEGER;

	PROCEDURE [ccall16] gdk_button_event_get_button* (event: SYSTEM.ADDRESS): INTEGER;

	PROCEDURE [ccall16] gdk_key_event_get_keyval* (event: SYSTEM.ADDRESS): INTEGER;

	PROCEDURE [ccall16] gdk_key_event_get_keycode* (event: SYSTEM.ADDRESS): INTEGER;

	PROCEDURE [ccall16] gdk_scroll_event_get_deltas* (event: SYSTEM.ADDRESS; OUT x, y: REAL);

	PROCEDURE [ccall16] gdk_display_get_clipboard* (display: GdkDisplay): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gdk_clipboard_set_text* (clipboard: SYSTEM.ADDRESS; IN text: String);

	PROCEDURE [ccall16] gdk_clipboard_is_local* (clipboard: SYSTEM.ADDRESS): INTEGER;

	PROCEDURE [ccall16] gdk_clipboard_read_text_async* (clipboard, cancellable, callback, data: SYSTEM.ADDRESS);

	PROCEDURE [ccall16] gdk_clipboard_read_text_finish* (clipboard, result: SYSTEM.ADDRESS; OUT error: SYSTEM.ADDRESS): PString;

	PROCEDURE [ccall16] gdk_cursor_new_from_name* (IN name: String; fallback: GdkCursor): GdkCursor;

	PROCEDURE [ccall16] gdk_scroll_event_get_direction* (event: SYSTEM.ADDRESS): INTEGER;
	PROCEDURE [ccall16] gdk_display_map_keycode* (display: GdkDisplay; keycode: INTEGER; OUT keys: SYSTEM.ADDRESS; OUT values: NativeKeyvals; OUT count: INTEGER): INTEGER;

	PROCEDURE [ccall16] gdk_memory_texture_new* (width, height, format: INTEGER; bytes: GLib.GBytes; stride: GLib.gsize): GdkTexture;
END @@sub@@Gtk4Gdk.
