// Starts one game at a time for Inlane, watches the exit button while it runs, closes it, and brings the
// cabinet back to the menu. It also swaps places with PinballX: only one of the two menus runs.
//
// Inlane writes commands to stdin and reads events from stdout, one per line, fields separated by tabs.
//   windows MAIN GLASS     the handles of Inlane's two windows
//   takeover [startup]     close PinballX                      -> took | took failed
//                          "startup": Windows has just started, and other programs still open their windows
//   play KEY=VALUE ...     start a game                        -> starting, playing, closing, ended SECONDS HOW
//   close                  the same as the exit button
//   start                  the same as a short press of Start on the plunger's controller
//   pinballx               start PinballX                      -> pinballx ready | pinballx failed
//   shutdown               ask Windows to turn off the PC      -> shutdown failed if still here
//   bye                    Inlane ends
// Without being asked it says "pinballx here" when somebody else started PinballX.
// After "bye", or when the pipe breaks because Inlane has crashed, the runner makes sure that PinballX is open,
// unless the session is shutting down.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
#include <shellapi.h>
#include <tlhelp32.h>

#include <algorithm>
#include <deque>
#include <iterator>
#include <map>
#include <mutex>
#include <set>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

using std::string;
using std::vector;
using std::wstring;
typedef std::set<DWORD> Pids;

static const int TICK = 15;
static const int EXIT_KEY = 'Q';
// Helpers of Visual Pinball that Windows starts on its behalf. They stay behind when it has to be stopped.
static const wchar_t *HELPERS[] = {L"PinUpDisplay.exe", L"PinUpPlayer.exe", L"B2SBackglassServerEXE.exe"};
// Never stopped, even if a game started them.
static const wchar_t *KEPT[] = {L"steam.exe", L"steamwebhelper.exe", L"steamservice.exe", L"PinballX.exe",
                                L"Inlane.exe", L"InlaneRunner.exe", L"explorer.exe"};

static wstring menu = L"C:\\PinballX\\PinballX.exe";
static HWND main_window, glass_window;
static std::mutex lock;
static std::deque<string> lines;
static bool pipe_closed;

// ---------- text ----------

static wstring wide(const string &text) {
    int n = MultiByteToWideChar(CP_UTF8, 0, text.data(), (int)text.size(), nullptr, 0);
    wstring out(n, 0);
    MultiByteToWideChar(CP_UTF8, 0, text.data(), (int)text.size(), &out[0], n);
    return out;
}

static void say(const string &event) {
    string line = event + "\n";
    DWORD done;
    WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), line.data(), (DWORD)line.size(), &done, nullptr);
}

static vector<string> split(const string &line) {
    vector<string> parts;
    std::stringstream in(line);
    for (string part; std::getline(in, part, '\t');) parts.push_back(part);
    return parts;
}

static void listen() {
    HANDLE in = GetStdHandle(STD_INPUT_HANDLE);
    string rest;
    char buffer[4096];
    DWORD n;
    while (ReadFile(in, buffer, sizeof buffer, &n, nullptr) && n > 0) {
        rest.append(buffer, n);
        for (size_t at; (at = rest.find('\n')) != string::npos; rest.erase(0, at + 1)) {
            string line = rest.substr(0, at);
            if (!line.empty() && line.back() == '\r') line.pop_back();
            std::lock_guard<std::mutex> hold(lock);
            lines.push_back(line);
        }
    }
    std::lock_guard<std::mutex> hold(lock);
    pipe_closed = true;
}

static bool next(string &line) {
    std::lock_guard<std::mutex> hold(lock);
    if (lines.empty()) return false;
    line = lines.front();
    lines.pop_front();
    return true;
}

// For the words that stand for a button. They count while a game runs, before the ones that wait.
static bool take(const char *word) {
    std::lock_guard<std::mutex> hold(lock);
    auto at = std::find(lines.begin(), lines.end(), word);
    if (at == lines.end()) return false;
    lines.erase(at);
    return true;
}

static bool inlane_gone() {
    std::lock_guard<std::mutex> hold(lock);
    return pipe_closed && lines.empty();
}

