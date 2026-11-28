#include <windows.h>

#include <aclapi.h>
#include <sddl.h>
#include <shlobj.h>

#include <cstdlib>
#include <string>

#include "include/cef_app.h"
#include "include/cef_sandbox_win.h"
#include "include/cef_version_info.h"
#include "src/burgherr_app.h"

namespace {

constexpr wchar_t kRestrictedAppPackagesSid[] = L"S-1-15-2-2";
constexpr DWORD kReadExecute = FILE_GENERIC_READ | FILE_GENERIC_EXECUTE;

std::wstring ExecutablePath() {
  std::wstring path(MAX_PATH, L'\0');
  DWORD length = 0;
  while ((length = GetModuleFileNameW(nullptr, path.data(),
                                      static_cast<DWORD>(path.size()))) ==
         path.size()) {
    path.resize(path.size() * 2);
  }
  path.resize(length);
  return path;
}

std::wstring ExecutableDirectory() {
  std::wstring path = ExecutablePath();
  return path.substr(0, path.find_last_of(L'\\'));
}

// Windows Settings > Display > Graphics writes the per-app GPU choice to this
// key. The value name is the full exe path. GpuPreference=2 is "High
// performance". The key is undocumented.
void PreferHighPerformanceGpu() {
  RegSetKeyValueW(HKEY_CURRENT_USER,
                  L"Software\\Microsoft\\DirectX\\UserGpuPreferences",
                  ExecutablePath().c_str(), REG_SZ, L"GpuPreference=2;",
                  sizeof(L"GpuPreference=2;"));
}

bool GrantsReadExecute(PACL acl, PSID sid) {
  ACL_SIZE_INFORMATION info = {};
  if (!GetAclInformation(acl, &info, sizeof(info), AclSizeInformation)) {
    return false;
  }
  for (DWORD index = 0; index < info.AceCount; ++index) {
    ACCESS_ALLOWED_ACE* ace = nullptr;
    if (!GetAce(acl, index, reinterpret_cast<void**>(&ace)) ||
        ace->Header.AceType != ACCESS_ALLOWED_ACE_TYPE ||
        !EqualSid(&ace->SidStart, sid)) {
      continue;
    }
    constexpr BYTE kInherited = OBJECT_INHERIT_ACE | CONTAINER_INHERIT_ACE;
    if ((ace->Header.AceFlags & kInherited) == kInherited &&
        (ace->Mask & kReadExecute) == kReadExecute) {
      return true;
    }
  }
  return false;
}

// Sandboxed processes that run as low privilege app containers (LPAC) need
// ALL RESTRICTED APPLICATION PACKAGES to read the app folder (CEF issue 3791).
// CEF's SET_LPAC_ACLS sets it on the build folder. A folder unzipped by the
// user does not have it.
void GrantSandboxReadAccess() {
  std::wstring directory = ExecutableDirectory();
  PSID sid = nullptr;
  if (!ConvertStringSidToSidW(kRestrictedAppPackagesSid, &sid)) {
    return;
  }

  PACL acl = nullptr;
  PSECURITY_DESCRIPTOR descriptor = nullptr;
  if (GetNamedSecurityInfoW(directory.c_str(), SE_FILE_OBJECT,
                            DACL_SECURITY_INFORMATION, nullptr, nullptr, &acl,
                            nullptr, &descriptor) == ERROR_SUCCESS &&
      !GrantsReadExecute(acl, sid)) {
    EXPLICIT_ACCESSW access = {};
    access.grfAccessPermissions = kReadExecute;
    access.grfAccessMode = GRANT_ACCESS;
    access.grfInheritance = SUB_CONTAINERS_AND_OBJECTS_INHERIT;
    access.Trustee.TrusteeForm = TRUSTEE_IS_SID;
    access.Trustee.TrusteeType = TRUSTEE_IS_WELL_KNOWN_GROUP;
    access.Trustee.ptstrName = static_cast<LPWSTR>(sid);

    PACL granted = nullptr;
    if (SetEntriesInAclW(1, &access, acl, &granted) == ERROR_SUCCESS) {
      SetNamedSecurityInfoW(directory.data(), SE_FILE_OBJECT,
                            DACL_SECURITY_INFORMATION, nullptr, nullptr,
                            granted, nullptr);
      LocalFree(granted);
    }
  }
  LocalFree(descriptor);
  LocalFree(sid);
}

std::wstring ProfilePath() {
  if (const wchar_t* profile = _wgetenv(L"BURGHERR_PROFILE")) {
    return profile;
  }
  PWSTR local_app_data = nullptr;
  SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &local_app_data);
  std::wstring path = std::wstring(local_app_data) + L"\\" +
                      CefString(BURGHERR_NAME).ToWString() + L"\\CEF";
  CoTaskMemFree(local_app_data);
  return path;
}

}  // namespace

CEF_BOOTSTRAP_EXPORT int RunWinMain(HINSTANCE hInstance,
                                    LPWSTR lpCmdLine,
                                    int nCmdShow,
                                    void* sandbox_info,
                                    cef_version_info_t* version_info) {
  CefMainArgs main_args(hInstance);
  int exit_code = CefExecuteProcess(main_args, nullptr, sandbox_info);
  if (exit_code >= 0) {
    return exit_code;
  }

  GrantSandboxReadAccess();
  PreferHighPerformanceGpu();

  CefSettings settings;
  std::wstring profile = ProfilePath();
  CefString(&settings.root_cache_path) = profile;
  CefString(&settings.cache_path) = profile;

  CefRefPtr<BurgherrApp> app(new BurgherrApp);
  if (!CefInitialize(main_args, settings, app.get(), sandbox_info)) {
    return CefGetExitCode();
  }

  CefRunMessageLoop();
  CefShutdown();

  return 0;
}
