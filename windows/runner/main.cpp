#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <string>

#include "app_links/app_links_plugin_c_api.h"
#include "flutter_window.h"
#include "utils.h"

namespace {

// Sign-in comes back through vivomanantial://login (after Google or the
// e-mailed magic link). Must match SupabaseConfig.authRedirectUri, the
// Android manifest and the redirect URLs allowed in the Supabase dashboard.
constexpr wchar_t kUrlScheme[] = L"vivomanantial";

// Tells Windows to open vivomanantial:// links with this executable.
//
// Written under HKEY_CURRENT_USER on every launch, so it needs no installer
// and no admin rights, and it follows the exe if the build moves (a debug
// build and a release build simply take turns owning the scheme).
void RegisterUrlScheme() {
  wchar_t exe_path[MAX_PATH] = {};
  if (::GetModuleFileNameW(nullptr, exe_path, MAX_PATH) == 0) return;

  const std::wstring key = std::wstring(L"Software\\Classes\\") + kUrlScheme;
  const std::wstring description = L"URL:Vivo Manantial";
  const std::wstring command =
      std::wstring(L"\"") + exe_path + L"\" \"%1\"";

  ::RegSetKeyValueW(HKEY_CURRENT_USER, key.c_str(), nullptr, REG_SZ,
                    description.c_str(),
                    static_cast<DWORD>((description.size() + 1) * sizeof(wchar_t)));
  ::RegSetKeyValueW(HKEY_CURRENT_USER, key.c_str(), L"URL Protocol", REG_SZ,
                    L"", sizeof(wchar_t));
  ::RegSetKeyValueW(HKEY_CURRENT_USER, (key + L"\\shell\\open\\command").c_str(),
                    nullptr, REG_SZ, command.c_str(),
                    static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t)));
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // When the browser opens a vivomanantial:// link, Windows starts a second
  // copy of the app with the link as its argument. If the app is already
  // open, hand the link to it and bow out instead of opening a new window.
  if (SendAppLinkToInstance()) {
    return EXIT_SUCCESS;
  }
  RegisterUrlScheme();

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"vivo_manantial", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
