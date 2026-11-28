#ifndef BURGHERR_HANDLER_H_
#define BURGHERR_HANDLER_H_

#include <list>

#include "include/cef_client.h"

class BurgherrHandler : public CefClient, public CefLifeSpanHandler {
 public:
  BurgherrHandler();
  ~BurgherrHandler() override;

  static BurgherrHandler* GetInstance();

  CefRefPtr<CefLifeSpanHandler> GetLifeSpanHandler() override { return this; }

  void OnAfterCreated(CefRefPtr<CefBrowser> browser) override;
  void OnBeforeClose(CefRefPtr<CefBrowser> browser) override;

  void ShowMainWindow();
  void CloseAllBrowsers();

 private:
  std::list<CefRefPtr<CefBrowser>> browsers_;

  IMPLEMENT_REFCOUNTING(BurgherrHandler);
};

#endif  // BURGHERR_HANDLER_H_
