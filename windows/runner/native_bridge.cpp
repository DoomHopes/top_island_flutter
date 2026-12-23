#include "native_bridge.h"

#include <appmodel.h>
#include <commdlg.h>
#include <mmsystem.h>
#include <pdhmsg.h>
#include <psapi.h>
#include <shellapi.h>
#include <winrt/Windows.ApplicationModel.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.Control.h>
#include <winrt/Windows.Storage.Streams.h>
#include <winrt/Windows.UI.Notifications.Management.h>
#include <winrt/Windows.UI.Notifications.h>

#include <algorithm>
#include <cctype>
#include <cwctype>
#include <filesystem>
#include <regex>
#include <thread>

#include "win32_window.h"

namespace {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

std::string WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) {
    return "";
  }
  const int size = WideCharToMultiByte(CP_UTF8, 0, wide.c_str(),
                                       static_cast<int>(wide.size()), nullptr,
                                       0, nullptr, nullptr);
  if (size <= 0) {
    return "";
  }
  std::string utf8(static_cast<size_t>(size), '\0');
  WideCharToMultiByte(CP_UTF8, 0, wide.c_str(), static_cast<int>(wide.size()),
                      utf8.data(), size, nullptr, nullptr);
  return utf8;
}

uint64_t FileTimeToUInt64(const FILETIME& ft) {
  return (static_cast<uint64_t>(ft.dwHighDateTime) << 32) |
         static_cast<uint64_t>(ft.dwLowDateTime);
}

std::wstring Utf8ToWide(const std::string& utf8) {
  if (utf8.empty()) {
    return L"";
  }
  const int size = MultiByteToWideChar(
      CP_UTF8, 0, utf8.c_str(), static_cast<int>(utf8.size()), nullptr, 0);
  if (size <= 0) {
    return L"";
  }
  std::wstring wide(static_cast<size_t>(size), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, utf8.c_str(), static_cast<int>(utf8.size()),
                      wide.data(), size);
  return wide;
}

std::wstring GetExecutableDirectory() {
  wchar_t module_path[MAX_PATH * 2]{};
  const DWORD len = GetModuleFileNameW(
      nullptr, module_path, static_cast<DWORD>(std::size(module_path)));
  if (len == 0) {
    return L"";
  }
  std::wstring full(module_path, len);
  const size_t slash = full.find_last_of(L"\\/");
  return (slash == std::wstring::npos) ? L"" : full.substr(0, slash);
}

std::string ToLowerUtf8Simple(const std::string& input) {
  // Приводим к нижнему регистру через Win32 CharLowerBuffW для корректной работы с кириллицей.
  std::wstring wide = Utf8ToWide(input);
  if (wide.empty()) {
    return "";
  }
  CharLowerBuffW(wide.data(), static_cast<DWORD>(wide.size()));
  return WideToUtf8(wide);
}

bool DetectIncomingCallText(const std::string& messenger_kind,
                            const std::string& title,
                            const std::string& body) {
  if (messenger_kind.empty()) {
    return false;
  }
  const std::string text = ToLowerUtf8Simple(title + " " + body);
  return text.find("входящий звонок") != std::string::npos ||
         text.find("видеозвонок") != std::string::npos ||
         text.find("звонит") != std::string::npos ||
         text.find("incoming call") != std::string::npos ||
         text.find("video call") != std::string::npos ||
         text.find("is calling") != std::string::npos ||
         text.find("calling...") != std::string::npos;
}

bool IsLikelyCallWindowTitle(const std::string& kind,
                             const std::string& title) {
  const std::string lower = ToLowerUtf8Simple(title);
  if (kind == "telegram") {
    return lower == "call" || lower == "звонок" ||
           lower.find("входящий звонок") != std::string::npos ||
           lower.find("incoming call") != std::string::npos;
  }
  if (kind == "discord") {
    return lower.find("входящий звонок") != std::string::npos ||
           lower.find("incoming call") != std::string::npos;
  }
  return false;
}

