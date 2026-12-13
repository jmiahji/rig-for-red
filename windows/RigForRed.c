// Rig for Red for Windows: a notification-area toggle that turns every display red by passing the screen through
// a colour matrix that keeps the red channel and zeroes green and blue (Magnification API, Windows 8 and later).
// Left-click the icon or press Ctrl+Alt+Shift+R to toggle. Right-click for the menu.
// The effect belongs to this process: Windows removes it when the app quits or crashes.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <windowsx.h>
#include <objbase.h>
#include <shellapi.h>
#include <commctrl.h>
#include "resource.h"
#include "version.h"

#define WINDOW_CLASS L"RigForRedTray" // the installer finds the running app by this class to close it
#define WM_TRAY (WM_APP + 1)
#define TRAY_UID 1
#define HOTKEY_ID 1
#define RUN_KEY L"Software\\Microsoft\\Windows\\CurrentVersion\\Run"
#define RUN_VALUE L"Rig for Red"
#define SHORTCUT_TEXT L"Ctrl+Alt+Shift+R"

enum { CMD_TOGGLE = 100, CMD_LOGIN, CMD_ABOUT, CMD_CISU, CMD_QUIT };

typedef struct { float m[5][5]; } ColorEffect;
static BOOL (WINAPI *pMagInitialize)(void);
static BOOL (WINAPI *pMagUninitialize)(void);
static BOOL (WINAPI *pMagSetFullscreenColorEffect)(ColorEffect *);

static HINSTANCE inst;
static HWND win;
static HICON iconOn, iconOff;
static UINT taskbarCreated;
static BOOL isOn, magReady, hotkeyOK, aboutOpen;

