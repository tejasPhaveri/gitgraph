// The folder picker and links on Windows. See desktop_mac.m.
#include <windows.h>
#include <shellapi.h>
#include <shobjidl.h>
#include <stdint.h>

// Returns the length of the chosen path, 0 when the user cancels and -1 on failure.
int64_t dal_desktop_pick_folder(uint8_t *out, uint64_t size) {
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

int32_t dal_desktop_open_url(const uint8_t *text, uint64_t size) {
    wchar_t url[4096];
    if (size == 0 || size > 4095) return 0;
    int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)text, (int)size, url, 4095);
    if (n <= 0) return 0;
    url[n] = 0;
    return (INT_PTR)ShellExecuteW(NULL, L"open", url, NULL, NULL, SW_SHOWNORMAL) > 32;
}