std::string ToLowerAscii(std::string input) {
  std::transform(input.begin(), input.end(), input.begin(),
                 [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
  return input;
}

std::string GetProcessBaseName(DWORD pid) {
  HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!process) {
    return "";
  }
  wchar_t path_buf[MAX_PATH * 2]{};
  DWORD size = static_cast<DWORD>(std::size(path_buf));
  std::wstring full_path;
  if (QueryFullProcessImageNameW(process, 0, path_buf, &size)) {
    full_path.assign(path_buf, size);
  }
  CloseHandle(process);

  if (full_path.empty()) {
    return "";
  }
  const size_t slash = full_path.find_last_of(L"\\/");
  std::wstring filename =
      (slash == std::wstring::npos) ? full_path : full_path.substr(slash + 1);
  const size_t dot = filename.find_last_of(L'.');
  if (dot != std::wstring::npos) {
    filename = filename.substr(0, dot);
  }
  return WideToUtf8(filename);
}

std::string GetWindowTitleUtf8(HWND hwnd) {
  const int len = GetWindowTextLengthW(hwnd);
  if (len <= 0) {
    return "";
  }
  std::wstring buffer(static_cast<size_t>(len) + 1, L'\0');
  const int copied = GetWindowTextW(hwnd, buffer.data(), len + 1);
  buffer.resize(copied > 0 ? static_cast<size_t>(copied) : 0);
  return WideToUtf8(buffer);
}

std::string GetWindowClassUtf8(HWND hwnd) {
  wchar_t cls[256]{};
  const int len = GetClassNameW(hwnd, cls, static_cast<int>(std::size(cls)));
  if (len <= 0) {
    return "";
  }
  return WideToUtf8(std::wstring(cls, static_cast<size_t>(len)));
}

// Извлекает число прямых упоминаний / ЛС в скобках "(N)" без учёта точки "•".
int ParseDirectParenCount(const std::string& title) {
  if (title.empty()) {
    return 0;
  }
  try {
    static const std::regex kParenCount(R"(\((\d+)\))");
    std::smatch match;
    if (std::regex_search(title, match, kParenCount) && match.size() >= 2) {
      return std::stoi(match[1].str());
    }
  } catch (...) {
  }
  return 0;
}

// Извлекает число непрочитанных сообщений из заголовка окна Telegram / Discord.
int ParseUnreadCount(const std::string& title, const std::string& kind) {
  if (title.empty()) {
    return 0;
  }
  const int paren_count = ParseDirectParenCount(title);
  if (paren_count > 0) {
    return paren_count;
  }
  // Для Discord при наличии непрочитанных без упоминания в заголовке часто ставится "• " или "● ".
  if (kind == "discord") {
    if (title.find("\xE2\x80\xA2") != std::string::npos ||
        title.find("\xE2\x97\x8F") != std::string::npos) {
      return 1;
    }
  }
  return 0;
}

double GetDoubleArg(const EncodableMap& map, const std::string& key,
                    double fallback = 0.0) {
  auto it = map.find(EncodableValue(key));
  if (it == map.end()) {
    return fallback;
  }
  if (const auto* d = std::get_if<double>(&it->second)) {
    return *d;
  }
  if (const auto* i = std::get_if<int32_t>(&it->second)) {
    return static_cast<double>(*i);
  }
  if (const auto* l = std::get_if<int64_t>(&it->second)) {
    return static_cast<double>(*l);
  }
  return fallback;
}

bool GetBoolArg(const EncodableMap& map, const std::string& key,
                bool fallback = false) {
  auto it = map.find(EncodableValue(key));
  if (it == map.end()) {
    return fallback;
  }
  if (const auto* b = std::get_if<bool>(&it->second)) {
    return *b;
  }
  return fallback;
}

std::string GetStringArg(const EncodableMap& map, const std::string& key) {
  auto it = map.find(EncodableValue(key));
  if (it == map.end()) {
    return "";
  }
  if (const auto* s = std::get_if<std::string>(&it->second)) {
    return *s;
  }
  return "";
}

int64_t GetInt64Arg(const EncodableMap& map, const std::string& key) {
  auto it = map.find(EncodableValue(key));
  if (it == map.end()) {
    return 0;
  }
  if (const auto* i64 = std::get_if<int64_t>(&it->second)) {
    return *i64;
  }
  if (const auto* i32 = std::get_if<int32_t>(&it->second)) {
    return static_cast<int64_t>(*i32);
  }
  return 0;
}

std::wstring GetEnvWide(const wchar_t* name) {
  DWORD required = GetEnvironmentVariableW(name, nullptr, 0);
  if (required == 0) {
    return L"";
  }
  std::wstring value(required, L'\0');
  DWORD written = GetEnvironmentVariableW(name, value.data(), required);
  value.resize(written);
  return value;
}

bool HasCurrentPackageIdentity() {
  UINT32 length = 0;
  const LONG rc = GetCurrentPackageFullName(&length, nullptr);
  return rc == ERROR_INSUFFICIENT_BUFFER && length > 0;
}

std::string DetectMessengerKindFromApp(const std::string& app_name,
                                       const std::string& app_id) {
  const std::string combined = ToLowerAscii(app_name + " " + app_id);
  if (combined.find("telegram") != std::string::npos ||
      combined.find("ayugram") != std::string::npos ||
      combined.find("unigram") != std::string::npos ||
      combined.find("kotatogram") != std::string::npos) {
    return "telegram";
  }
  if (combined.find("discord") != std::string::npos ||
      combined.find("vesktop") != std::string::npos) {
    return "discord";
  }
  return "";
}

bool LaunchExecutableIfExists(const std::wstring& exe_path,
                              const std::wstring& args = L"") {
  if (exe_path.empty() || !std::filesystem::exists(exe_path)) {
    return false;
  }
  const HINSTANCE res = ShellExecuteW(
      nullptr, L"open", exe_path.c_str(),
      args.empty() ? nullptr : args.c_str(), nullptr, SW_SHOWNORMAL);
  return reinterpret_cast<intptr_t>(res) > 32;
}

bool ForceBringWindowToForeground(HWND target) {
  if (!target || !IsWindow(target)) {
    return false;
  }
  if (IsIconic(target)) {
    ShowWindow(target, SW_RESTORE);
  } else {
    ShowWindow(target, SW_SHOW);
  }

  AllowSetForegroundWindow(ASFW_ANY);
  HWND current_fg = GetForegroundWindow();
  const DWORD current_tid = GetCurrentThreadId();
  const DWORD fg_tid =
      current_fg ? GetWindowThreadProcessId(current_fg, nullptr) : 0;
  const DWORD target_tid = GetWindowThreadProcessId(target, nullptr);

  if (fg_tid != 0 && fg_tid != current_tid) {
    AttachThreadInput(current_tid, fg_tid, TRUE);
  }
  if (target_tid != 0 && target_tid != current_tid) {
    AttachThreadInput(current_tid, target_tid, TRUE);
  }

  BringWindowToTop(target);
  const BOOL ok = SetForegroundWindow(target);

  if (target_tid != 0 && target_tid != current_tid) {
    AttachThreadInput(current_tid, target_tid, FALSE);
  }
  if (fg_tid != 0 && fg_tid != current_tid) {
    AttachThreadInput(current_tid, fg_tid, FALSE);
  }

  return ok != FALSE;
}

struct MessengerEnumContext {
  HWND own_hwnd;
  EncodableList results;
};

BOOL CALLBACK EnumMessengerWindowsProc(HWND hwnd, LPARAM lparam) {
  auto* ctx = reinterpret_cast<MessengerEnumContext*>(lparam);
  if (!ctx || hwnd == ctx->own_hwnd) {
    return TRUE;
  }
  if (GetWindow(hwnd, GW_OWNER) != nullptr) {
    return TRUE;
  }

  const std::string title = GetWindowTitleUtf8(hwnd);
  if (title.empty()) {
    return TRUE;
  }

  DWORD pid = 0;
  GetWindowThreadProcessId(hwnd, &pid);
  if (pid == 0) {
    return TRUE;
  }

  const std::string proc = ToLowerAscii(GetProcessBaseName(pid));
  std::string kind;
  if (proc == "telegram" || proc == "ayugram" || proc == "unigram" ||
      proc == "kotatogram") {
    kind = "telegram";
  } else if (proc == "discord" || proc == "vesktop" || proc == "discordptb" ||
             proc == "discordcanary") {
    kind = "discord";
  } else {
    return TRUE;
  }

  const int unread = ParseUnreadCount(title, kind);
  const int direct_mentions = ParseDirectParenCount(title);
  const bool is_call_window = IsLikelyCallWindowTitle(kind, title);
  EncodableMap item;
  item[EncodableValue("kind")] = EncodableValue(kind);
  item[EncodableValue("hwnd")] =
      EncodableValue(static_cast<int64_t>(reinterpret_cast<intptr_t>(hwnd)));
  item[EncodableValue("windowTitle")] = EncodableValue(title);
  item[EncodableValue("unreadCount")] = EncodableValue(unread);
  item[EncodableValue("directMentionCount")] = EncodableValue(direct_mentions);
  item[EncodableValue("isCallWindow")] = EncodableValue(is_call_window);
  ctx->results.push_back(EncodableValue(std::move(item)));
  return TRUE;
}

}  // namespace

