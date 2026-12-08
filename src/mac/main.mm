#import <Cocoa/Cocoa.h>

#include <cstdlib>
#include <string>

#include "include/cef_application_mac.h"
#include "include/wrapper/cef_helpers.h"
#include "include/wrapper/cef_library_loader.h"
#include "src/burgherr_app.h"
#include "src/burgherr_handler.h"

@interface BurgherrApplication : NSApplication <CefAppProtocol> {
 @private
  BOOL handlingSendEvent_;
}
@end

@implementation BurgherrApplication
- (BOOL)isHandlingSendEvent {
  return handlingSendEvent_;
}

- (void)setHandlingSendEvent:(BOOL)handlingSendEvent {
  handlingSendEvent_ = handlingSendEvent;
}

- (void)sendEvent:(NSEvent*)event {
  CefScopedSendingEvent sendingEventScoper;
  [super sendEvent:event];
}

- (void)terminate:(id)sender {
  if (BurgherrHandler* handler = BurgherrHandler::GetInstance()) {
    handler->CloseAllBrowsers();
  }
}
@end

@interface BurgherrAppDelegate : NSObject <NSApplicationDelegate>
- (void)createMainMenu:(id)object;
- (void)reloadGame:(id)sender;
- (void)useQuality:(NSMenuItem*)sender;
@end

@implementation BurgherrAppDelegate
- (void)createMainMenu:(id)object {
  NSString* name = @BURGHERR_NAME;
  NSMenu* mainMenu = [[NSMenu alloc] init];

  NSMenu* appMenu = [[NSMenu alloc] initWithTitle:name];
  [appMenu addItemWithTitle:[@"Hide " stringByAppendingString:name]
                     action:@selector(hide:)
              keyEquivalent:@"h"];
  [appMenu addItem:[NSMenuItem separatorItem]];
  [appMenu addItemWithTitle:[@"Quit " stringByAppendingString:name]
                     action:@selector(terminate:)
              keyEquivalent:@"q"];
  [[mainMenu addItemWithTitle:name action:nil keyEquivalent:@""]
      setSubmenu:appMenu];

  NSMenu* editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];
  [editMenu addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
  [editMenu addItemWithTitle:@"Copy"
                      action:@selector(copy:)
               keyEquivalent:@"c"];
  [editMenu addItemWithTitle:@"Paste"
                      action:@selector(paste:)
               keyEquivalent:@"v"];
  [editMenu addItemWithTitle:@"Select All"
                      action:@selector(selectAll:)
               keyEquivalent:@"a"];
  [[mainMenu addItemWithTitle:@"Edit" action:nil keyEquivalent:@""]
      setSubmenu:editMenu];

  NSMenu* viewMenu = [[NSMenu alloc] initWithTitle:@"View"];
  [viewMenu addItemWithTitle:@"Reload Game"
                      action:@selector(reloadGame:)
               keyEquivalent:@"r"];
  NSMenuItem* fullScreen =
      [viewMenu addItemWithTitle:@"Enter Full Screen"
                          action:@selector(toggleFullScreen:)
                   keyEquivalent:@"f"];
  fullScreen.keyEquivalentModifierMask =
      NSEventModifierFlagControl | NSEventModifierFlagCommand;
  [[mainMenu addItemWithTitle:@"View" action:nil keyEquivalent:@""]
      setSubmenu:viewMenu];

  NSMenu* qualityMenu = [[NSMenu alloc] initWithTitle:@"Quality"];
  [qualityMenu addItemWithTitle:@"High"
                         action:@selector(useQuality:)
                  keyEquivalent:@""]
      .tag = static_cast<NSInteger>(BurgherrHandler::Quality::kHigh);
  [qualityMenu addItemWithTitle:@"Medium"
                         action:@selector(useQuality:)
                  keyEquivalent:@""]
      .tag = static_cast<NSInteger>(BurgherrHandler::Quality::kMedium);
  [qualityMenu addItemWithTitle:@"Low"
                         action:@selector(useQuality:)
                  keyEquivalent:@""]
      .tag = static_cast<NSInteger>(BurgherrHandler::Quality::kLow);
  [[mainMenu addItemWithTitle:@"Quality" action:nil keyEquivalent:@""]
      setSubmenu:qualityMenu];

  NSApp.mainMenu = mainMenu;
}

- (void)reloadGame:(id)sender {
  if (BurgherrHandler* handler = BurgherrHandler::GetInstance()) {
    handler->LoadStartPage();
  }
}

- (void)useQuality:(NSMenuItem*)sender {
  if (BurgherrHandler* handler = BurgherrHandler::GetInstance()) {
    handler->UseQuality(static_cast<BurgherrHandler::Quality>(sender.tag));
  }
}

- (NSApplicationTerminateReply)applicationShouldTerminate:
    (NSApplication*)sender {
  return NSTerminateNow;
}

- (BOOL)applicationShouldHandleReopen:(NSApplication*)application
                    hasVisibleWindows:(BOOL)flag {
  if (BurgherrHandler* handler = BurgherrHandler::GetInstance()) {
    handler->ShowMainWindow();
  }
  return NO;
}

- (BOOL)applicationSupportsSecureRestorableState:(NSApplication*)application {
  return YES;
}
@end

namespace {

std::string ProfilePath() {
  if (const char* profile = std::getenv("BURGHERR_PROFILE")) {
    return profile;
  }
  NSString* support = NSSearchPathForDirectoriesInDomains(
      NSApplicationSupportDirectory, NSUserDomainMask, YES)[0];
  return [[support stringByAppendingPathComponent:@BURGHERR_NAME "/CEF"]
      fileSystemRepresentation];
}

}  // namespace

int main(int argc, char* argv[]) {
  CefScopedLibraryLoader library_loader;
  if (!library_loader.LoadInMain()) {
    return 1;
  }

  CefMainArgs main_args(argc, argv);

  @autoreleasepool {
    [BurgherrApplication sharedApplication];
    CHECK([NSApp isKindOfClass:[BurgherrApplication class]]);

    CefSettings settings;
#if !defined(CEF_USE_SANDBOX)
    settings.no_sandbox = true;
#endif
    std::string profile = ProfilePath();
    CefString(&settings.root_cache_path) = profile;
    CefString(&settings.cache_path) = profile;

    CefRefPtr<BurgherrApp> app(new BurgherrApp);
    if (!CefInitialize(main_args, settings, app.get(), nullptr)) {
      return CefGetExitCode();
    }

    BurgherrAppDelegate* delegate = [[BurgherrAppDelegate alloc] init];
    NSApp.delegate = delegate;
    [delegate performSelectorOnMainThread:@selector(createMainMenu:)
                               withObject:nil
                            waitUntilDone:NO];

    CefRunMessageLoop();
    CefShutdown();
  }

  return 0;
}
