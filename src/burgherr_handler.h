#ifndef BURGHERR_HANDLER_H_
#define BURGHERR_HANDLER_H_

#include <list>
#include <string>

#include "include/cef_client.h"

class BurgherrHandler : public CefClient,
                        public CefDisplayHandler,
                        public CefLifeSpanHandler {
 public:
  explicit BurgherrHandler(const std::string& start_url);
  ~BurgherrHandler() override;

  static BurgherrHandler* GetInstance();

  CefRefPtr<CefDisplayHandler> GetDisplayHandler() override { return this; }
  CefRefPtr<CefLifeSpanHandler> GetLifeSpanHandler() override { return this; }

  void OnFullscreenModeChange(CefRefPtr<CefBrowser> browser,
                              bool fullscreen) override;
  void OnAfterCreated(CefRefPtr<CefBrowser> browser) override;
  void OnBeforeClose(CefRefPtr<CefBrowser> browser) override;

  void ShowMainWindow();
  void CloseAllBrowsers();
  void LoadStartPage();

  enum class Quality { kHigh, kMedium, kLow };
  void UseQuality(Quality quality);

 private:
  const std::string start_url_;
  std::list<CefRefPtr<CefBrowser>> browsers_;

  IMPLEMENT_REFCOUNTING(BurgherrHandler);
};

#endif  // BURGHERR_HANDLER_H_
