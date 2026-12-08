#include "src/burgherr_app.h"

#include <string>

#include "include/cef_command_line.h"
#include "include/views/cef_browser_view.h"
#include "include/views/cef_window.h"
#include "include/wrapper/cef_helpers.h"
#include "src/burgherr_handler.h"

#if defined(OS_WIN)
#include "src/win/window_icon.h"
#endif

namespace {

#if defined(OS_WIN)
enum Command { kReloadGameCtrlR = 1, kReloadGameF5, kToggleFullscreen };
#endif

class BurgherrWindowDelegate : public CefWindowDelegate {
 public:
  explicit BurgherrWindowDelegate(CefRefPtr<CefBrowserView> browser_view)
      : browser_view_(browser_view) {}

  BurgherrWindowDelegate(const BurgherrWindowDelegate&) = delete;
  BurgherrWindowDelegate& operator=(const BurgherrWindowDelegate&) = delete;

  void OnWindowCreated(CefRefPtr<CefWindow> window) override {
    window->SetTitle(BURGHERR_NAME);
    window->AddChildView(browser_view_);
#if defined(OS_WIN)
    // CEF ignores a window icon that is not 16 DIP wide.
    window->SetWindowIcon(LoadWindowIcon(16));
    window->SetWindowAppIcon(LoadWindowIcon(256));
    window->SetAccelerator(kReloadGameCtrlR, 'R', false, true, false, true);
    window->SetAccelerator(kReloadGameF5, VK_F5, false, false, false, true);
    window->SetAccelerator(kToggleFullscreen, VK_F11, false, false, false,
                           true);
#endif
    window->Show();
  }

#if defined(OS_WIN)
  bool OnAccelerator(CefRefPtr<CefWindow> window, int command_id) override {
    switch (command_id) {
      case kReloadGameCtrlR:
      case kReloadGameF5:
        if (BurgherrHandler* handler = BurgherrHandler::GetInstance()) {
          handler->LoadStartPage();
        }
        return true;
      case kToggleFullscreen:
        window->SetFullscreen(!window->IsFullscreen());
        return true;
    }
    return false;
  }
#endif

  void OnWindowDestroyed(CefRefPtr<CefWindow> window) override {
    browser_view_ = nullptr;
  }

  bool CanClose(CefRefPtr<CefWindow> window) override {
    CefRefPtr<CefBrowser> browser = browser_view_->GetBrowser();
    return !browser || browser->GetHost()->TryCloseBrowser();
  }

  CefSize GetPreferredSize(CefRefPtr<CefView> view) override {
    return CefSize(1280, 800);
  }

  cef_runtime_style_t GetWindowRuntimeStyle() override {
    return CEF_RUNTIME_STYLE_ALLOY;
  }

 private:
  CefRefPtr<CefBrowserView> browser_view_;

  IMPLEMENT_REFCOUNTING(BurgherrWindowDelegate);
};

class BurgherrBrowserViewDelegate : public CefBrowserViewDelegate {
 public:
  BurgherrBrowserViewDelegate() = default;

  BurgherrBrowserViewDelegate(const BurgherrBrowserViewDelegate&) = delete;
  BurgherrBrowserViewDelegate& operator=(const BurgherrBrowserViewDelegate&) =
      delete;

  bool OnPopupBrowserViewCreated(CefRefPtr<CefBrowserView> browser_view,
                                 CefRefPtr<CefBrowserView> popup_browser_view,
                                 bool is_devtools) override {
    CefWindow::CreateTopLevelWindow(
        new BurgherrWindowDelegate(popup_browser_view));
    return true;
  }

  cef_runtime_style_t GetBrowserRuntimeStyle() override {
    return CEF_RUNTIME_STYLE_ALLOY;
  }

 private:
  IMPLEMENT_REFCOUNTING(BurgherrBrowserViewDelegate);
};

}  // namespace

BurgherrApp::BurgherrApp() = default;

void BurgherrApp::OnBeforeCommandLineProcessing(
    const CefString& process_type,
    CefRefPtr<CefCommandLine> command_line) {
  if (!process_type.empty()) {
    return;
  }
  command_line->AppendSwitch("force_high_performance_gpu");
  command_line->AppendSwitchWithValue("use-webgpu-power-preference",
                                      "force-high-performance");
  command_line->AppendSwitchWithValue("gpu-disk-cache-size-kb", "262144");
}

void BurgherrApp::OnContextInitialized() {
  CEF_REQUIRE_UI_THREAD();

  std::string url =
      CefCommandLine::GetGlobalCommandLine()->GetSwitchValue("url");
  if (url.empty()) {
    url = BURGHERR_URL;
  }

  CefRefPtr<CefBrowserView> browser_view = CefBrowserView::CreateBrowserView(
      new BurgherrHandler(url), url, CefBrowserSettings(), nullptr, nullptr,
      new BurgherrBrowserViewDelegate);
  CefWindow::CreateTopLevelWindow(new BurgherrWindowDelegate(browser_view));
}

CefRefPtr<CefClient> BurgherrApp::GetDefaultClient() {
  return BurgherrHandler::GetInstance();
}
