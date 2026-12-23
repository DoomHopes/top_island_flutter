#ifndef RUNNER_NATIVE_BRIDGE_H_
#define RUNNER_NATIVE_BRIDGE_H_

#include <flutter/encodable_value.h>
#include <flutter/flutter_engine.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>

#include <atomic>
#include <functional>
#include <memory>
#include <mutex>
#include <queue>
#include <string>
#include <vector>

class Win32Window;

// Пользовательское сообщение для безопасной доставки коллбэков на UI-поток окна.
constexpr UINT WM_APP_DISPATCH_CALLBACK = WM_APP + 101;

// Мост между Flutter и нативными возможностями Windows (SMTC, Win32, DND, игры, мессенджеры).
class NativeBridge {
 public:
  NativeBridge(flutter::FlutterEngine* engine, Win32Window* window);
  ~NativeBridge();

  // Выполняет все отложенные коллбэки, запланированные фоновыми потоками на UI-потоке.
  void DrainUiCallbacks();

 private:
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  void PostToUiThread(std::function<void()> callback);

  // Асинхронные SMTC и Notification Listener методы (MTA-поток C++/WinRT).
  flutter::EncodableValue FetchCurrentMediaTrack();
  bool ExecuteMediaCommand(const std::string& command);
  std::string CheckNotificationAccessStatus();
  flutter::EncodableValue PollSystemNotifications(bool remove_from_action_center,
                                                  bool only_messengers);

  // Синхронные Win32-методы.
  flutter::EncodableValue GetActiveAppInfo();
  bool IsFullscreenActive();
  flutter::EncodableValue PollMessengerWindows();
  bool FocusWindowByHandle(int64_t hwnd_value);
  bool OpenOrFocusApp(const std::string& kind, int64_t hwnd_value);
  bool PlaySoundEffect(const std::string& kind, const std::string& custom_path,
                       bool loop);
  void StopSound();
  std::string PickWavFile();
  bool TrySetSystemDnd(bool enabled);
  bool IsRunOnStartupEnabled();
  bool SetRunOnStartup(bool enabled);

  Win32Window* window_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::atomic<bool> destroyed_{false};

  std::mutex callback_mutex_;
  std::queue<std::function<void()>> ui_callbacks_;

  // Кэш обложки трека по ключу (title + artist), чтобы не читать поток повторно.
  std::mutex thumb_cache_mutex_;
  std::string cached_thumb_key_;
  std::vector<uint8_t> cached_thumb_bytes_;
};

#endif  // RUNNER_NATIVE_BRIDGE_H_

