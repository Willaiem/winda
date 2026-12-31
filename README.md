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

These can't be fixed with the parts that WinUI and Windows offer:

- WinUI smooths text differently from File Explorer's file list, so letters differ by a few shades and names can be 1 pixel wider or narrower.
- In folders with more than 3000 items, all icon rows have the same height. File Explorer gives each row the height of its longest name. WinUI's panels that make only the visible tiles need equal cells, and when they don't have them they lose positions after a jump to the end. winda therefore uses a plain panel, which makes every tile at once. With 4000 files that takes 2 seconds longer to open, and more with each file.
- The minimize button is 1 pixel further left than in File Explorer, and the other two buttons of the title bar are 1 pixel lower. Windows draws them.
- Search keeps a list of all file names in `%LOCALAPPDATA%\winda\names.bin` (about 45 bytes per file), so that results are there at once. winda makes it again after each search of This PC or Home, and once a day while its window is open. Deleting the file is safe.
- Search looks at names only, not inside files, and also finds words in the middle of a name, which File Explorer skips. It shows the first 5000 results. The "Search options" button is missing.
- "Pin to taskbar" is missing in the classic menu of programs and their shortcuts. Windows offers it only in File Explorer's process, does nothing when another program runs it there, and refuses the pin through its own `IPinnedList3` interface with "element not found". A temporary registry verb with the same command does nothing either. winda has "Show in Windows File Explorer" in that place, which selects the program there so that it can be pinned.

These are open:

- While the scroll bar of the list view is dragged, the columns move smoothly and settle on a whole one when it is let go. File Explorer moves by whole columns during the drag too.
- The icons of the "..." menu are 1 pixel higher.
- At 150% scaling the rows of the Details view are 2 physical pixels higher than in File Explorer, because it rounds the height of the column header up.

These are not compared yet:

- The shadow under a picture in the preview pane in the light theme. It matches in the dark theme.
- The light classic menu over a real window, and its row under the pointer. The menu was matched on a desktop with nothing behind it.
- Check boxes on the Home page
- Display scaling other than 100% and 150%
- What "Restore all items" and "Empty Recycle Bin" ask before they start. winda passes both to Windows' shell.
- Whether File Explorer windows that are already open follow a change of the Show menu in winda. New ones do.

winda was compared on a PC with StartAllBack, which changes File Explorer. The classic right-click menu is matched to the one that StartAllBack draws, not to the one of plain Windows 11.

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
| `menu.blood` | How the classic right-click menu is drawn |
| `ui.blood`, `sys.blood` | Helpers for WinUI and Win32 |
| `api.blood` | WinRT interface ids and method positions, written by `tools/gen-api.sh` |
| `tools/` | Test tools that compare winda with File Explorer |

`tools/gen-api.sh` reads `vendor/winrt-api.txt`, which `tools/winmd-dump.ps1` makes from the `.winmd` files of the Windows App SDK packages.

`tools/real.ps1` plays the same steps in winda or File Explorer and takes screenshots. It, `tools/mouse.ps1`, `tools/compare.ps1`, `tools/keys.ps1` and `tools/between.ps1` use the real mouse and keyboard. The other tests run on a hidden desktop.
