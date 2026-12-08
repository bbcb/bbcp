MODULE @@sub@@X11 ["@@lib x11@@"];
	@@setup pkg=x11 inc=X11/Xlib.h siginc=X11/Xutil.h@@

	IMPORT S := SYSTEM;

	PROCEDURE [ccall16] XDefaultRootWindow* (display: S.ADDRESS): S.ADDRESS;
	PROCEDURE [ccall16] XTranslateCoordinates* (display, source, destination: S.ADDRESS;
		x, y: INTEGER; OUT rootX, rootY: INTEGER; OUT child: S.ADDRESS): INTEGER;

	PROCEDURE [ccall16] XMoveWindow* (display, window: S.ADDRESS; x, y: INTEGER): INTEGER;
	PROCEDURE [ccall16] XFlush* (display: S.ADDRESS): INTEGER;

	PROCEDURE [ccall16] XAllocSizeHints* (): S.ADDRESS;
	PROCEDURE [ccall16] XSetWMNormalHints* (display, window, hints: S.ADDRESS);
	PROCEDURE [ccall16] XFree* (data: S.ADDRESS): INTEGER;

END @@sub@@X11.