NativeBridge::NativeBridge(flutter::FlutterEngine* engine, Win32Window* window)
    : window_(window) {
  InitGpuPdhQuery();
  SampleCpuPercent();

  channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      engine->messenger(), "top_island/native",
      &flutter::StandardMethodCodec::GetInstance());

  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<EncodableValue>> result) {
        HandleMethodCall(call, std::move(result));
      });
}

NativeBridge::~NativeBridge() {
  destroyed_.store(true);
  if (channel_) {
    channel_->SetMethodCallHandler(nullptr);
  }
  if (gpu_pdh_query_) {
    PdhCloseQuery(gpu_pdh_query_);
    gpu_pdh_query_ = nullptr;
    gpu_pdh_counter_ = nullptr;
  }
}

void NativeBridge::PostToUiThread(std::function<void()> callback) {
  if (destroyed_.load() || !window_) {
    return;
  }
  HWND hwnd = window_->GetHandle();
  if (!hwnd) {
    return;
  }
  {
    std::lock_guard<std::mutex> lock(callback_mutex_);
    ui_callbacks_.push(std::move(callback));
  }
  PostMessageW(hwnd, WM_APP_DISPATCH_CALLBACK, 0, 0);
}

void NativeBridge::DrainUiCallbacks() {
  std::queue<std::function<void()>> local;
  {
    std::lock_guard<std::mutex> lock(callback_mutex_);
    std::swap(local, ui_callbacks_);
  }
  while (!local.empty()) {
    auto fn = std::move(local.front());
    local.pop();
    if (fn) {
      fn();
    }
  }
}

void NativeBridge::HandleMethodCall(
    const flutter::MethodCall<EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<EncodableValue>> result) {
  const std::string& method = call.method_name();

  if (method == "setInteractiveRect") {
    const auto* args = std::get_if<EncodableMap>(call.arguments());
    if (!args || !window_) {
      result->Error("INVALID_ARGS", "Ожидалась карта координат прямоугольника");
      return;
    }
    const double left = GetDoubleArg(*args, "left");
    const double top = GetDoubleArg(*args, "top");
    const double width = GetDoubleArg(*args, "width", 220.0);
    const double height = GetDoubleArg(*args, "height", 40.0);
    const double radius = GetDoubleArg(*args, "cornerRadius", 20.0);
    window_->SetInteractiveRegion(left, top, width, height, radius);
    result->Success();
    return;
  }

  if (method == "setWindowVisible") {
    const auto* visible = std::get_if<bool>(call.arguments());
    if (!visible || !window_) {
      result->Error("INVALID_ARGS", "Ожидался bool для setWindowVisible");
      return;
    }
    window_->SetVisible(*visible);
    result->Success();
    return;
  }

  if (method == "getActiveAppInfo") {
    result->Success(GetActiveAppInfo());
    return;
  }

  if (method == "getSystemMetrics") {
    result->Success(GetSystemMetricsSnapshot());
    return;
  }

  if (method == "isFullscreenActive") {
    result->Success(EncodableValue(IsFullscreenActive()));
    return;
  }

  if (method == "pollMessengerWindows") {
    result->Success(PollMessengerWindows());
    return;
  }

  if (method == "focusWindow") {
    int64_t hwnd_val = 0;
    if (const auto* i64 = std::get_if<int64_t>(call.arguments())) {
      hwnd_val = *i64;
    } else if (const auto* i32 = std::get_if<int32_t>(call.arguments())) {
      hwnd_val = static_cast<int64_t>(*i32);
    }
    result->Success(EncodableValue(FocusWindowByHandle(hwnd_val)));
    return;
  }

  if (method == "openOrFocusApp") {
    const auto* args = std::get_if<EncodableMap>(call.arguments());
    if (!args) {
      result->Error("INVALID_ARGS", "Ожидалась карта параметров openOrFocusApp");
      return;
    }
    const std::string kind = GetStringArg(*args, "kind");
    const int64_t hwnd_val = GetInt64Arg(*args, "hwnd");
    result->Success(EncodableValue(OpenOrFocusApp(kind, hwnd_val)));
    return;
  }

  if (method == "getNotificationAccessStatus") {
    auto shared_result =
        std::shared_ptr<flutter::MethodResult<EncodableValue>>(
            std::move(result));
    std::thread([this, shared_result]() {
      if (destroyed_.load()) {
        return;
      }
      const std::string status = CheckNotificationAccessStatus();
      PostToUiThread([shared_result, status]() {
        shared_result->Success(EncodableValue(status));
      });
    }).detach();
    return;
  }

  if (method == "pollSystemNotifications") {
    const auto* args = std::get_if<EncodableMap>(call.arguments());
    const bool remove_from_ac =
        args ? GetBoolArg(*args, "removeFromActionCenter", true) : true;
    const bool only_messengers =
        args ? GetBoolArg(*args, "onlyMessengers", false) : false;

    auto shared_result =
        std::shared_ptr<flutter::MethodResult<EncodableValue>>(
            std::move(result));
    std::thread([this, remove_from_ac, only_messengers, shared_result]() {
      if (destroyed_.load()) {
        return;
      }
      EncodableValue payload =
          PollSystemNotifications(remove_from_ac, only_messengers);
      PostToUiThread([shared_result, payload = std::move(payload)]() {
        shared_result->Success(payload);
      });
    }).detach();
    return;
  }

  if (method == "openNotificationSettings") {
    ShellExecuteW(nullptr, L"open", L"ms-settings:notifications", nullptr,
                  nullptr, SW_SHOWNORMAL);
    result->Success();
    return;
  }

  if (method == "restoreWindowsBanners") {
    result->Success();
    return;
  }

  if (method == "setSystemDnd") {
    const auto* enabled = std::get_if<bool>(call.arguments());
    if (!enabled) {
      result->Error("INVALID_ARGS", "Ожидался bool для setSystemDnd");
      return;
    }
    result->Success(EncodableValue(TrySetSystemDnd(*enabled)));
    return;
  }

  if (method == "isRunOnStartupEnabled") {
    result->Success(EncodableValue(IsRunOnStartupEnabled()));
    return;
  }

  if (method == "setRunOnStartup") {
    const auto* enabled = std::get_if<bool>(call.arguments());
    if (!enabled) {
      result->Error("INVALID_ARGS", "Ожидался bool для setRunOnStartup");
      return;
    }
    result->Success(EncodableValue(SetRunOnStartup(*enabled)));
    return;
  }

  if (method == "playAlertSound") {
    PlaySoundEffect("systemMessage", "", false);
    result->Success();
    return;
  }

  if (method == "playSoundEffect") {
    const auto* args = std::get_if<EncodableMap>(call.arguments());
    if (!args) {
      result->Error("INVALID_ARGS", "Ожидалась карта параметров playSoundEffect");
      return;
    }
    const std::string kind = GetStringArg(*args, "kind");
    const std::string custom_path = GetStringArg(*args, "customPath");
    const bool loop = GetBoolArg(*args, "loop", false);
    result->Success(EncodableValue(PlaySoundEffect(kind, custom_path, loop)));
    return;
  }

  if (method == "stopSound") {
    StopSound();
    result->Success();
    return;
  }

  if (method == "pickWavFile") {
    auto shared_result =
        std::shared_ptr<flutter::MethodResult<EncodableValue>>(
            std::move(result));
    std::thread([this, shared_result]() {
      if (destroyed_.load()) {
        return;
      }
      const std::string picked = PickWavFile();
      PostToUiThread([shared_result, picked]() {
        if (picked.empty()) {
          shared_result->Success();
        } else {
          shared_result->Success(EncodableValue(picked));
        }
      });
    }).detach();
    return;
  }

  if (method == "quitApplication") {
    if (window_ && window_->GetHandle()) {
      PostMessageW(window_->GetHandle(), WM_CLOSE, 0, 0);
    }
    result->Success();
    return;
  }

  if (method == "getMediaTrack") {
    auto shared_result =
        std::shared_ptr<flutter::MethodResult<EncodableValue>>(
            std::move(result));
    std::thread([this, shared_result]() {
      if (destroyed_.load()) {
        return;
      }
      EncodableValue payload = FetchCurrentMediaTrack();
      PostToUiThread([shared_result, payload = std::move(payload)]() {
        shared_result->Success(payload);
      });
    }).detach();
    return;
  }

  if (method == "sendMediaCommand") {
    const auto* cmd = std::get_if<std::string>(call.arguments());
    if (!cmd) {
      result->Error("INVALID_ARGS", "Ожидалась строка команды");
      return;
    }
    const std::string command = *cmd;
    auto shared_result =
        std::shared_ptr<flutter::MethodResult<EncodableValue>>(
            std::move(result));
    std::thread([this, command, shared_result]() {
      if (destroyed_.load()) {
        return;
      }
      const bool ok = ExecuteMediaCommand(command);
      PostToUiThread([shared_result, ok]() {
        shared_result->Success(EncodableValue(ok));
      });
    }).detach();
    return;
  }

  result->NotImplemented();
}

