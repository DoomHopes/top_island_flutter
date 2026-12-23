#ifndef RUNNER_WIN32_WINDOW_H_
#define RUNNER_WIN32_WINDOW_H_

#include <windows.h>

#include <functional>
#include <memory>
#include <string>

// Базовое DPI-aware Win32-окно для прозрачного оверлея динамического острова.
class Win32Window {
 public:
  struct Point {
    unsigned int x;
    unsigned int y;
    Point(unsigned int x, unsigned int y) : x(x), y(y) {}
  };

  struct Size {
    unsigned int width;
    unsigned int height;
    Size(unsigned int width, unsigned int height)
        : width(width), height(height) {}
  };

  Win32Window();
  virtual ~Win32Window();

  // Создаёт безрамочное прозрачное окно поверх всех окон в верхней части экрана.
  bool Create(const std::wstring& title, const Point& origin, const Size& size);

  // Показывает окно без принудительного перехвата фокуса.
  bool Show();

  // Скрывает или показывает окно острова.
  void SetVisible(bool visible);

  // Обновляет интерактивную область (в логических пикселях); всё снаружи пропускает клики.
  void SetInteractiveRegion(double left, double top, double width,
                            double height, double corner_radius);

  // Возвращает текущий коэффициент масштабирования DPI окна.
  double GetScaleFactor() const;

  void Destroy();
  void SetChildContent(HWND content);
  HWND GetHandle();
  void SetQuitOnClose(bool quit_on_close);
  RECT GetClientArea();

 protected:
  virtual LRESULT MessageHandler(HWND window,
                                 UINT const message,
                                 WPARAM const wparam,
                                 LPARAM const lparam) noexcept;
  virtual bool OnCreate();
  virtual void OnDestroy();

 private:
  friend class WindowClassRegistrar;

  static LRESULT CALLBACK WndProc(HWND const window,
                                  UINT const message,
                                  WPARAM const wparam,
                                  LPARAM const lparam) noexcept;
  static Win32Window* GetThisFromHandle(HWND const window) noexcept;
  static void UpdateTheme(HWND const window);
  static void ConfigureTransparency(HWND const window);

  bool quit_on_close_ = false;
  double scale_factor_ = 1.0;
  HWND window_handle_ = nullptr;
  HWND child_content_ = nullptr;
};

#endif  // RUNNER_WIN32_WINDOW_H_
