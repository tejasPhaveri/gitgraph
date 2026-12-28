// The folder picker, links and window icon on Windows. See desktop_mac.m.
#include <windows.h>
#include <shellapi.h>
#include <shobjidl.h>
#include <stdint.h>
#include <string.h>

// Returns the length of the chosen path, 0 when the user cancels and -1 on failure.
int64_t gitgraph_desktop_pick_folder(uint8_t *out, uint64_t size) {
    int64_t result = -1;
    HRESULT init = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    if (FAILED(init) && init != RPC_E_CHANGED_MODE) return -1;
    IFileOpenDialog *dialog = NULL;
    IShellItem *item = NULL;
    PWSTR path = NULL;
    FILEOPENDIALOGOPTIONS options = 0;
    HRESULT hr = CoCreateInstance(&CLSID_FileOpenDialog, NULL, CLSCTX_INPROC_SERVER, &IID_IFileOpenDialog, (void **)&dialog);
    if (FAILED(hr)) goto done;
    if (FAILED(IFileOpenDialog_GetOptions(dialog, &options))) goto done;
    if (FAILED(IFileOpenDialog_SetOptions(dialog, options | FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST))) goto done;
    IFileOpenDialog_SetTitle(dialog, L"Open a Git repository");
    hr = IFileOpenDialog_Show(dialog, GetActiveWindow());
    if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) { result = 0; goto done; }
    if (FAILED(hr) || FAILED(IFileOpenDialog_GetResult(dialog, &item))) goto done;
    if (FAILED(IShellItem_GetDisplayName(item, SIGDN_FILESYSPATH, &path))) goto done;
    int n = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, path, -1, NULL, 0, NULL, NULL);
    // The count includes the closing NUL, which the caller doesn't want but the call writes.
    if (n > 1 && (uint64_t)n <= size && WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, path, -1, (char *)out, n, NULL, NULL) == n)
        result = n - 1;
done:
    if (path) CoTaskMemFree(path);
    if (item) IShellItem_Release(item);
    if (dialog) IFileOpenDialog_Release(dialog);
    if (SUCCEEDED(init)) CoUninitialize();
    return result;
}

int32_t gitgraph_desktop_open_url(const uint8_t *text, uint64_t size) {
    wchar_t url[4096];
    if (size == 0 || size > 4095) return 0;
    int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)text, (int)size, url, 4095);
    if (n <= 0) return 0;
    url[n] = 0;
    return (INT_PTR)ShellExecuteW(NULL, L"open", url, NULL, NULL, SW_SHOWNORMAL) > 32;
}

static BOOL CALLBACK set_icons(HWND window, LPARAM file) {
    if (GetWindow(window, GW_OWNER)) return TRUE;
    int sizes[2] = { GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CXICON) };
    WPARAM kinds[2] = { ICON_SMALL, ICON_BIG };
    for (int i = 0; i < 2; i++) {
        HANDLE icon = LoadImageW(NULL, (LPCWSTR)file, IMAGE_ICON, sizes[i], sizes[i], LR_LOADFROMFILE);
        if (icon) SendMessageW(window, WM_SETICON, kinds[i], (LPARAM)icon);
    }
    return TRUE;
}

// Runs once the window exists. The setup program puts the icon beside the app. Without it the
// window keeps the standard icon.
uint64_t gitgraph_context_install(uint64_t host) {
    (void)host;
    static const wchar_t name[] = L"gitgraph.ico";
    wchar_t file[1024];
    DWORD n = GetModuleFileNameW(NULL, file, 1024);
    if (n == 0 || n >= 1024) return 1;
    while (n > 0 && file[n - 1] != L'\\' && file[n - 1] != L'/') n--;
    if (n + sizeof(name) / sizeof(name[0]) > 1024) return 1;
    memcpy(file + n, name, sizeof(name));
    EnumThreadWindows(GetCurrentThreadId(), set_icons, (LPARAM)file);
    return 1;
}
