#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <shellapi.h>

#include <memory>

#include "native_bridge.h"
#include "win32_window.h"

// Главное окно динамического острова, содержащее FlutterView, NativeBridge и системный трей.
class FlutterWindow : public Win32Window {
 public:
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  void CreateTrayIcon();
  void RemoveTrayIcon();
  void ShowTrayContextMenu();

  flutter::DartProject project_;
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
  std::unique_ptr<NativeBridge> native_bridge_;
  NOTIFYICONDATAW tray_icon_{};
  bool tray_icon_created_ = false;
  bool manually_hidden_ = false;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