EncodableValue NativeBridge::FetchCurrentMediaTrack() {
  EncodableMap map;
  map[EncodableValue("title")] = EncodableValue("");
  map[EncodableValue("artist")] = EncodableValue("");
  map[EncodableValue("album")] = EncodableValue("");
  map[EncodableValue("status")] = EncodableValue("stopped");
  map[EncodableValue("sourceAppId")] = EncodableValue("");
  map[EncodableValue("positionMs")] = EncodableValue(static_cast<int64_t>(0));
  map[EncodableValue("durationMs")] = EncodableValue(static_cast<int64_t>(0));

  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
  } catch (...) {
    // Поток уже может быть инициализирован с другой моделью апартамента.
  }

  try {
    using namespace winrt::Windows::Media::Control;
    using namespace winrt::Windows::Storage::Streams;

    auto manager_op = GlobalSystemMediaTransportControlsSessionManager::RequestAsync();
    if (!manager_op) {
      return EncodableValue(map);
    }
    auto manager = manager_op.get();
    if (!manager) {
      return EncodableValue(map);
    }

    auto session = manager.GetCurrentSession();
    if (!session) {
      return EncodableValue(map);
    }

    const std::string source_app = WideToUtf8(session.SourceAppUserModelId().c_str());
    map[EncodableValue("sourceAppId")] = EncodableValue(source_app);

    if (auto playback = session.GetPlaybackInfo()) {
      switch (playback.PlaybackStatus()) {
        case GlobalSystemMediaTransportControlsSessionPlaybackStatus::Playing:
          map[EncodableValue("status")] = EncodableValue("playing");
          break;
        case GlobalSystemMediaTransportControlsSessionPlaybackStatus::Paused:
          map[EncodableValue("status")] = EncodableValue("paused");
          break;
        case GlobalSystemMediaTransportControlsSessionPlaybackStatus::Stopped:
        case GlobalSystemMediaTransportControlsSessionPlaybackStatus::Closed:
          map[EncodableValue("status")] = EncodableValue("stopped");
          break;
        default:
          map[EncodableValue("status")] = EncodableValue("unknown");
          break;
      }
    }

    if (auto timeline = session.GetTimelineProperties()) {
      const auto duration_ms =
          std::chrono::duration_cast<std::chrono::milliseconds>(
              timeline.EndTime() - timeline.StartTime())
              .count();
      const auto position_ms =
          std::chrono::duration_cast<std::chrono::milliseconds>(
              timeline.Position() - timeline.StartTime())
              .count();
      map[EncodableValue("durationMs")] =
          EncodableValue(static_cast<int64_t>(std::max<int64_t>(0, duration_ms)));
      map[EncodableValue("positionMs")] =
          EncodableValue(static_cast<int64_t>(std::max<int64_t>(0, position_ms)));
    }

    auto props_op = session.TryGetMediaPropertiesAsync();
    if (props_op) {
      auto props = props_op.get();
      if (props) {
        const std::string title = WideToUtf8(props.Title().c_str());
        const std::string artist = WideToUtf8(props.Artist().c_str());
        const std::string album = WideToUtf8(props.AlbumTitle().c_str());

        map[EncodableValue("title")] = EncodableValue(title);
        map[EncodableValue("artist")] = EncodableValue(artist);
        map[EncodableValue("album")] = EncodableValue(album);

        const std::string thumb_key = title + "|" + artist;
        std::vector<uint8_t> thumb_bytes;
        bool cache_hit = false;

        {
          std::lock_guard<std::mutex> lock(thumb_cache_mutex_);
          if (thumb_key == cached_thumb_key_ && !thumb_key.empty()) {
            thumb_bytes = cached_thumb_bytes_;
            cache_hit = true;
          }
        }

        if (!cache_hit) {
          auto thumb_ref = props.Thumbnail();
          if (thumb_ref) {
            auto open_op = thumb_ref.OpenReadAsync();
            if (open_op) {
              auto stream = open_op.get();
              if (stream) {
                const uint64_t raw_size = stream.Size();
                // Ограничиваем размер обложки (до 4 МБ) для безопасности памяти.
                if (raw_size > 0 && raw_size <= 4 * 1024 * 1024) {
                  Buffer buffer(static_cast<uint32_t>(raw_size));
                  auto read_op = stream.ReadAsync(
                      buffer, static_cast<uint32_t>(raw_size),
                      InputStreamOptions::ReadAhead);
                  if (read_op) {
                    auto filled = read_op.get();
                    if (filled && filled.Length() > 0) {
                      const uint8_t* ptr = filled.data();
                      thumb_bytes.assign(ptr, ptr + filled.Length());
                    }
                  }
                }
                stream.Close();
              }
            }
          }

          std::lock_guard<std::mutex> lock(thumb_cache_mutex_);
          cached_thumb_key_ = thumb_key;
          cached_thumb_bytes_ = thumb_bytes;
        }

        if (!thumb_bytes.empty()) {
          map[EncodableValue("thumbnailBytes")] = EncodableValue(thumb_bytes);
        }
      }
    }
  } catch (...) {
    // Любые сбои WinRT/COM перехватываются и не могут уронить приложение.
  }

  return EncodableValue(map);
}