static BOOL loadMagnification(void) {
    HMODULE m = LoadLibraryExW(L"Magnification.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (!m) return FALSE;
    pMagInitialize = (void *)GetProcAddress(m, "MagInitialize");
    pMagUninitialize = (void *)GetProcAddress(m, "MagUninitialize");
    pMagSetFullscreenColorEffect = (void *)GetProcAddress(m, "MagSetFullscreenColorEffect");
    return pMagInitialize && pMagUninitialize && pMagSetFullscreenColorEffect && pMagInitialize();
}

static BOOL applyFilter(BOOL on) {
    ColorEffect e = {0};
    e.m[0][0] = e.m[3][3] = e.m[4][4] = 1; // red, alpha and the translation row pass through
    if (!on) e.m[1][1] = e.m[2][2] = 1;    // off: identity, so green and blue come back
    return pMagSetFullscreenColorEffect(&e);
}

static void updateTray(DWORD action) {
    NOTIFYICONDATAW nid = { .cbSize = sizeof nid, .hWnd = win, .uID = TRAY_UID };
    nid.uFlags = NIF_ICON | NIF_TIP | NIF_MESSAGE | NIF_SHOWTIP;
    nid.uCallbackMessage = WM_TRAY;
    nid.hIcon = isOn ? iconOn : iconOff;
    lstrcpynW(nid.szTip, isOn ? L"Rig for Red: on (" SHORTCUT_TEXT L")" : L"Rig for Red: off (" SHORTCUT_TEXT L")",
              ARRAYSIZE(nid.szTip));
    Shell_NotifyIconW(action, &nid);
    if (action == NIM_ADD) {
        nid.uVersion = NOTIFYICON_VERSION_4;
        Shell_NotifyIconW(NIM_SETVERSION, &nid);
    }
}

static void setOn(BOOL on) {
    if (!magReady) {
        MessageBoxW(win, L"Windows didn't allow the screen colour filter (Magnification API unavailable).",
                    L"Rig for Red", MB_OK | MB_ICONWARNING);
        return;
    }
    if (applyFilter(on)) isOn = on;
    updateTray(NIM_MODIFY);
}

static BOOL loginEnabled(void) {
    return RegGetValueW(HKEY_CURRENT_USER, RUN_KEY, RUN_VALUE, RRF_RT_REG_SZ, NULL, NULL, NULL) == ERROR_SUCCESS;
}

static void toggleLogin(void) {
    HKEY key;
    if (RegOpenKeyExW(HKEY_CURRENT_USER, RUN_KEY, 0, KEY_SET_VALUE, &key) != ERROR_SUCCESS) return;
    if (loginEnabled()) {
        RegDeleteValueW(key, RUN_VALUE);
    } else {
        WCHAR path[MAX_PATH], cmd[MAX_PATH + 2];
        GetModuleFileNameW(NULL, path, MAX_PATH);
        wsprintfW(cmd, L"\"%s\"", path);
        RegSetValueExW(key, RUN_VALUE, 0, REG_SZ, (const BYTE *)cmd, (lstrlenW(cmd) + 1) * sizeof(WCHAR));
    }
    RegCloseKey(key);
}

static void openURL(LPCWSTR url) { ShellExecuteW(NULL, L"open", url, NULL, NULL, SW_SHOWNORMAL); }

static HRESULT CALLBACK aboutCallback(HWND h, UINT note, WPARAM w, LPARAM l, LONG_PTR data) {
    (void)h; (void)w; (void)data;
    if (note == TDN_HYPERLINK_CLICKED) openURL((LPCWSTR)l);
    return S_OK;
}

static void showAbout(void) {
    if (aboutOpen) return;
    aboutOpen = TRUE;
    TASKDIALOGCONFIG c = { .cbSize = sizeof c, .hInstance = inst };
    c.dwFlags = TDF_ENABLE_HYPERLINKS | TDF_ALLOW_DIALOG_CANCELLATION;
    c.dwCommonButtons = TDCBF_OK_BUTTON;
    c.pszWindowTitle = L"About Rig for Red";
    c.pszMainIcon = MAKEINTRESOURCEW(IDI_APP);
    c.pszMainInstruction = L"Rig for Red " RFR_VERSION_W;
    c.pszContent = L"Made by CISU\n"
                   L"<a href=\"https://cisu.co\">cisu.co</a>  ·  <a href=\"mailto:hello@cisu.co\">hello@cisu.co</a>\n\n"
                   L"© 2026 CISU Audio Inc. MIT License.";
    c.pfCallback = aboutCallback;
    TaskDialogIndirect(&c, NULL, NULL, NULL);
    aboutOpen = FALSE;
}

static void showMenu(int x, int y) {
    HMENU m = CreatePopupMenu();
    AppendMenuW(m, MF_STRING, CMD_TOGGLE, isOn ? L"Turn Red Off" : L"Turn Red On");
    AppendMenuW(m, MF_STRING | MF_GRAYED, 0,
                hotkeyOK ? L"Shortcut: " SHORTCUT_TEXT : L"Shortcut " SHORTCUT_TEXT L" is in use by another app");
    AppendMenuW(m, MF_SEPARATOR, 0, NULL);
    AppendMenuW(m, MF_STRING | (loginEnabled() ? MF_CHECKED : 0), CMD_LOGIN, L"Start with Windows");
    AppendMenuW(m, MF_SEPARATOR, 0, NULL);
    AppendMenuW(m, MF_STRING, CMD_ABOUT, L"About Rig for Red");
    AppendMenuW(m, MF_STRING, CMD_CISU, L"More from CISU…");
    AppendMenuW(m, MF_SEPARATOR, 0, NULL);
    AppendMenuW(m, MF_STRING, CMD_QUIT, L"Quit Rig for Red");
    SetForegroundWindow(win); // so the menu closes when the user clicks elsewhere
    TrackPopupMenuEx(m, TPM_RIGHTBUTTON | (GetSystemMetrics(SM_MENUDROPALIGNMENT) ? TPM_RIGHTALIGN : TPM_LEFTALIGN),
                     x, y, win, NULL);
    PostMessageW(win, WM_NULL, 0, 0);
    DestroyMenu(m);
}

static void cleanUp(void) {
    if (magReady) { applyFilter(FALSE); pMagUninitialize(); magReady = FALSE; }
    NOTIFYICONDATAW nid = { .cbSize = sizeof nid, .hWnd = win, .uID = TRAY_UID };
    Shell_NotifyIconW(NIM_DELETE, &nid);
    if (hotkeyOK) UnregisterHotKey(win, HOTKEY_ID);
}

static LRESULT CALLBACK wndProc(HWND h, UINT msg, WPARAM w, LPARAM l) {
    switch (msg) {
    case WM_TRAY:
        switch (LOWORD(l)) {
        case NIN_SELECT: case NIN_KEYSELECT: setOn(!isOn); break;
        case WM_CONTEXTMENU: showMenu(GET_X_LPARAM(w), GET_Y_LPARAM(w)); break;
        }
        return 0;
    case WM_HOTKEY:
        if (w == HOTKEY_ID) setOn(!isOn);
        return 0;
    case WM_COMMAND:
        switch (LOWORD(w)) {
        case CMD_TOGGLE: setOn(!isOn); break;
        case CMD_LOGIN: toggleLogin(); break;
        case CMD_ABOUT: showAbout(); break;
        case CMD_CISU: openURL(L"https://cisu.co"); break;
        case CMD_QUIT: DestroyWindow(h); break;
        }
        return 0;
    case WM_DISPLAYCHANGE:
        if (isOn) applyFilter(TRUE); // reassert after monitors are added, removed or reconfigured
        return 0;
    case WM_POWERBROADCAST:
        if (w == PBT_APMRESUMEAUTOMATIC && isOn) applyFilter(TRUE);
        return TRUE;
    case WM_ENDSESSION:
        if (w) cleanUp();
        return 0;
    case WM_CLOSE:
        DestroyWindow(h);
        return 0;
    case WM_DESTROY:
        cleanUp();
        PostQuitMessage(0);
        return 0;
    }
    if (msg == taskbarCreated) { updateTray(NIM_ADD); return 0; } // Explorer restarted
    return DefWindowProcW(h, msg, w, l);
}

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE prev, PWSTR cmdLine, int show) {
    (void)prev; (void)cmdLine; (void)show;
    inst = instance;
    CreateMutexW(NULL, TRUE, L"Local\\co.cisu.rigforred");
    if (GetLastError() == ERROR_ALREADY_EXISTS) return 0; // already running

    INITCOMMONCONTROLSEX icc = { sizeof icc, ICC_STANDARD_CLASSES };
    InitCommonControlsEx(&icc);
    CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    LoadIconMetric(inst, MAKEINTRESOURCEW(IDI_TRAY_ON), LIM_SMALL, &iconOn);
    LoadIconMetric(inst, MAKEINTRESOURCEW(IDI_TRAY_OFF), LIM_SMALL, &iconOff);

    WNDCLASSEXW wc = { .cbSize = sizeof wc, .lpfnWndProc = wndProc, .hInstance = inst, .lpszClassName = WINDOW_CLASS };
    wc.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(IDI_APP));
    RegisterClassExW(&wc);
    // A hidden top-level window (not message-only) so the installer can find it with FindWindow.
    win = CreateWindowExW(WS_EX_TOOLWINDOW, WINDOW_CLASS, L"Rig for Red", WS_POPUP, 0, 0, 0, 0, NULL, NULL, inst, NULL);
    if (!win) return 1;

    taskbarCreated = RegisterWindowMessageW(L"TaskbarCreated");
    magReady = loadMagnification();
    hotkeyOK = RegisterHotKey(win, HOTKEY_ID, MOD_CONTROL | MOD_ALT | MOD_SHIFT | MOD_NOREPEAT, 'R');
    updateTray(NIM_ADD);

    MSG msg;
    while (GetMessageW(&msg, NULL, 0, 0) > 0) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }
    CoUninitialize();
    return 0;
}
