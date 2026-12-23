#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <string>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Устанавливаем рабочую директорию в папку .exe (критично для MSIX и автозапуска Windows).
  std::wstring data_path = L"data";
  wchar_t module_path[MAX_PATH * 2]{};
  const DWORD path_len = ::GetModuleFileNameW(
      nullptr, module_path, static_cast<DWORD>(std::size(module_path)));
  if (path_len > 0) {
    std::wstring exe_full(module_path, path_len);
    const size_t slash = exe_full.find_last_of(L"\\/");
    if (slash != std::wstring::npos) {
      const std::wstring exe_dir = exe_full.substr(0, slash);
      ::SetCurrentDirectoryW(exe_dir.c_str());
      data_path = exe_dir + L"\\data";
    }
  }

  // Гарантируем запуск единственного экземпляра Top Island.
  HANDLE single_instance_mutex =
      ::CreateMutexW(nullptr, TRUE, L"Local\\TopIslandFlutterSingleInstance");
  if (single_instance_mutex && ::GetLastError() == ERROR_ALREADY_EXISTS) {
    ::CloseHandle(single_instance_mutex);
    return EXIT_SUCCESS;
  }

  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(data_path);
  std::vector<std::string> command_line_arguments = GetCommandLineArguments();
  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(0, 0);
  // Фиксированный прозрачный холст под максимальный раскрытый размер острова.
  Win32Window::Size size(560, 440);
  if (!window.Create(L"Top Island", origin, size)) {
    if (single_instance_mutex) {
      ::CloseHandle(single_instance_mutex);
    }
    ::CoUninitialize();
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  if (single_instance_mutex) {
    ::CloseHandle(single_instance_mutex);
  }
  ::CoUninitialize();
  return EXIT_SUCCESS;
}