bool NativeBridge::ExecuteMediaCommand(const std::string& command) {
  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
  } catch (...) {
  }

  try {
    using namespace winrt::Windows::Media::Control;
    auto manager_op = GlobalSystemMediaTransportControlsSessionManager::RequestAsync();
    if (!manager_op) {
      return false;
    }
    auto manager = manager_op.get();
    if (!manager) {
      return false;
    }
    auto session = manager.GetCurrentSession();
    if (!session) {
      return false;
    }

    if (command == "playPause") {
      auto op = session.TryTogglePlayPauseAsync();
      return op ? op.get() : false;
    }
    if (command == "next") {
      auto op = session.TrySkipNextAsync();
      return op ? op.get() : false;
    }
    if (command == "previous") {
      auto op = session.TrySkipPreviousAsync();
      return op ? op.get() : false;
    }
  } catch (...) {
  }
  return false;
}

EncodableValue NativeBridge::GetActiveAppInfo() {
  HWND fg = GetForegroundWindow();
  if (!fg || (window_ && fg == window_->GetHandle())) {
    return EncodableValue();
  }

  const std::string cls = GetWindowClassUtf8(fg);
  if (cls == "Progman" || cls == "WorkerW" || cls == "Shell_TrayWnd" ||
      cls == "Shell_SecondaryTrayWnd") {
    return EncodableValue();
  }

  DWORD pid = 0;
  GetWindowThreadProcessId(fg, &pid);
  if (pid == 0 || pid == GetCurrentProcessId()) {
    return EncodableValue();
  }

  const std::string proc = GetProcessBaseName(pid);
  if (proc.empty()) {
    return EncodableValue();
  }

  EncodableMap map;
  map[EncodableValue("processName")] = EncodableValue(proc);
  map[EncodableValue("windowTitle")] = EncodableValue(GetWindowTitleUtf8(fg));
  return EncodableValue(map);
}

bool NativeBridge::IsFullscreenActive() {
  // 1. Официальное состояние уведомлений оболочки Windows (игры Direct3D, презентации).
  QUERY_USER_NOTIFICATION_STATE state = QUNS_ACCEPTS_NOTIFICATIONS;
  if (SUCCEEDED(SHQueryUserNotificationState(&state))) {
    if (state == QUNS_BUSY || state == QUNS_RUNNING_D3D_FULL_SCREEN ||
        state == QUNS_PRESENTATION_MODE) {
      return true;
    }
  }

  // 2. Проверка borderless fullscreen игр и полноэкранного видео в браузере.
  HWND fg = GetForegroundWindow();
  if (!fg || (window_ && fg == window_->GetHandle())) {
    return false;
  }

  DWORD pid = 0;
  GetWindowThreadProcessId(fg, &pid);
  if (pid == GetCurrentProcessId()) {
    return false;
  }

  const std::string cls = GetWindowClassUtf8(fg);
  if (cls == "Progman" || cls == "WorkerW" || cls == "Shell_TrayWnd" ||
      cls == "Shell_SecondaryTrayWnd") {
    return false;
  }

  RECT win_rect{};
  if (!GetWindowRect(fg, &win_rect)) {
    return false;
  }

  HMONITOR monitor = MonitorFromWindow(fg, MONITOR_DEFAULTTONEAREST);
  MONITORINFO mi{};
  mi.cbSize = sizeof(mi);
  if (!GetMonitorInfoW(monitor, &mi)) {
    return false;
  }

  const bool covers_monitor =
      win_rect.left <= mi.rcMonitor.left &&
      win_rect.top <= mi.rcMonitor.top &&
      win_rect.right >= mi.rcMonitor.right &&
      win_rect.bottom >= mi.rcMonitor.bottom;

  if (!covers_monitor) {
    return false;
  }

  // Исключаем обычные развёрнутые окна с заголовком — только безрамочный полноэкранный режим.
  const LONG style = GetWindowLongW(fg, GWL_STYLE);
  const bool has_caption = (style & WS_CAPTION) == WS_CAPTION;
  return !has_caption;
}

EncodableValue NativeBridge::PollMessengerWindows() {
  MessengerEnumContext ctx{};
  ctx.own_hwnd = window_ ? window_->GetHandle() : nullptr;
  EnumWindows(EnumMessengerWindowsProc, reinterpret_cast<LPARAM>(&ctx));
  return EncodableValue(std::move(ctx.results));
}

bool NativeBridge::FocusWindowByHandle(int64_t hwnd_value) {
  if (hwnd_value == 0) {
    return false;
  }
  HWND target = reinterpret_cast<HWND>(static_cast<intptr_t>(hwnd_value));
  return ForceBringWindowToForeground(target);
}