// ---------- processes ----------

static bool same(const wstring &a, const wchar_t *b) { return lstrcmpiW(a.c_str(), b) == 0; }

static std::map<DWORD, wstring> processes() {
    std::map<DWORD, wstring> found;
    HANDLE list = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (list == INVALID_HANDLE_VALUE) return found;
    PROCESSENTRY32W entry;
    entry.dwSize = sizeof entry;
    for (BOOL ok = Process32FirstW(list, &entry); ok; ok = Process32NextW(list, &entry))
        found[entry.th32ProcessID] = entry.szExeFile;
    CloseHandle(list);
    return found;
}

static Pids named(const wstring &name) {
    Pids found;
    for (auto &p : processes())
        if (same(name, p.second.c_str())) found.insert(p.first);
    return found;
}

static wstring file_name(const wstring &path) { return path.substr(path.find_last_of(L"\\/") + 1); }

static bool kept(const wstring &name) {
    return std::any_of(std::begin(KEPT), std::end(KEPT), [&](const wchar_t *k) { return same(name, k); });
}

static bool stop(DWORD pid) {
    HANDLE process = OpenProcess(PROCESS_TERMINATE | SYNCHRONIZE, FALSE, pid);
    if (!process) return false;
    bool ok = TerminateProcess(process, 1) && WaitForSingleObject(process, 3000) == WAIT_OBJECT_0;
    CloseHandle(process);
    return ok;
}

struct Command {
    wstring exe, args, dir;
    bool hide = false, wait = false;
};

struct Started {
    HANDLE process = nullptr, job = nullptr;
    DWORD error = 0;
    bool ok = false;
    bool alive() const { return process && WaitForSingleObject(process, 0) == WAIT_TIMEOUT; }
    Pids members() const {
        Pids found;
        if (!job) {
            if (alive()) found.insert(GetProcessId(process));
            return found;
        }
        vector<char> room(sizeof(JOBOBJECT_BASIC_PROCESS_ID_LIST) + 256 * sizeof(ULONG_PTR));
        auto *list = reinterpret_cast<JOBOBJECT_BASIC_PROCESS_ID_LIST *>(room.data());
        if (QueryInformationJobObject(job, JobObjectBasicProcessIdList, list, (DWORD)room.size(), nullptr))
            for (DWORD i = 0; i < list->NumberOfProcessIdsInList; i++) found.insert((DWORD)list->ProcessIdList[i]);
        return found;
    }
    void forget() {
        if (process) CloseHandle(process);
        if (job) CloseHandle(job);
        process = job = nullptr;
    }
};

static Started start(const Command &c, bool with_job) {
    Started s;
    wstring line = L"\"" + c.exe + L"\"" + (c.args.empty() ? L"" : L" " + c.args);
    STARTUPINFOW info = {};
    info.cb = sizeof info;
    if (c.hide) {
        info.dwFlags = STARTF_USESHOWWINDOW;
        info.wShowWindow = SW_HIDE;
    }
    PROCESS_INFORMATION made = {};
    const wchar_t *dir = c.dir.empty() ? nullptr : c.dir.c_str();
    DWORD flags = CREATE_SUSPENDED | (c.hide ? CREATE_NO_WINDOW : 0);
    if (CreateProcessW(c.exe.c_str(), &line[0], nullptr, nullptr, FALSE, flags, nullptr, dir, &info, &made)) {
        if (with_job) {
            s.job = CreateJobObjectW(nullptr, nullptr);
            JOBOBJECT_EXTENDED_LIMIT_INFORMATION limit = {};
            limit.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_BREAKAWAY_OK;
            SetInformationJobObject(s.job, JobObjectExtendedLimitInformation, &limit, sizeof limit);
            if (!AssignProcessToJobObject(s.job, made.hProcess)) {
                CloseHandle(s.job);
                s.job = nullptr;
            }
        }
        AllowSetForegroundWindow(made.dwProcessId);
        ResumeThread(made.hThread);
        CloseHandle(made.hThread);
        s.process = made.hProcess;
        s.ok = true;
        return s;
    }
    s.error = GetLastError();
    if (s.error != ERROR_ELEVATION_REQUIRED) return s;
    // Some programs are marked "run as administrator" on this PC. Windows starts those only this way.
    SHELLEXECUTEINFOW ask = {};
    ask.cbSize = sizeof ask;
    ask.fMask = SEE_MASK_NOCLOSEPROCESS | SEE_MASK_FLAG_NO_UI;
    ask.lpFile = c.exe.c_str();
    ask.lpParameters = c.args.c_str();
    ask.lpDirectory = dir;
    ask.nShow = c.hide ? SW_HIDE : SW_SHOWNORMAL;
    if (ShellExecuteExW(&ask)) {
        s.process = ask.hProcess;
        s.error = 0;
        s.ok = true;
    } else {
        s.error = GetLastError();
    }
    return s;
}

