MODULE @@sub@@Gtk4Gtk ["@@lib gtk@@"];
	@@setup pkg=gtk4 inc=gtk/gtk.h@@

	IMPORT SYSTEM, GLib := @@sub@@GLib, Gdk := @@sub@@Gtk4Gdk, Pango := @@sub@@Pango;

	TYPE
		String = ARRAY [untagged] OF SHORTCHAR;
		PString* = POINTER TO String;
		gboolean = INTEGER;
		gpointer = SYSTEM.ADDRESS;

	CONST
		(* Values for GtkSelectionMode *) 
		@@const t=int: GTK_SELECTION_SINGLE*, GTK_SELECTION_BROWSE*, GTK_SELECTION_MULTIPLE*@@

		(* Values for GtkPolicyType *)
		@@const t=int: GTK_POLICY_ALWAYS*, GTK_POLICY_AUTOMATIC*, GTK_POLICY_NEVER*@@

		(* Values for GtkJustification *)
		@@const t=int: GTK_JUSTIFY_LEFT*, GTK_JUSTIFY_RIGHT*, GTK_JUSTIFY_CENTER*, GTK_JUSTIFY_FILL*@@

		(* Values for GtkAlign *)
		@@const t=int: GTK_ALIGN_FILL*, GTK_ALIGN_START*, GTK_ALIGN_END*, GTK_ALIGN_CENTER*@@

		(* Values for GtkContentFit *)
		@@const t=int: GTK_CONTENT_FIT_FILL*, GTK_CONTENT_FIT_CONTAIN*, GTK_CONTENT_FIT_COVER*, GTK_CONTENT_FIT_SCALE_DOWN*@@

	CONST
		@@const t=set: GTK_DIALOG_MODAL*, GTK_DIALOG_DESTROY_WITH_PARENT*@@
		(* GTK_DIALOG_NO_SEPARATOR = {2} ; *)
	CONST
		@@const t=int: GTK_MESSAGE_INFO*, GTK_MESSAGE_WARNING*, GTK_MESSAGE_QUESTION*, GTK_MESSAGE_ERROR*@@

	CONST
		@@const t=int:
			GTK_BUTTONS_NONE*, GTK_BUTTONS_OK*, GTK_BUTTONS_CLOSE*, GTK_BUTTONS_CANCEL*, GTK_BUTTONS_YES_NO*, GTK_BUTTONS_OK_CANCEL*
		@@

	CONST
		@@const t=int:
			GTK_RESPONSE_NONE*, GTK_RESPONSE_REJECT*, GTK_RESPONSE_ACCEPT*, GTK_RESPONSE_DELETE_EVENT*, GTK_RESPONSE_OK*, GTK_RESPONSE_CANCEL*
			GTK_RESPONSE_CLOSE*, GTK_RESPONSE_YES*, GTK_RESPONSE_NO*, GTK_RESPONSE_APPLY, GTK_RESPONSE_HELP
		@@

	TYPE
		GtkWidget* = POINTER TO LIMITED RECORD [untagged] END;
		GtkObject* = GtkWidget;
		GtkContainer* = GtkWidget;
		GtkWindow* = GtkWidget;
		GtkDialog* = GtkWidget;
		GtkDrawingArea* = GtkWidget;
		GtkFixed* = GtkWidget;
		GtkMessageDialog* = GtkWidget;
		GtkFileChooserDialog* = GtkWidget;
		GtkFontSelectionDialog* = GtkWidget;
		GtkClipboard* = POINTER TO LIMITED RECORD [untagged] END;
		GtkSelectionData* = RECORD [untagged] END;
		GtkMessageType* = INTEGER;
		GtkButtonsType* = INTEGER;
		GtkStateType* = INTEGER;
		GtkWindowType* = INTEGER;
		GtkSignalFunc* = SYSTEM.ADDRESS;
		@@record GtkAllocation* c="GtkAllocation"@@
			x*, y*, width*, height*: INTEGER;
		@@endrecord@@
		@@record RGBA* c="GdkRGBA"@@
			red*, green*, blue*, alpha*: SHORTREAL;
		@@endrecord@@

	PROCEDURE [ccall16] gtk_drawing_area_new* (): GtkDrawingArea;

	PROCEDURE [ccall16] gtk_drawing_area_size* ["gtk_widget_set_size_request"] (darea: GtkDrawingArea; width, height: INTEGER);

	PROCEDURE [ccall16] gtk_file_chooser_dialog_new* (title: PString; parent:GtkWindow; action:INTEGER; 
			b1: PString; r1: INTEGER;
			b2: PString; r2: INTEGER;
			(* b3: PString; r3: INTEGER; *)
			terminator: INTEGER
		): GtkFileChooserDialog;
	

	PROCEDURE [ccall16] gtk_file_chooser_set_current_name* (fc: GtkDialog; IN name: String);
	

	PROCEDURE [ccall16] gtk_fixed_new* (): GtkFixed;

	PROCEDURE [ccall16] gtk_fixed_put* (fixed:GtkFixed; widget: GtkWidget; x, y: REAL);

	PROCEDURE [ccall16] gtk_message_dialog_new* (parent: GtkWindow; flags: SET; 
		type: GtkMessageType; buttons: GtkButtonsType; IN message_format: String; str: PString): GtkMessageDialog;

	PROCEDURE [ccall16] gtk_widget_hide* (widget: GtkWidget);
	

	PROCEDURE [ccall16] gtk_widget_ref* ["g_object_ref"] (widget: GtkWidget);

	PROCEDURE [ccall16] gtk_widget_set_can_focus* (widget: GtkWidget; can_focus: gboolean);

	PROCEDURE [ccall16] gtk_widget_unref* ["g_object_unref"] (widget: GtkWidget);
	

	PROCEDURE [ccall16] gtk_window_is_active* (window: GtkWindow): gboolean;

	PROCEDURE [ccall16] gtk_window_maximize* (window: GtkWindow);
	

	PROCEDURE [ccall16] gtk_window_new* (): GtkWindow;

	PROCEDURE [ccall16] gtk_widget_realize* (widget: GtkWidget);

	PROCEDURE [ccall16] gtk_window_present* (window: GtkWindow);
	

	PROCEDURE [ccall16] gtk_window_set_focus* (window: GtkWindow; focus: GtkWidget);
	

	PROCEDURE [ccall16] gtk_window_set_title* (window: GtkWindow; title: PString);

	PROCEDURE [ccall16] gtk_window_set_resizable* (widget: GtkWidget; value: INTEGER);

	PROCEDURE [ccall16] gtk_widget_get_allocated_width* (widget: GtkWidget): INTEGER;

	PROCEDURE [ccall16] gtk_widget_get_allocated_height* (widget: GtkWidget): INTEGER;

	PROCEDURE [ccall16] gtk_widget_get_pango_context* (widget: GtkWidget): Pango.PangoContext;

	PROCEDURE [ccall16] gtk_color_chooser_dialog_new* (IN title: String; parent: GtkWindow): GtkDialog;

	PROCEDURE [ccall16] gtk_color_chooser_get_rgba* (dialog: GtkDialog; VAR color: RGBA);

	PROCEDURE [ccall16] gtk_color_chooser_set_rgba* (dialog: GtkDialog; VAR color: RGBA);

	PROCEDURE [ccall16] g_signal_connect_data* (object: GtkWidget; IN name: String; fn, data, destroy: SYSTEM.ADDRESS; flags: INTEGER): SYSTEM.ADDRESS;

