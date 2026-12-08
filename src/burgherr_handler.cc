#include "src/burgherr_handler.h"

#include "include/base/cef_callback.h"
#include "include/cef_app.h"
#include "include/views/cef_browser_view.h"
#include "include/views/cef_window.h"
#include "include/wrapper/cef_closure_task.h"
#include "include/wrapper/cef_helpers.h"

namespace {

BurgherrHandler* g_instance = nullptr;

}  // namespace

BurgherrHandler::BurgherrHandler(const std::string& start_url)
    : start_url_(start_url) {
  g_instance = this;
}

BurgherrHandler::~BurgherrHandler() {
  g_instance = nullptr;
}

BurgherrHandler* BurgherrHandler::GetInstance() {
  return g_instance;
}

void BurgherrHandler::OnFullscreenModeChange(CefRefPtr<CefBrowser> browser,
                                             bool fullscreen) {
  CEF_REQUIRE_UI_THREAD();
  if (auto browser_view = CefBrowserView::GetForBrowser(browser)) {
    if (auto window = browser_view->GetWindow()) {
      window->SetFullscreen(fullscreen);
    }
  }
}

void BurgherrHandler::OnAfterCreated(CefRefPtr<CefBrowser> browser) {
  CEF_REQUIRE_UI_THREAD();
  browsers_.push_back(browser);
}

void BurgherrHandler::OnBeforeClose(CefRefPtr<CefBrowser> browser) {
  CEF_REQUIRE_UI_THREAD();
  browsers_.remove_if([&browser](const CefRefPtr<CefBrowser>& candidate) {
    return candidate->IsSame(browser);
  });
  if (browsers_.empty()) {
    CefQuitMessageLoop();
  }
}

void BurgherrHandler::OnLoadEnd(CefRefPtr<CefBrowser> browser,
                                CefRefPtr<CefFrame> frame,
                                int httpStatusCode) {
  CEF_REQUIRE_UI_THREAD();
  if (!frame->IsMain() || !join_game_on_load_) {
    return;
  }
  join_game_on_load_ = false;
  frame->ExecuteJavaScript(
      "document.querySelector('a[data-beitreten]')?.click();", frame->GetURL(),
      0);
}

void BurgherrHandler::ShowMainWindow() {
  if (!CefCurrentlyOn(TID_UI)) {
    CefPostTask(TID_UI, base::BindOnce(&BurgherrHandler::ShowMainWindow, this));
    return;
  }
  if (browsers_.empty()) {
    return;
  }
  if (auto browser_view = CefBrowserView::GetForBrowser(browsers_.front())) {
    if (auto window = browser_view->GetWindow()) {
      window->Show();
    }
  }
}

void BurgherrHandler::CloseAllBrowsers() {
  if (!CefCurrentlyOn(TID_UI)) {
    CefPostTask(TID_UI,
                base::BindOnce(&BurgherrHandler::CloseAllBrowsers, this));
    return;
  }
  for (const auto& browser : browsers_) {
    browser->GetHost()->CloseBrowser(false);
  }
}

void BurgherrHandler::LoadStartPage() {
  if (!CefCurrentlyOn(TID_UI)) {
    CefPostTask(TID_UI, base::BindOnce(&BurgherrHandler::LoadStartPage, this));
    return;
  }
  if (browsers_.empty()) {
    return;
  }
  browsers_.front()->GetMainFrame()->LoadURL(start_url_);
}

void BurgherrHandler::UseQuality(Quality quality) {
  if (!CefCurrentlyOn(TID_UI)) {
    CefPostTask(TID_UI,
                base::BindOnce(&BurgherrHandler::UseQuality, this, quality));
    return;
  }
  if (browsers_.empty()) {
    return;
  }
  std::string qualitaet;
  std::string aufloesung;
  switch (quality) {
    case Quality::kHigh:
      qualitaet = "hoch";
      aufloesung = "1";
      break;
    case Quality::kMedium:
      qualitaet = "normal";
      aufloesung = "0.85";
      break;
    case Quality::kLow:
      qualitaet = "niedrig";
      aufloesung = "0.7";
      break;
  }
  // The game's settings screen saves these localStorage keys, and the game
  // reads them when the page loads. Navigating from the same script makes the
  // start page load after both values are saved.
  join_game_on_load_ = true;
  CefRefPtr<CefFrame> frame = browsers_.front()->GetMainFrame();
  frame->ExecuteJavaScript(
      "localStorage.setItem('burgfried.qualitaet', '" + qualitaet +
          "');localStorage.setItem('burgfried.aufloesung', '" + aufloesung +
          "');location.href = '" + start_url_ + "';",
      frame->GetURL(), 0);
}
