#include "src/burgherr_app.h"

#include <string>

#include "include/cef_command_line.h"
#include "include/cef_preference.h"
#include "include/views/cef_browser_view.h"
#include "include/views/cef_display.h"
#include "include/views/cef_window.h"
#include "include/wrapper/cef_helpers.h"
#include "src/burgherr_handler.h"
#include "src/gpu_preference.h"

#if defined(OS_WIN)
#include "src/win/window_icon.h"
#endif

namespace {

#if defined(OS_WIN)
enum Command { kReloadGameCtrlR = 1, kReloadGameF5, kToggleFullscreen };
#endif

constexpr char kWindowStatePreference[] = "burgherr.window";
const CefSize kDefaultWindowSize(1280, 800);

CefRefPtr<CefDictionaryValue> SavedWindowState() {
  return CefPreferenceManager::GetGlobalPreferenceManager()
      ->GetPreference(kWindowStatePreference)
      ->GetDictionary();
}

bool IsOnAnyDisplay(const CefRect& bounds) {
  CefRect area =
      CefDisplay::GetDisplayMatchingBounds(bounds, false)->GetWorkArea();
  return bounds.x < area.x + area.width && area.x < bounds.x + bounds.width &&
         bounds.y < area.y + area.height && area.y < bounds.y + bounds.height;
}

CefRect CenteredOnPrimaryDisplay(const CefSize& size) {
  CefRect area = CefDisplay::GetPrimaryDisplay()->GetWorkArea();
  return CefRect(area.x + (area.width - size.width) / 2,
                 area.y + (area.height - size.height) / 2, size.width,
                 size.height);
}

class BurgherrWindowDelegate : public CefWindowDelegate {
 public:
  BurgherrWindowDelegate(CefRefPtr<CefBrowserView> browser_view,
                         bool remembers_state)
      : browser_view_(browser_view), remembers_state_(remembers_state) {}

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

  CefRect GetInitialBounds(CefRefPtr<CefWindow> window) override {
    if (!remembers_state_) {
      return CefRect();
    }
    CefRefPtr<CefDictionaryValue> state = SavedWindowState();
    CefRect saved(state->GetInt("x"), state->GetInt("y"),
                  state->GetInt("width"), state->GetInt("height"));
    normal_bounds_ = !saved.IsEmpty() && IsOnAnyDisplay(saved)
                         ? saved
                         : CenteredOnPrimaryDisplay(kDefaultWindowSize);
    return normal_bounds_;
  }

  cef_show_state_t GetInitialShowState(CefRefPtr<CefWindow> window) override {
    if (!remembers_state_) {
      return CEF_SHOW_STATE_NORMAL;
    }
    CefRefPtr<CefDictionaryValue> state = SavedWindowState();
    if (state->GetBool("fullscreen")) {
      return CEF_SHOW_STATE_FULLSCREEN;
    }
    if (state->GetBool("maximized")) {
      return CEF_SHOW_STATE_MAXIMIZED;
    }
    return CEF_SHOW_STATE_NORMAL;
  }

  void OnWindowBoundsChanged(CefRefPtr<CefWindow> window,
                             const CefRect& new_bounds) override {
    if (!window->IsFullscreen() && !window->IsMaximized() &&
        !window->IsMinimized()) {
      normal_bounds_ = new_bounds;
    }
  }

  void OnWindowClosing(CefRefPtr<CefWindow> window) override {
    if (!remembers_state_) {
      return;
    }
    CefRefPtr<CefDictionaryValue> state = CefDictionaryValue::Create();
    state->SetInt("x", normal_bounds_.x);
    state->SetInt("y", normal_bounds_.y);
    state->SetInt("width", normal_bounds_.width);
    state->SetInt("height", normal_bounds_.height);
    state->SetBool("fullscreen", window->IsFullscreen());
    state->SetBool("maximized", window->IsMaximized());
    CefRefPtr<CefValue> value = CefValue::Create();
    value->SetDictionary(state);
    CefString error;
    CefPreferenceManager::GetGlobalPreferenceManager()->SetPreference(
        kWindowStatePreference, value, error);
  }

  bool CanClose(CefRefPtr<CefWindow> window) override {
    CefRefPtr<CefBrowser> browser = browser_view_->GetBrowser();
    return !browser || browser->GetHost()->TryCloseBrowser();
  }

  CefSize GetPreferredSize(CefRefPtr<CefView> view) override {
    return kDefaultWindowSize;
  }

  cef_runtime_style_t GetWindowRuntimeStyle() override {
    return CEF_RUNTIME_STYLE_ALLOY;
  }

 private:
  CefRefPtr<CefBrowserView> browser_view_;
  const bool remembers_state_;
  CefRect normal_bounds_;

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
        new BurgherrWindowDelegate(popup_browser_view, false));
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
  if (ShouldForceHighPerformanceGpu()) {
    command_line->AppendSwitch("force_high_performance_gpu");
  }
  command_line->AppendSwitchWithValue("use-webgpu-power-preference",
                                      "force-high-performance");
  command_line->AppendSwitchWithValue("gpu-disk-cache-size-kb", "262144");
}

void BurgherrApp::OnRegisterCustomPreferences(
    cef_preferences_type_t type,
    CefRawPtr<CefPreferenceRegistrar> registrar) {
  if (type != CEF_PREFERENCES_TYPE_GLOBAL) {
    return;
  }
  CefRefPtr<CefValue> window_state = CefValue::Create();
  window_state->SetDictionary(CefDictionaryValue::Create());
  registrar->AddPreference(kWindowStatePreference, window_state);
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
  CefWindow::CreateTopLevelWindow(
      new BurgherrWindowDelegate(browser_view, true));
}

CefRefPtr<CefClient> BurgherrApp::GetDefaultClient() {
  return BurgherrHandler::GetInstance();
}