static void run_and_wait(const Command &c) {
    if (c.exe.empty()) return;
    Started s = start(c, false);
    if (s.process && c.wait) WaitForSingleObject(s.process, 15000);
    s.forget();
}

// ---------- windows ----------

// The style says the same as IsWindowVisible for these windows, and also works in a session without a screen,
// where the tests run.
static bool shown(HWND window) { return (GetWindowLongW(window, GWL_STYLE) & WS_VISIBLE) != 0; }

struct Look {
    const Pids *pids;
    HWND best = nullptr;
    long long area = 0;
};

static BOOL CALLBACK consider(HWND window, LPARAM data) {
    Look &look = *reinterpret_cast<Look *>(data);
    DWORD pid = 0;
    GetWindowThreadProcessId(window, &pid);
    if (!look.pids->count(pid) || !shown(window) || IsIconic(window)) return TRUE;
    RECT box;
    MONITORINFO screen = {};
    screen.cbSize = sizeof screen;
    GetWindowRect(window, &box);
    HMONITOR at = MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST);
    if (!GetMonitorInfoW(at, &screen) || !(screen.dwFlags & MONITORINFOF_PRIMARY)) return TRUE;
    long long area = (long long)(box.right - box.left) * (box.bottom - box.top);
    if (area > look.area) {  // windows come from front to back, so of two equal ones the front one stays
        look.area = area;
        look.best = window;
    }
    return TRUE;
}

// The largest window of these processes on the playfield, and whether it is large enough to be the game.
static HWND game_window(const Pids &pids, bool *large) {
    Look look;
    look.pids = &pids;
    EnumWindows(consider, reinterpret_cast<LPARAM>(&look));
    long long screen = (long long)GetSystemMetrics(SM_CXSCREEN) * GetSystemMetrics(SM_CYSCREEN);
    *large = look.area * 2 >= screen;
    return look.best;
}

static BOOL CALLBACK ask_to_close(HWND window, LPARAM data) {
    DWORD pid = 0;
    GetWindowThreadProcessId(window, &pid);
    if (reinterpret_cast<const Pids *>(data)->count(pid) && shown(window))
        PostMessageW(window, WM_CLOSE, 0, 0);
    return TRUE;
}

static void to_front(HWND window) {
    if (!IsWindow(window)) return;
    // Windows lets a program choose the front window only if it sent the last input. An empty mouse
    // movement counts and does nothing.
    INPUT nothing = {};
    nothing.type = INPUT_MOUSE;
    SendInput(1, &nothing, sizeof nothing);
    if (IsIconic(window)) ShowWindowAsync(window, SW_RESTORE);
    SetWindowPos(window, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_ASYNCWINDOWPOS);
    SetForegroundWindow(window);
}

static DWORD owner(HWND window) {
    DWORD pid = 0;
    if (window) GetWindowThreadProcessId(window, &pid);
    return pid;
}

// Inlane stays open under the game. Games without a backglass of their own keep Inlane's picture there.
static void step_back() {
    const UINT flags = SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS;
    if (IsWindow(main_window)) SetWindowPos(main_window, HWND_BOTTOM, 0, 0, 0, 0, flags);
    if (IsWindow(glass_window)) SetWindowPos(glass_window, HWND_BOTTOM, 0, 0, 0, 0, flags);
}

