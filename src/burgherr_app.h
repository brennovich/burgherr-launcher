#ifndef BURGHERR_APP_H_
#define BURGHERR_APP_H_

#include "include/cef_app.h"

class BurgherrApp : public CefApp, public CefBrowserProcessHandler {
 public:
  BurgherrApp();

  CefRefPtr<CefBrowserProcessHandler> GetBrowserProcessHandler() override {
    return this;
  }

  void OnBeforeCommandLineProcessing(
      const CefString& process_type,
      CefRefPtr<CefCommandLine> command_line) override;
  void OnRegisterCustomPreferences(
      cef_preferences_type_t type,
      CefRawPtr<CefPreferenceRegistrar> registrar) override;

  void OnContextInitialized() override;
  CefRefPtr<CefClient> GetDefaultClient() override;

 private:
  IMPLEMENT_REFCOUNTING(BurgherrApp);
};

#endif  // BURGHERR_APP_H_
