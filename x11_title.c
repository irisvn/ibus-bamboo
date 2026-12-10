#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>

static Display *tdpy = NULL;
static pthread_mutex_t tmu = PTHREAD_MUTEX_INITIALIZER;

static char *getTextProperty(Window w, Atom prop, Atom type) {
    Atom actualType;
    int actualFormat;
    unsigned long n, after;
    unsigned char *data = NULL;
    if (XGetWindowProperty(tdpy, w, prop, 0, 4096, False, type, &actualType, &actualFormat,
                           &n, &after, &data) != Success || data == NULL) {
        return NULL;
    }
    if (actualFormat != 8 || n == 0) {
        XFree(data);
        return NULL;
    }
    char *s = strndup((char *)data, n);
    XFree(data);
    return s;
}

/*
 * x11GetActiveWindowTitle returns the title of the active window
 * (_NET_ACTIVE_WINDOW, _NET_WM_NAME or WM_NAME), or NULL. Free with free().
 */
char *x11GetActiveWindowTitle(void) {
    char *title = NULL;
    pthread_mutex_lock(&tmu);
    if (!tdpy) tdpy = XOpenDisplay(NULL);
    if (tdpy) {
        Atom actualType;
        int actualFormat;
        unsigned long n, after;
        unsigned char *data = NULL;
        Atom active = XInternAtom(tdpy, "_NET_ACTIVE_WINDOW", False);
        if (XGetWindowProperty(tdpy, DefaultRootWindow(tdpy), active, 0, 1, False, XA_WINDOW,
                               &actualType, &actualFormat, &n, &after, &data) == Success && data) {
            Window w = n > 0 ? *(Window *)data : None;
            XFree(data);
            if (w != None) {
                title = getTextProperty(w, XInternAtom(tdpy, "_NET_WM_NAME", False),
                                        XInternAtom(tdpy, "UTF8_STRING", False));
                if (!title) title = getTextProperty(w, XA_WM_NAME, AnyPropertyType);
            }
        }
    }
    pthread_mutex_unlock(&tmu);
    return title;
}