PROCEDURE [ccall16] gtk_widget_get_style_context* (widget: GtkWidget): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gtk_get_major_version* (): INTEGER;

	PROCEDURE [ccall16] gtk_color_chooser_dialog_get_type* (): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gtk_file_chooser_dialog_get_type* (): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gtk_widget_size_allocate* (widget: GtkWidget; VAR allocation: GtkAllocation; baseline: INTEGER);

	PROCEDURE [ccall16] gtk_widget_get_preferred_size* (widget: GtkWidget; minimum, natural: SYSTEM.ADDRESS);

	PROCEDURE [ccall16] gtk_window_unmaximize* (window: GtkWindow);

	PROCEDURE [ccall16] gtk_window_set_default_size* (window: GtkWindow; width, height: INTEGER);

	PROCEDURE [ccall16] gtk_init_check* (): INTEGER;

	PROCEDURE [ccall16] gtk_window_destroy* (window: GtkWindow);

	PROCEDURE [ccall16] gtk_window_set_child* (window: GtkWindow; child: GtkWidget);

	PROCEDURE [ccall16] gtk_window_get_child* (window: GtkWindow): GtkWidget;

	PROCEDURE [ccall16] gtk_widget_set_focusable* (widget: GtkWidget; focusable: INTEGER);

	PROCEDURE [ccall16] gtk_widget_queue_draw* (widget: GtkWidget);

	PROCEDURE [ccall16] gtk_widget_get_native* (widget: GtkWidget): GtkWidget;

	PROCEDURE [ccall16] gtk_native_get_surface* (native: GtkWidget): Gdk.GdkWindow;

	PROCEDURE [ccall16] gtk_widget_set_cursor_from_name* (widget: GtkWidget; IN name: String);

	PROCEDURE [ccall16] gtk_widget_add_controller* (widget, controller: GtkWidget);

	PROCEDURE [ccall16] gtk_event_controller_legacy_new* (): GtkWidget;

	PROCEDURE [ccall16] gtk_event_controller_get_current_event_state* (controller: GtkWidget): SET;

	PROCEDURE [ccall16] gtk_event_controller_focus_new* (): GtkWidget;

	PROCEDURE [ccall16] gtk_drawing_area_set_draw_func* (area: GtkWidget; draw, data, destroy: SYSTEM.ADDRESS);

	PROCEDURE [ccall16] gtk_overlay_new* (): GtkWidget;

	PROCEDURE [ccall16] gtk_overlay_set_child* (overlay, child: GtkWidget);

	PROCEDURE [ccall16] gtk_overlay_add_overlay* (overlay, widget: GtkWidget);

	PROCEDURE [ccall16] gtk_overlay_remove_overlay* (overlay, widget: GtkWidget);

	PROCEDURE [ccall16] gtk_widget_set_size_request* (widget: GtkWidget; width, height: INTEGER);

	PROCEDURE [ccall16] gtk_widget_set_halign* (widget: GtkWidget; align: INTEGER);

	PROCEDURE [ccall16] gtk_widget_set_valign* (widget: GtkWidget; align: INTEGER);

	PROCEDURE [ccall16] gtk_widget_set_margin_start* (widget: GtkWidget; margin: INTEGER);

	PROCEDURE [ccall16] gtk_widget_set_margin_top* (widget: GtkWidget; margin: INTEGER);

	PROCEDURE [ccall16] gtk_widget_set_can_target* (widget: GtkWidget; can_target: INTEGER);

	PROCEDURE [ccall16] gtk_picture_new* (): GtkWidget;

	PROCEDURE [ccall16] gtk_picture_set_paintable* (picture: GtkWidget; paintable: SYSTEM.ADDRESS);

	PROCEDURE [ccall16] gtk_picture_set_can_shrink* (picture: GtkWidget; can_shrink: INTEGER);

	PROCEDURE [ccall16] gtk_picture_set_content_fit* (picture: GtkWidget; content_fit: INTEGER);

	PROCEDURE [ccall16] gtk_font_chooser_dialog_new* (title: PString; parent: GtkWindow): GtkDialog;

	PROCEDURE [ccall16] gtk_font_chooser_set_font* (dialog: GtkDialog; IN font: String);

	PROCEDURE [ccall16] gtk_font_chooser_get_font* (dialog: GtkDialog): PString;

	PROCEDURE [ccall16] gtk_font_chooser_dialog_get_type* (): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gtk_file_chooser_get_file* (dialog: GtkDialog): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gtk_file_chooser_set_file* (dialog: GtkDialog; file: SYSTEM.ADDRESS; error: SYSTEM.ADDRESS): INTEGER;

	PROCEDURE [ccall16] gtk_dialog_response* (dialog: GtkDialog; response: INTEGER);

	PROCEDURE [ccall16] gtk_window_get_toplevels* (): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gtk_window_set_modal* (dialog: GtkWindow; modal: INTEGER);

	PROCEDURE [ccall16] gtk_window_get_transient_for* (dialog: GtkWindow): GtkWindow;

	PROCEDURE [ccall16] gtk_window_set_transient_for* (dialog, parent: GtkWindow);

	PROCEDURE [ccall16] gtk_drop_target_new* (type: SYSTEM.ADDRESS; actions: SET): GtkWidget;

	PROCEDURE [ccall16] gtk_widget_set_cursor* (widget: GtkWidget; cursor: Gdk.GdkCursor);

	PROCEDURE [ccall16] gtk_widget_get_first_child* (widget: GtkWidget): GtkWidget;

	PROCEDURE [ccall16] gtk_widget_get_next_sibling* (widget: GtkWidget): GtkWidget;

	PROCEDURE [ccall16] gtk_check_button_get_type* (): SYSTEM.ADDRESS;

	PROCEDURE [ccall16] gtk_check_button_set_group* (button, group: GtkWidget);

	PROCEDURE [ccall16] gtk_check_button_set_active* (button: GtkWidget; active: INTEGER);
	PROCEDURE [ccall16] gtk_widget_get_visible* (widget: GtkWidget): INTEGER;
END @@sub@@Gtk4Gtk.