static void come_back() {
    const UINT flags = SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS;
    if (IsWindow(main_window)) SetWindowPos(main_window, HWND_NOTOPMOST, 0, 0, 0, 0, flags);
    if (IsWindow(glass_window)) SetWindowPos(glass_window, HWND_TOP, 0, 0, 0, 0, flags);
    for (int i = 0; i < 20 && IsWindow(main_window) && GetForegroundWindow() != main_window; i++) {
        to_front(main_window);
        Sleep(100);
    }
}

static BOOL CALLBACK read_screen(HMONITOR monitor, HDC, LPRECT area, LPARAM data) {
    RECT *screens = reinterpret_cast<RECT *>(data);
    MONITORINFO info = {};
    info.cbSize = sizeof info;
    if (!GetMonitorInfoW(monitor, &info)) return TRUE;
    RECT &place = screens[info.dwFlags & MONITORINFOF_PRIMARY ? 0 : 1];
    if (IsRectEmpty(&place)) place = *area;
    return TRUE;
}

// The command before a game may turn the playfield screen, which also moves the backglass screen. Inlane's
// pictures have to fit until the game covers them, and again after it. The command after a game may end before
// the screen has turned back, so the runner also looks while no game runs.
struct Screens {
    RECT areas[2] = {};
    Screens() { read(areas); }
    static void read(RECT *to) { EnumDisplayMonitors(nullptr, nullptr, read_screen, reinterpret_cast<LPARAM>(to)); }
    void follow() {
        RECT now[2] = {};
        read(now);
        for (int i = 0; i < 2; i++) {
            if (IsRectEmpty(&now[i]) || EqualRect(&now[i], &areas[i])) continue;
            areas[i] = now[i];
            HWND window = i ? glass_window : main_window;
            if (!IsWindow(window)) continue;
            SetWindowPos(window, nullptr, now[i].left, now[i].top, now[i].right - now[i].left,
                         now[i].bottom - now[i].top, SWP_NOZORDER | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS);
            // Godot limits a full screen window to the area it had at first, and the game under it would show below
            // that. Without any limit the graphics driver takes the window for a full screen game.
            if (!i) SetWindowRgn(window, CreateRectRgn(0, 0, now[i].right - now[i].left, now[i].bottom - now[i].top), TRUE);
        }
    }
};

static Screens screens;

// ---------- PinballX ----------

static bool menu_runs() { return !named(file_name(menu)).empty(); }

static bool take_over() {
    for (int i = 0; i < 20 && menu_runs(); i++) {
        for (DWORD pid : named(file_name(menu))) stop(pid);
        Sleep(50);
    }
    come_back();
    return !menu_runs();
}

static bool start_menu(bool wait_for_window) {
    Command c;
    c.exe = menu;
    c.dir = menu.substr(0, menu.find_last_of(L"\\/"));
    if (!menu_runs()) {
        Started s = start(c, false);
        if (!s.ok) return false;
        s.forget();
    }
    for (int i = 0; wait_for_window && i < 400; i++) {
        Pids pids = named(file_name(menu));
        bool large = false;
        HWND window = game_window(pids, &large);
        if (window && large) {
            to_front(window);
            return true;
        }
        if (pids.empty() && i > 20) return false;
        Sleep(100);
    }
    return menu_runs();
}

// The last act of the runner. The cabinet must not be left without a menu.
static void open_some_menu() {
    for (int i = 0; i < 3 && !GetSystemMetrics(SM_SHUTTINGDOWN) && !start_menu(true); i++) Sleep(1000);
}

// Let Windows close Inlane. If another app blocks shutdown and the player cancels,
// give the buttons back to Inlane instead of leaving the cabinet on the desktop.
static void shut_down() {
    wchar_t folder[MAX_PATH];
    UINT length = GetSystemDirectoryW(folder, MAX_PATH);
    if (!length || length >= MAX_PATH) return;
    Command c;
    c.exe = wstring(folder) + L"\\shutdown.exe";
    c.args = L"/s /t 0";  // A positive timeout would force apps with unsaved work to close.
    c.hide = true;
    Started request = start(c, false);
    if (!request.process) return;
    // The command can return before Windows starts ending the session.
    ULONGLONG until = GetTickCount64() + 10000;
    while (GetTickCount64() < until || GetSystemMetrics(SM_SHUTTINGDOWN)) {
        if (request.process && !request.alive()) {
            DWORD code = 1;
            GetExitCodeProcess(request.process, &code);
            request.forget();
            if (code != 0) return;
        }
        if (inlane_gone()) ExitProcess(0);  // No PinballX during shutdown.
        Sleep(100);
    }
    request.forget();
}

