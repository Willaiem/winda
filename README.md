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

These can't be fixed with the parts that WinUI offers:

- WinUI smooths text differently from File Explorer's file list, so letters differ by a few shades and names can be 1 pixel wider or narrower.
- In folders with more than 3000 items, all icon rows have the same height. File Explorer gives each row the height of its longest name. WinUI's panels that make only the visible tiles need equal cells, and when they don't have them they lose positions after a jump to the end. winda therefore uses a plain panel, which makes every tile at once. With 4000 files that takes 2 seconds longer to open, and more with each file.
- The minimize button is 1 pixel further left than in File Explorer, and the other two buttons of the title bar are 1 pixel lower. Windows draws them.

These are open:

- At the far end of the list view, File Explorer leaves space so that the last page starts with a whole column.
- The preview pane draws no shadow under a picture.
- The scroll bar of a long filter menu shows only while the pointer is on it.
- The extraction wizard is light in the dark theme. It is dark in a File Explorer that StartAllBack changes.
- The "..." menu is 6 pixels wider on the left.
- In the light theme the classic menu has a flat background and darker arrows. File Explorer's lets a little of the window behind it through. A toolbar button also doesn't stay grey while its menu is open.
- A click on the check box in the column header moves the focus frame to the first item, and a click on empty space hides the frame. File Explorer leaves it where it was.
- A tab that was dragged to a new place stays grey after the drop.
- The tips of the buttons that add and close a tab name no shortcut or a different one.
- Without the compact view, File Explorer scrolls the navigation pane to the open folder. winda doesn't.
- At 150% scaling the rows of the Details view are 2 physical pixels higher than in File Explorer, because it rounds the height of the column header up.

These are not compared yet:

- The dialog that picks columns in the light theme, and check boxes on the Home page
- Display scaling other than 100% and 150%
- Page keys in a list view with groups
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
