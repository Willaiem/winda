# winda

A replacement for the Windows 11 File Explorer window, written in [Blood](https://github.com/anomalyco/blood). It draws with WinUI 3 through its COM interfaces, and Windows' shell does the file work.

The goal is a window that looks and behaves exactly like File Explorer. It isn't there yet. winda runs as a separate program and doesn't change the default file manager.

## What works

- Tabs, including reordering, moving between windows and dragging one out
- All eight view modes, sorting and grouping, remembered per folder and shared with File Explorer
- Dragging files between folders, the sidebar and other windows
- Copy, paste, rename, delete, undo, ZIP, search, and the preview and details panes
- Home, This PC, Libraries, Network, the Recycle Bin and ZIP files
- English and Polish, light and dark

## Known differences

- WinUI smooths text differently from File Explorer's file list.
- In folders with more than 3000 items, all icon rows have the same height.
- A row shows 11 columns at most, and the name is always the first one.
- In the list view the thumb of the scroll bar is longer than in File Explorer.
- The dialog that picks columns is not compared in the light theme.
- The scroll bar of a long filter menu shows only while the pointer is on it, and the look of these menus in the light theme is not compared.
- While renaming a name of several lines in an icon view, each line is 1 pixel taller.
- Display scaling above 100% is untested.
- The classic right-click menu is a few pixels wider, and each dividing line takes 2 more pixels.

## Building

You need 64-bit Windows 11, Blood 0.0.26 with its Windows build tools, and the Windows App SDK 2 runtime.

1. Download the NuGet package `Microsoft.WindowsAppSDK.Foundation` 2.7.2 and copy `runtimes/win-x64/native/Microsoft.WindowsAppRuntime.Bootstrap.dll` from it into `build/`.
2. Build and start winda:

```sh
blood build winda.main -o build/winda-release.exe
build/winda-release.exe "C:\Some\Folder"
```

Run the checks with `blood check` and `blood test`.

## Files

| File | Contents |
|---|---|
| `main.blood` | Start-up, COM objects, the message loop and drag and drop |
| `app.blood` | The window's state and everything it does |
| `view.blood` | The XAML |
| `shell.blood` | Folders, icons, menus and other calls into Windows' shell |
| `ui.blood`, `sys.blood` | Helpers for WinUI and Win32 |
| `api.blood` | WinRT interface ids and method positions, written by `tools/gen-api.sh` |
| `tools/` | Test tools that compare winda with File Explorer |

`tools/gen-api.sh` reads `vendor/winrt-api.txt`, which `tools/winmd-dump.ps1` makes from the `.winmd` files of the Windows App SDK packages.

`tools/mouse.ps1`, `tools/compare.ps1`, `tools/keys.ps1` and `tools/between.ps1` use the real mouse and keyboard. The other tests run on a hidden desktop.
