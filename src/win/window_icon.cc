#include "src/win/window_icon.h"

#include <windows.h>

#include "src/win/resource.h"

CefRefPtr<CefImage> LoadWindowIcon(size_t size) {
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
  if (!data) {
    return nullptr;
  }
  const void* png = LockResource(data);
  DWORD png_size = SizeofResource(module, resource);
  CefRefPtr<CefImage> decoded = CefImage::CreateImage();
  if (!decoded->AddPNG(1.0f, png, png_size)) {
    return nullptr;
  }
  // CEF reports an image's width in DIP, which is its width in pixels
  // divided by the scale factor it was added with.
  CefRefPtr<CefImage> image = CefImage::CreateImage();
  float scale_factor = static_cast<float>(decoded->GetWidth()) / size;
  if (!image->AddPNG(scale_factor, png, png_size)) {
    return nullptr;
  }
  return image;
}
