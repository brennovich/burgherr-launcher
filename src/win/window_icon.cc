#include "src/win/window_icon.h"

#include <windows.h>

#include "src/win/resource.h"

CefRefPtr<CefImage> LoadWindowIcon() {
  HMODULE module = nullptr;
  GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                         GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                     reinterpret_cast<LPCWSTR>(&LoadWindowIcon), &module);
  HRSRC resource =
      FindResourceW(module, MAKEINTRESOURCEW(IDR_WINDOW_ICON), RT_RCDATA);
  if (!resource) {
    return nullptr;
  }
  HGLOBAL data = LoadResource(module, resource);
  CefRefPtr<CefImage> image = CefImage::CreateImage();
  if (!data || !image->AddPNG(1.0f, LockResource(data),
                              SizeofResource(module, resource))) {
    return nullptr;
  }
  return image;
}