bool NativeBridge::OpenOrFocusApp(const std::string& kind, int64_t hwnd_value) {
  // 1. Если есть валидное видимое или свёрнутое окно — поднимаем его на передний план.
  if (hwnd_value != 0) {
    HWND target = reinterpret_cast<HWND>(static_cast<intptr_t>(hwnd_value));
    if (IsWindow(target) && (IsWindowVisible(target) || IsIconic(target))) {
      if (ForceBringWindowToForeground(target)) {
        return true;
      }
    }
  }

  // 2. Иначе запускаем/разворачиваем из трея через исполняемый файл или URI-схему.
  const std::wstring appdata = GetEnvWide(L"APPDATA");
  const std::wstring localappdata = GetEnvWide(L"LOCALAPPDATA");

  if (kind == "telegram") {
    if (LaunchExecutableIfExists(appdata + L"\\Telegram Desktop\\Telegram.exe")) {
      return true;
    }
    if (LaunchExecutableIfExists(localappdata + L"\\Telegram Desktop\\Telegram.exe")) {
      return true;
    }
    if (LaunchExecutableIfExists(localappdata + L"\\AyuGram Desktop\\AyuGram.exe")) {
      return true;
    }
    const HINSTANCE uri_res = ShellExecuteW(
        nullptr, L"open", L"tg://", nullptr, nullptr, SW_SHOWNORMAL);
    return reinterpret_cast<intptr_t>(uri_res) > 32;
  }

  if (kind == "discord") {
    if (LaunchExecutableIfExists(localappdata + L"\\Discord\\Update.exe",
                                 L"--processStart Discord.exe")) {
      return true;
    }
    if (LaunchExecutableIfExists(localappdata + L"\\Vesktop\\Vesktop.exe")) {
      return true;
    }
    const HINSTANCE uri_res = ShellExecuteW(
        nullptr, L"open", L"discord://", nullptr, nullptr, SW_SHOWNORMAL);
    return reinterpret_cast<intptr_t>(uri_res) > 32;
  }

  return FocusWindowByHandle(hwnd_value);
}

std::string NativeBridge::CheckNotificationAccessStatus() {
  if (!HasCurrentPackageIdentity()) {
    return "noPackageIdentity";
  }

  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
  } catch (...) {
  }

  try {
    using namespace winrt::Windows::UI::Notifications::Management;
    auto listener = UserNotificationListener::Current();
    if (!listener) {
      return "unspecified";
    }
    auto op = listener.RequestAccessAsync();
    if (!op) {
      return "unspecified";
    }
    const auto status = op.get();
    switch (status) {
      case UserNotificationListenerAccessStatus::Allowed:
        EnsureNotificationEventSubscribed();
        return "allowed";
      case UserNotificationListenerAccessStatus::Denied:
        return "denied";
      default:
        return "unspecified";
    }
  } catch (...) {
    return "unspecified";
  }
}

void NativeBridge::EnsureNotificationEventSubscribed() {
  bool expected = false;
  if (!notification_event_subscribed_.compare_exchange_strong(expected, true)) {
    return;
  }

  try {
    using namespace winrt::Windows::UI::Notifications::Management;
    auto listener = UserNotificationListener::Current();
    if (!listener) {
      notification_event_subscribed_.store(false);
      return;
    }
    listener.NotificationChanged(
        [this](const UserNotificationListener&,
               const winrt::Windows::UI::Notifications::
                   UserNotificationChangedEventArgs& args) {
          if (destroyed_.load()) {
            return;
          }
          if (args.ChangeKind() ==
              winrt::Windows::UI::Notifications::
                  UserNotificationChangedKind::Added) {
            PostToUiThread([this]() {
              if (!destroyed_.load() && channel_) {
                channel_->InvokeMethod("onSystemNotificationSignal", nullptr);
              }
            });
          }
        });
  } catch (...) {
    notification_event_subscribed_.store(false);
  }
}

EncodableValue NativeBridge::PollSystemNotifications(
    bool remove_from_action_center, bool only_messengers) {
  EncodableList list;
  if (!HasCurrentPackageIdentity()) {
    return EncodableValue(std::move(list));
  }

  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
  } catch (...) {
  }

  try {
    using namespace winrt::Windows::UI::Notifications;
    using namespace winrt::Windows::UI::Notifications::Management;

    auto listener = UserNotificationListener::Current();
    if (!listener) {
      return EncodableValue(std::move(list));
    }
    if (listener.GetAccessStatus() !=
        UserNotificationListenerAccessStatus::Allowed) {
      return EncodableValue(std::move(list));
    }

    auto op = listener.GetNotificationsAsync(NotificationKinds::Toast);
    if (!op) {
      return EncodableValue(std::move(list));
    }
    auto notifications = op.get();
    if (!notifications) {
      return EncodableValue(std::move(list));
    }

    for (const auto& notif : notifications) {
      try {
        const uint32_t id = notif.Id();
        std::string app_name;
        std::string app_id;
        std::vector<uint8_t> icon_bytes;

        if (auto app_info = notif.AppInfo()) {
          app_id = WideToUtf8(app_info.AppUserModelId().c_str());
          if (auto display = app_info.DisplayInfo()) {
            app_name = WideToUtf8(display.DisplayName().c_str());
            // Читаем и кэшируем логотип приложения-отправителя (64x64) для показа в острове.
            const std::string logo_key = app_id.empty() ? app_name : app_id;
            bool logo_cached = false;
            if (!logo_key.empty()) {
              std::lock_guard<std::mutex> lock(app_logo_cache_mutex_);
              auto it = app_logo_cache_.find(logo_key);
              if (it != app_logo_cache_.end()) {
                icon_bytes = it->second;
                logo_cached = true;
              }
            }
            if (!logo_cached && !logo_key.empty()) {
              try {
                using namespace winrt::Windows::Storage::Streams;
                auto logo_ref =
                    display.GetLogo(winrt::Windows::Foundation::Size{64.0f, 64.0f});
                if (logo_ref) {
                  auto open_op = logo_ref.OpenReadAsync();
                  if (open_op) {
                    auto stream = open_op.get();
                    if (stream) {
                      const uint64_t raw_size = stream.Size();
                      if (raw_size > 0 && raw_size <= 512 * 1024) {
                        Buffer buffer(static_cast<uint32_t>(raw_size));
                        auto read_op = stream.ReadAsync(
                            buffer, static_cast<uint32_t>(raw_size),
                            InputStreamOptions::ReadAhead);
                        if (read_op) {
                          auto filled = read_op.get();
                          if (filled && filled.Length() > 0) {
                            const uint8_t* ptr = filled.data();
                            icon_bytes.assign(ptr, ptr + filled.Length());
                          }
                        }
                      }
                      stream.Close();
                    }
                  }
                }
              } catch (...) {
              }
              std::lock_guard<std::mutex> lock(app_logo_cache_mutex_);
              if (app_logo_cache_.size() > 64) {
                app_logo_cache_.clear();
              }
              app_logo_cache_[logo_key] = icon_bytes;
            }
          }
        }

        const std::string messenger_kind =
            DetectMessengerKindFromApp(app_name, app_id);
        if (only_messengers && messenger_kind.empty()) {
          continue;
        }

        std::string title;
        std::string body;
        if (auto inner = notif.Notification()) {
          if (auto visual = inner.Visual()) {
            if (auto binding = visual.GetBinding(
                    KnownNotificationBindings::ToastGeneric())) {
              auto texts = binding.GetTextElements();
              uint32_t idx = 0;
              for (const auto& text_el : texts) {
                const std::string line = WideToUtf8(text_el.Text().c_str());
                if (line.empty()) continue;
                if (idx == 0) {
                  title = line;
                } else {
                  if (!body.empty()) body += " · ";
                  body += line;
                }
                ++idx;
              }
            }
          }
        }

        const auto created = notif.CreationTime();
        const auto sys_time = winrt::clock::to_sys(created);
        const int64_t epoch_ms =
            std::chrono::duration_cast<std::chrono::milliseconds>(
                sys_time.time_since_epoch())
                .count();

        const bool is_incoming_call =
            DetectIncomingCallText(messenger_kind, title, body);

        EncodableMap item;
        item[EncodableValue("id")] = EncodableValue(static_cast<int64_t>(id));
        item[EncodableValue("appName")] =
            EncodableValue(app_name.empty() ? "Windows" : app_name);
        item[EncodableValue("appId")] = EncodableValue(app_id);
        item[EncodableValue("title")] = EncodableValue(title);
        item[EncodableValue("body")] = EncodableValue(body);
        item[EncodableValue("receivedAtMs")] = EncodableValue(epoch_ms);
        item[EncodableValue("messengerKind")] = EncodableValue(messenger_kind);
        item[EncodableValue("isIncomingCall")] =
            EncodableValue(is_incoming_call);
        if (!icon_bytes.empty()) {
          item[EncodableValue("iconBytes")] = EncodableValue(icon_bytes);
        }
        list.push_back(EncodableValue(std::move(item)));

        // Убираем перехваченное уведомление из бокового меню Windows.
        if (remove_from_action_center) {
          listener.RemoveNotification(id);
        }
      } catch (...) {
      }
    }
  } catch (...) {
  }

  return EncodableValue(std::move(list));
}