// ---------- a game ----------

struct Play {
    Command before, game, after;
    wstring process;       // the program to wait for, if it is not the one that is started
    int startup = 120000;  // how long a direct launch may stay alive without becoming the game
    int own_exit = 400;    // how long the game may take to react to the exit button by itself
    int polite = 6000;     // and after its windows were asked to close
    bool helpers = false;  // this is Visual Pinball
    wstring keys;          // see Walk
    int start = '1';       // the key for Start in this game
};

static Play read_play(const vector<string> &fields) {
    Play play;
    for (size_t i = 1; i < fields.size(); i++) {
        size_t at = fields[i].find('=');
        if (at == string::npos) continue;
        string key = fields[i].substr(0, at), text = fields[i].substr(at + 1);
        Command *c = &play.game;
        if (key.rfind("before_", 0) == 0) c = &play.before, key = key.substr(7);
        else if (key.rfind("after_", 0) == 0) c = &play.after, key = key.substr(6);
        if (key == "exe") c->exe = wide(text);
        else if (key == "args") c->args = wide(text);
        else if (key == "dir") c->dir = wide(text);
        else if (key == "hide") c->hide = text == "1";
        else if (key == "wait") c->wait = text == "1";
        else if (key == "process") play.process = wide(text);
        else if (key == "startup") play.startup = std::max(1, atoi(text.c_str()));
        else if (key == "own_exit") play.own_exit = atoi(text.c_str());
        else if (key == "keys") play.keys = wide(text);
        else if (key == "helpers") play.helpers = text == "1";
        else if (key == "polite") play.polite = atoi(text.c_str());
        else if (key == "start") play.start = atoi(text.c_str());
    }
    return play;
}

static void hold_key(BYTE key, bool down) {
    BYTE scan = (BYTE)MapVirtualKeyW(key, MAPVK_VK_TO_VSC);
    DWORD more = key >= VK_PRIOR && key <= VK_DOWN ? KEYEVENTF_EXTENDEDKEY : 0;
    keybd_event(key, scan, more | (down ? 0 : KEYEVENTF_KEYUP), 0);
}

static void press(BYTE key) {
    hold_key(key, true);
    Sleep(60);
    hold_key(key, false);
}

// Some programs have no way to name a table. For those Inlane sends the keys that walk through their own menu.
// It covers the walk with its own picture, while the program under it has the focus.
struct Walk {
    vector<int> steps;  // pairs of milliseconds to wait and the key to press then, 0 for no key
    size_t at = 0;
    ULONGLONG due = 0;
    explicit Walk(const wstring &text) {
        std::wistringstream in(text);
        for (int n; in >> n;) steps.push_back(n);
    }
    bool over() const { return at + 1 >= steps.size(); }
    void go(HWND window, ULONGLONG now) {
        if (over() || !window) return;
        if (!due) {
            due = now + steps[at];
            const UINT flags = SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS;
            if (IsWindow(main_window)) SetWindowPos(main_window, HWND_TOPMOST, 0, 0, 0, 0, flags);
        }
        if (now < due) return;
        BYTE key = (BYTE)steps[at + 1];
        if (key) {
            // The keys must not reach another program. Without the focus the walk ends, and the player sees the
            // game's own menu.
            if (GetForegroundWindow() != window) {
                to_front(window);
                if (now > due + 15000) at = steps.size();
                return;
            }
            press(key);
        }
        at += 2;
        due = GetTickCount64() + (over() ? 0 : steps[at]);
    }
};

