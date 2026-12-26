// A stand-in for games in tests/runner.ps1. fake_game.exe MODE [NUMBER] [PATH]
//   window N    a window over the whole screen that closes when asked, or after N seconds
//   stubborn N  the same, but it ignores being asked
//   exit N      no window, ends after N seconds
//   leave N P   like "window", and starts P as "exit 60", which stays behind
//   start N P   starts P as "window 30" after N seconds and ends
//   slow N P    starts P, which opens its window after N seconds, and ends at once
//   later N     waits N seconds and then goes on as "window 30"
//   write N P   writes the file P
//   keys N P    like "window", and writes every key that goes down or up to the file P, "+49-49" for a press of 1
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <string>
static bool stubborn;
static HANDLE keys;
static LRESULT CALLBACK proc(HWND w, UINT m, WPARAM a, LPARAM b) {
    if (m == WM_CLOSE && stubborn) return 0;
    if (m == WM_DESTROY || m == WM_TIMER) PostQuitMessage(0);
    if (keys && (m == WM_KEYDOWN || m == WM_KEYUP)) {
        std::string word = (m == WM_KEYDOWN ? "+" : "-") + std::to_string(a);
        DWORD done;
        WriteFile(keys, word.data(), (DWORD)word.size(), &done, nullptr);
    }
    return DefWindowProcW(w, m, a, b);
}
static void begin(const std::wstring &path, const wchar_t *words) {
    std::wstring line = L"\"" + path + L"\" " + words;
    STARTUPINFOW info = {}; info.cb = sizeof info;
    PROCESS_INFORMATION made;
    CreateProcessW(nullptr, &line[0], nullptr, nullptr, FALSE, 0, nullptr, nullptr, &info, &made);
}
int wmain(int count, wchar_t **words) {
    std::wstring mode = count > 1 ? words[1] : L"window", path = count > 3 ? words[3] : L"";
    int n = count > 2 ? _wtoi(words[2]) : 60;
    if (mode == L"exit") { Sleep(n * 1000); return 0; }
    if (mode == L"start") { Sleep(n * 1000); begin(path, L"window 30"); return 0; }
    if (mode == L"slow") { begin(path, (L"later " + std::to_wstring(n)).c_str()); return 0; }
    if (mode == L"later") { Sleep(n * 1000); n = 30; }
    if (mode == L"write") {
        Sleep(n * 1000);
        CloseHandle(CreateFileW(path.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr));
        return 0;
    }
    if (mode == L"leave") begin(path, L"exit 60");
    if (mode == L"keys") keys = CreateFileW(path.c_str(), GENERIC_WRITE, FILE_SHARE_READ, nullptr, CREATE_ALWAYS, 0, nullptr);
    stubborn = mode == L"stubborn";
    WNDCLASSW c = {}; c.lpfnWndProc = proc; c.lpszClassName = L"FakeGame"; c.hInstance = GetModuleHandleW(nullptr);
    RegisterClassW(&c);
    HWND w = CreateWindowExW(0, L"FakeGame", L"Fake game", WS_POPUP | WS_VISIBLE, 0, 0, GetSystemMetrics(SM_CXSCREEN),
                             GetSystemMetrics(SM_CYSCREEN), nullptr, nullptr, c.hInstance, nullptr);
    SetTimer(w, 1, n * 1000, nullptr);
    for (MSG m; GetMessageW(&m, nullptr, 0, 0) > 0;) DispatchMessageW(&m);
    return 0;
}