bool NativeBridge::PlaySoundEffect(const std::string& kind,
                                   const std::string& custom_path, bool loop) {
  std::wstring target_path;

  if (!custom_path.empty()) {
    const std::wstring candidate = Utf8ToWide(custom_path);
    if (!candidate.empty() && std::filesystem::exists(candidate)) {
      target_path = candidate;
    }
  }

  if (target_path.empty()) {
    std::wstring file_name = L"system_msg.wav";
    if (kind == "telegramMessage") {
      file_name = L"telegram_msg.wav";
    } else if (kind == "discordMessage") {
      file_name = L"discord_msg.wav";
    } else if (kind == "incomingCall") {
      file_name = L"incoming_call.wav";
    }
    const std::wstring exe_dir = GetExecutableDirectory();
    if (!exe_dir.empty()) {
      const std::wstring bundled = exe_dir + L"\\sounds\\" + file_name;
      if (std::filesystem::exists(bundled)) {
        target_path = bundled;
      }
    }
  }

  if (target_path.empty()) {
    return PlaySoundW(L"SystemNotification", nullptr, SND_ALIAS | SND_ASYNC) !=
           FALSE;
  }

  DWORD flags = SND_FILENAME | SND_ASYNC | SND_NODEFAULT;
  if (loop) {
    flags |= SND_LOOP;
  }
  return PlaySoundW(target_path.c_str(), nullptr, flags) != FALSE;
}

void NativeBridge::StopSound() { PlaySoundW(nullptr, nullptr, 0); }

std::string NativeBridge::PickWavFile() {
  wchar_t file_buf[MAX_PATH * 2]{};
  OPENFILENAMEW ofn{};
  ofn.lStructSize = sizeof(ofn);
  ofn.hwndOwner = nullptr;
  ofn.lpstrFilter = L"WAV аудиофайлы (*.wav)\0*.wav\0Все файлы (*.*)\0*.*\0";
  ofn.lpstrFile = file_buf;
  ofn.nMaxFile = static_cast<DWORD>(std::size(file_buf));
  ofn.lpstrTitle = L"Выберите звук уведомления (.wav)";
  ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR;

  if (GetOpenFileNameW(&ofn)) {
    return WideToUtf8(std::wstring(file_buf));
  }
  return "";
}

bool NativeBridge::TrySetSystemDnd(bool enabled) {
  // Обновляем параметр показа системных всплывающих уведомлений в профиле пользователя.
  HKEY key = nullptr;
  const LONG opened = RegCreateKeyExW(
      HKEY_CURRENT_USER,
      L"Software\\Microsoft\\Windows\\CurrentVersion\\PushNotifications", 0,
      nullptr, REG_OPTION_NON_VOLATILE, KEY_SET_VALUE, nullptr, &key, nullptr);
  if (opened != ERROR_SUCCESS || !key) {
    return false;
  }
  const DWORD toast_enabled = enabled ? 0 : 1;
  const LONG written = RegSetValueExW(
      key, L"ToastEnabled", 0, REG_DWORD,
      reinterpret_cast<const BYTE*>(&toast_enabled), sizeof(toast_enabled));
  RegCloseKey(key);
  return written == ERROR_SUCCESS;
}

bool NativeBridge::IsRunOnStartupEnabled() {
  HKEY key = nullptr;
  const LONG opened = RegOpenKeyExW(
      HKEY_CURRENT_USER,
      L"Software\\Microsoft\\Windows\\CurrentVersion\\Run", 0, KEY_QUERY_VALUE,
      &key);
  if (opened != ERROR_SUCCESS || !key) {
    return false;
  }
  DWORD type = 0;
  DWORD size = 0;
  const LONG queried =
      RegQueryValueExW(key, L"TopIsland", nullptr, &type, nullptr, &size);
  RegCloseKey(key);
  return queried == ERROR_SUCCESS && type == REG_SZ && size > 0;
}