struct ExitButton {
    bool was_down = true;  // a button that is still held from before does not count
    bool pressed() {
        SHORT state = GetAsyncKeyState(EXIT_KEY);
        bool down = (state & 0x8000) != 0;
        bool between = (state & 1) != 0;  // pressed and let go since the last look
        bool now = !was_down && (down || between);
        was_down = down;
        return take("close") || now;
    }
};

// Visual Pinball and Tiltburst read the plunger's controller themselves, and its name is in their program file.
// A key on top would count twice and add two players.
static bool knows_controller(DWORD pid) {
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!process) return false;
    wchar_t path[1024];
    DWORD length = 1024;
    bool ok = QueryFullProcessImageNameW(process, 0, path, &length);
    CloseHandle(process);
    HANDLE file = !ok ? INVALID_HANDLE_VALUE
                      : CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr);
    if (file == INVALID_HANDLE_VALUE) return false;
    LARGE_INTEGER size = {};
    string all;
    // They are small. Reading a very large program would hold up the exit button.
    if (GetFileSizeEx(file, &size) && size.QuadPart < 64 << 20) {
        all.resize((size_t)size.QuadPart);
        DWORD got = 0;
        if (!ReadFile(file, &all[0], (DWORD)all.size(), &got, nullptr)) got = 0;
        all.resize(got);
    }
    CloseHandle(file);
    return all.find("VirtuaPin") != string::npos;
}

// In some cabinets Start is wired to the VirtuaPin controller of the plunger. That is a joystick for Windows, and
// most games only know keys. They get their key for Start as long as the button is held.
struct StartButton {
    static const UINT NONE = ~0u;
    BYTE key;
    UINT stick = NONE;
    ULONGLONG searched = 0, closed = 0, told = 0;
    bool was_held = true;  // like the exit button
    bool down = false;     // the key
    DWORD asked_pid = 0;
    bool knows = false;

    explicit StartButton(int key) : key((BYTE)key) {}
    ~StartButton() {
        if (down) hold_key(key, false);
    }

    bool contact(ULONGLONG now) {
        if (take("start")) told = now + 100;
        if (now < told) return true;
        if (stick == NONE && (!searched || now - searched > 5000)) {
            searched = now;
            JOYCAPSW about;
            for (UINT i = 0; i < joyGetNumDevs() && stick == NONE; i++)
                if (joyGetDevCapsW(i, &about, sizeof about) == JOYERR_NOERROR && about.wMid == 0x1234 && about.wPid == 0x0111)
                    stick = i;
        }
        if (stick == NONE) return false;
        JOYINFOEX state = {};
        state.dwSize = sizeof state;
        state.dwFlags = JOY_RETURNBUTTONS;
        if (joyGetPosEx(stick, &state) != JOYERR_NOERROR) {
            stick = NONE;
            return false;
        }
        return (state.dwButtons & JOY_BUTTON9) != 0;
    }

    // `game` says whether the buttons belong to the game now.
    void pass_on(ULONGLONG now, bool game, DWORD front) {
        // Worn contacts also open for some milliseconds while the button is held.
        if (contact(now)) closed = now;
        bool held = closed && now - closed < 30;
        if (game && front != asked_pid) {
            asked_pid = front;
            knows = knows_controller(front);
        }
        if (held && !was_held && game && !knows) hold_key(key, down = true);
        if (down && (!held || !game)) hold_key(key, down = false);
        was_held = held;
    }
};

// A game whose start was given up can still arrive, because Steam takes its time. Nobody would watch it.
static wstring late_name;
static ULONGLONG late_until;

static void stop_late() {
    if (late_name.empty()) return;
    for (DWORD pid : named(late_name)) stop(pid);
    if (GetTickCount64() > late_until) late_name.clear();
}

