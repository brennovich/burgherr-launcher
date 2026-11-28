#ifndef BURGHERR_WIN_WINDOW_ICON_H_
#define BURGHERR_WIN_WINDOW_ICON_H_

#include "include/cef_image.h"

// Returns assets/icon.png as an image `size` DIP wide.
CefRefPtr<CefImage> LoadWindowIcon(size_t size);

#endif  // BURGHERR_WIN_WINDOW_ICON_H_