bool NativeBridge::SetRunOnStartup(bool enabled) {
  HKEY key = nullptr;
  const LONG opened = RegCreateKeyExW(
      HKEY_CURRENT_USER,
      L"Software\\Microsoft\\Windows\\CurrentVersion\\Run", 0, nullptr,
      REG_OPTION_NON_VOLATILE, KEY_SET_VALUE, nullptr, &key, nullptr);
  if (opened != ERROR_SUCCESS || !key) {
    return false;
  }

  LONG status = ERROR_SUCCESS;
  if (enabled) {
    wchar_t exe_path[MAX_PATH * 2]{};
    const DWORD len =
        GetModuleFileNameW(nullptr, exe_path, static_cast<DWORD>(std::size(exe_path)));
    if (len == 0) {
      RegCloseKey(key);
      return false;
    }
    const std::wstring quoted = std::wstring(L"\"") + std::wstring(exe_path, len) + L"\"";
    status = RegSetValueExW(
        key, L"TopIsland", 0, REG_SZ,
        reinterpret_cast<const BYTE*>(quoted.c_str()),
        static_cast<DWORD>((quoted.size() + 1) * sizeof(wchar_t)));
  } else {
    status = RegDeleteValueW(key, L"TopIsland");
    if (status == ERROR_FILE_NOT_FOUND) {
      status = ERROR_SUCCESS;
    }
  }

  RegCloseKey(key);
  return status == ERROR_SUCCESS;
}

void NativeBridge::InitGpuPdhQuery() {
  if (gpu_pdh_query_) {
    return;
  }
  if (PdhOpenQueryW(nullptr, 0, &gpu_pdh_query_) != ERROR_SUCCESS) {
    gpu_pdh_query_ = nullptr;
    return;
  }
  // Используем стандартный счётчик 3D-движков GPU (как в Диспетчере задач Windows).
  PDH_STATUS st = PdhAddEnglishCounterW(
      gpu_pdh_query_, L"\\GPU Engine(*engtype_3D)\\Utilization Percentage", 0,
      &gpu_pdh_counter_);
  if (st != ERROR_SUCCESS) {
    st = PdhAddEnglishCounterW(
        gpu_pdh_query_, L"\\GPU Engine(*)\\Utilization Percentage", 0,
        &gpu_pdh_counter_);
  }
  if (st != ERROR_SUCCESS) {
    PdhCloseQuery(gpu_pdh_query_);
    gpu_pdh_query_ = nullptr;
    gpu_pdh_counter_ = nullptr;
    return;
  }
  PdhCollectQueryData(gpu_pdh_query_);
  gpu_pdh_primed_ = true;
}

double NativeBridge::SampleCpuPercent() {
  FILETIME idle_ft{}, kernel_ft{}, user_ft{};
  if (!GetSystemTimes(&idle_ft, &kernel_ft, &user_ft)) {
    return 0.0;
  }
  const uint64_t idle = FileTimeToUInt64(idle_ft);
  const uint64_t kernel = FileTimeToUInt64(kernel_ft);
  const uint64_t user = FileTimeToUInt64(user_ft);

  if (!cpu_times_initialized_) {
    prev_cpu_idle_ = idle;
    prev_cpu_kernel_ = kernel;
    prev_cpu_user_ = user;
    cpu_times_initialized_ = true;
    return 0.0;
  }

  const uint64_t d_idle = idle - prev_cpu_idle_;
  const uint64_t d_kernel = kernel - prev_cpu_kernel_;
  const uint64_t d_user = user - prev_cpu_user_;

  prev_cpu_idle_ = idle;
  prev_cpu_kernel_ = kernel;
  prev_cpu_user_ = user;

  const uint64_t total = d_kernel + d_user;
  if (total == 0) {
    return 0.0;
  }
  const double busy = static_cast<double>(total - d_idle);
  const double pct = (busy / static_cast<double>(total)) * 100.0;
  return std::clamp(pct, 0.0, 100.0);
}

double NativeBridge::SampleGpuPercent() {
  if (!gpu_pdh_query_ || !gpu_pdh_counter_) {
    return -1.0;
  }
  if (PdhCollectQueryData(gpu_pdh_query_) != ERROR_SUCCESS) {
    return -1.0;
  }
  if (!gpu_pdh_primed_) {
    gpu_pdh_primed_ = true;
    return 0.0;
  }

  DWORD buffer_size = 0;
  DWORD item_count = 0;
  PDH_STATUS st = PdhGetFormattedCounterArrayW(
      gpu_pdh_counter_, PDH_FMT_DOUBLE, &buffer_size, &item_count, nullptr);
  if (st != static_cast<PDH_STATUS>(PDH_MORE_DATA) || buffer_size == 0 ||
      item_count == 0) {
    return 0.0;
  }

  std::vector<uint8_t> buffer(buffer_size);
  auto* items =
      reinterpret_cast<PDH_FMT_COUNTERVALUE_ITEM_W*>(buffer.data());
  st = PdhGetFormattedCounterArrayW(gpu_pdh_counter_, PDH_FMT_DOUBLE,
                                    &buffer_size, &item_count, items);
  if (st != ERROR_SUCCESS) {
    return -1.0;
  }

  double total_gpu = 0.0;
  for (DWORD i = 0; i < item_count; ++i) {
    if (items[i].FmtValue.CStatus == PDH_CSTATUS_VALID_DATA ||
        items[i].FmtValue.CStatus == PDH_CSTATUS_NEW_DATA) {
      const double v = items[i].FmtValue.doubleValue;
      if (v > 0.0) {
        total_gpu += v;
      }
    }
  }
  return std::clamp(total_gpu, 0.0, 100.0);
}

EncodableValue NativeBridge::GetSystemMetricsSnapshot() {
  const double cpu = SampleCpuPercent();

  double ram_percent = 0.0;
  double ram_used_gb = 0.0;
  double ram_total_gb = 0.0;
  MEMORYSTATUSEX mem{};
  mem.dwLength = sizeof(mem);
  if (GlobalMemoryStatusEx(&mem)) {
    ram_percent = static_cast<double>(mem.dwMemoryLoad);
    constexpr double kBytesPerGb = 1024.0 * 1024.0 * 1024.0;
    ram_total_gb = static_cast<double>(mem.ullTotalPhys) / kBytesPerGb;
    ram_used_gb =
        static_cast<double>(mem.ullTotalPhys - mem.ullAvailPhys) / kBytesPerGb;
  }

  const double gpu = SampleGpuPercent();

  EncodableMap map;
  map[EncodableValue("cpuPercent")] = EncodableValue(cpu);
  map[EncodableValue("ramPercent")] = EncodableValue(ram_percent);
  map[EncodableValue("ramUsedGb")] = EncodableValue(ram_used_gb);
  map[EncodableValue("ramTotalGb")] = EncodableValue(ram_total_gb);
  if (gpu >= 0.0) {
    map[EncodableValue("gpuPercent")] = EncodableValue(gpu);
  }
  return EncodableValue(std::move(map));
}