static void run(const Play &play) {
    say("starting");
    late_name.clear();
    Pids helpers_before;
    for (const wchar_t *name : HELPERS)
        for (DWORD pid : named(name)) helpers_before.insert(pid);
    run_and_wait(play.before);
    screens.follow();

    bool by_name = !play.process.empty();
    // Programs found by name belong to Steam or to a starter. Only the others get a job, which finds
    // everything that a game has started.
    Started game = start(play.game, !by_name);
    string how = game.ok ? "" : "missing " + std::to_string(game.error);
    bool steam = same(file_name(play.game.exe), L"steam.exe");
    ULONGLONG begun = GetTickCount64(), starter_gone = 0, seen = 0, asked = 0, looked = 0, focused = 0, gone = 0,
              play_ended = 0, menu_looked = begun, fitted = begun;
    bool found = !by_name, playing = false, told_windows = false, escaped = false, stopped = false;
    bool startup_failed = false;
    Pids pids;
    ExitButton button;
    StartButton start_button(play.start);
    Walk walk(play.keys);

    while (how.empty()) {
        Sleep(TICK);
        ULONGLONG now = GetTickCount64();
        // F10 on this cabinet restarts PinballX when something is stuck. Then the game has to go.
        bool other_menu = false;
        if (now - menu_looked > 1000) menu_looked = now, other_menu = menu_runs();
        if (!asked && (button.pressed() || other_menu)) {
            asked = now;
            if (playing) play_ended = now;
            say("closing");
            if (!found && game.alive() && !steam) stop(GetProcessId(game.process));
        }
        DWORD front = owner(GetForegroundWindow());
        start_button.pass_on(now, !asked && walk.over() && pids.count(front), front);
        if (now - looked < (walk.over() ? 150 : 40)) continue;
        looked = now;
        if (!playing && now - fitted > 250) fitted = now, screens.follow();

        if (by_name) {
            pids = named(play.process);
            if (!pids.empty()) found = true;
            if (!found) {
                if (!game.alive() && !starter_gone) starter_gone = now;
                bool too_long = starter_gone && !steam ? now - starter_gone > 90000 : now - begun > (steam ? 180000u : 600000u);
                // After the exit button, stop_late() closes a program that is still on its way.
                if (asked ? now - asked > 3000 : too_long) how = asked ? "left" : "never";
                continue;
            }
            // Some programs start, end and start again through Steam before their window opens.
            if (!pids.empty()) gone = 0;
            else if (!gone) gone = now;
            if (pids.empty() && now - gone > (playing || asked ? 1000u : 8000u)) how = asked ? "left" : "ended";
        } else {
            pids = game.members();
            if (!pids.empty() && !game.alive()) {
                auto running = processes();
                for (auto pid = pids.begin(); pid != pids.end();)
                    pid = running.count(*pid) && !kept(running[*pid]) ? std::next(pid) : pids.erase(pid);
            }
        }
        if (!by_name && !playing && !asked && now - begun > (ULONGLONG)play.startup) {
            asked = now;
            startup_failed = true;
            say("closing");
        }
        if (startup_failed && pids.empty()) {
            how = "never";
            break;
        }
        bool large = false;
        HWND window = game_window(pids, &large);
        // A starter may end while the game that it opened goes on, or before its window is there.
        if (!by_name && !game.alive() && !large) {
            if (!gone) gone = now;
            if (pids.empty() || playing || asked || now - gone > 20000) how = asked ? "left" : "ended";
        }
        if (!how.empty()) {
            if (playing && !play_ended) play_ended = now;
            break;
        }
        if (window && !seen) seen = now;
        if (!asked) walk.go(window, now);
        if (!asked && !playing && walk.over() && window && (large || now - seen > 20000)) {
            playing = true;
            begun = now;
            if (asked) play_ended = now;
            step_back();
            say("playing");
        }
        // The buttons must reach the game, not the menu under it.
        if (playing && !asked && now - focused > 500) {
            focused = now;
            HWND front = GetForegroundWindow();
            if (!front || front == main_window || front == glass_window) to_front(window);
            // A backglass that puts itself behind everything while it loads must still cover Inlane's.
            if (now - begun < 30000) step_back();
        }

        if (!asked) continue;
        if (!told_windows && now - asked > (ULONGLONG)play.own_exit) {
            told_windows = true;
            EnumWindows(ask_to_close, reinterpret_cast<LPARAM>(&pids));
        }
        // AdvanceMAME ignores that and knows only its own key. In Visual Pinball the key would answer a question.
        if (told_windows && !escaped && !play.helpers && now - asked > (ULONGLONG)play.own_exit + 1500) {
            escaped = true;
            if (pids.count(owner(GetForegroundWindow()))) press(VK_ESCAPE);
        }
        if (!stopped && now - asked > (ULONGLONG)(play.own_exit + play.polite)) {
            stopped = true;
            auto running = processes();
            for (DWORD pid : pids)
                if (!kept(running[pid])) stop(pid);
            if (!by_name && game.alive()) stop(GetProcessId(game.process));
        }
        if (stopped && now - asked > (ULONGLONG)(play.own_exit + play.polite + 5000))
            how = "stuck";
    }
    ULONGLONG end_of_play = play_ended ? play_ended : GetTickCount64();
    ULONGLONG seconds = playing ? (end_of_play - begun) / 1000 : 0;
    if (!playing && how == "ended") how = "early";
    if (by_name && !found) {
        late_name = play.process;
        late_until = GetTickCount64() + 120000;
    }

    // What the game left behind gets a moment to end by itself.
    for (int i = 0; i < 25; i++) {
        auto running = processes();
        Pids left;
        if (game.job)
            for (DWORD pid : game.members())
                if (running.count(pid) && !kept(running[pid])) left.insert(pid);
        for (auto &p : running)
            for (const wchar_t *name : HELPERS)
                if (play.helpers && same(p.second, name) && !helpers_before.count(p.first)) left.insert(p.first);
        if (left.empty()) break;
        if (i == 10) EnumWindows(ask_to_close, reinterpret_cast<LPARAM>(&left));
        if (i == 24)
            for (DWORD pid : left) stop(pid);
        Sleep(100);
    }
    game.forget();
    run_and_wait(play.after);
    screens.follow();
    if (!inlane_gone() && !menu_runs()) come_back();
    say("ended\t" + std::to_string(seconds) + "\t" + how);
}

int wmain(int count, wchar_t **words) {
    if (count > 1) menu = words[1];
    SetProcessDPIAware();
    std::thread(listen).detach();
    say("ready");
    screens = Screens();  // the first look came before SetProcessDPIAware
    ULONGLONG looked = 0, fitted = 0, guard_until = 0;
    // Inlane is usually started from PinballX. That one does not count, because Inlane replaces it.
    bool here = menu_runs(), leaving = false;
    for (;;) {
        string line;
        while (next(line)) {
            vector<string> fields = split(line);
            string word = fields.empty() ? "" : fields[0];
            if (word == "bye") {
                // Inlane's window closes now, and Windows would bring any other program to the front.
                Sleep(300);
                open_some_menu();
                ExitProcess(0);  // the listening thread may still be waiting
            }
            if (word == "windows" && fields.size() > 2) {
                main_window = (HWND)(UINT_PTR)_strtoui64(fields[1].c_str(), nullptr, 10);
                glass_window = (HWND)(UINT_PTR)_strtoui64(fields[2].c_str(), nullptr, 10);
            } else if (word == "takeover") {
                bool took = take_over();
                here = menu_runs();  // from now on a new one counts
                say(took ? "took" : "took\tfailed");
                guard_until = GetTickCount64() + (fields.size() > 1 ? 180000 : 10000);
            } else if (word == "play") {
                run(read_play(fields));
                guard_until = GetTickCount64() + 10000;
            } else if (word == "pinballx") {
                leaving = start_menu(true);
                say(leaving ? "pinballx\tready" : "pinballx\tfailed");
            } else if (line == "shutdown") {
                shut_down();
                say("shutdown\tfailed");
            }
        }
        if (inlane_gone()) {
            open_some_menu();
            ExitProcess(0);
        }
        ULONGLONG now = GetTickCount64();
        if (now - fitted > 250) fitted = now, screens.follow();
        if (now - looked > 500) {
            looked = now;
            bool runs = menu_runs();
            if (runs && !here && !leaving) say("pinballx\there");
            here = runs;
            stop_late();
            // Late windows of a game that has just ended must not keep the buttons.
            if (!runs && now < guard_until && owner(GetForegroundWindow()) != owner(main_window)) to_front(main_window);
        }
        Sleep(TICK);
    }
}
