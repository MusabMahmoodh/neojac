---
description: The native Windows modules, as CPython's - msvcrt, the C runtime's console and descriptors, and winreg, the registry - the predefined keys winreg leaves out, and _winapi's pseudo-console calls.
keywords: windows modules, msvcrt, msvcrt.getch, msvcrt.getwch, msvcrt.kbhit, msvcrt.putch, msvcrt.locking, msvcrt.setmode, msvcrt.get_osfhandle, msvcrt.open_osfhandle, winreg, winreg.OpenKey, winreg.OpenKeyEx, winreg.CreateKey, winreg.CreateKeyEx, winreg.QueryValueEx, winreg.SetValueEx, winreg.EnumKey, winreg.EnumValue, winreg.DeleteKey, winreg.DeleteValue, winreg.HKEYType, winreg.HKEY_CURRENT_USER, winreg.HKEY_LOCAL_MACHINE, winreg.REG_SZ, winreg.REG_DWORD, _winapi, _winapi.CreatePseudoConsole, _winapi.ResizePseudoConsole, _winapi.ClosePseudoConsole, ConPTY, pseudo-console
---
# The Windows modules: msvcrt, winreg and _winapi

`msvcrt` and `winreg` are CPython's Windows-only modules: the Universal C Runtime's console input
and output, descriptor locks and modes, and the registry, for a program built for Windows
(`--target windows-x86_64`); `_winapi` holds the pseudo-console's calls. They are native (see [The library](index.md), `neojac docs library`), and reach Windows only through
neojac's platform layer: each call is the C runtime's, advapi32's or kernel32's, and a failure raises the
`OSError` of its error, with `winerror` set for the registry's and `_winapi`'s.

<!-- example: not checked: it runs on Windows only -->
```jac
import msvcrt;
import winreg;

glob HKEY_CURRENT_USER: int = -2147483647;

with entry {
    key = winreg.CreateKey(HKEY_CURRENT_USER, "Software\\NeojacDocs");
    winreg.SetValueEx(key, "count", 0, winreg.REG_DWORD, 3);
    winreg.SetValueEx(key, "name", 0, winreg.REG_SZ, "demo");
    print(winreg.QueryValueEx(key, "count"), winreg.QueryValueEx(key, "name"));
    print([winreg.EnumValue(key, i)[0] for i in range(winreg.QueryInfoKey(key)[1])]);
    winreg.CloseKey(key);
    winreg.DeleteKey(HKEY_CURRENT_USER, "Software\\NeojacDocs");
    print("press a key");
    print(msvcrt.getwch());
}
```

## msvcrt

`getch`, `getwch`, `getche`, `getwche`, `kbhit`, `putch`, `putwch`, `ungetch`, `ungetwch`
(console input and output without a newline), `locking` with the `LK_*` modes, `setmode`,
`open_osfhandle`, `get_osfhandle`, `heapmin`, `SetErrorMode`, `GetErrorMode` and the `SEM_*`
flags. `CRT_ASSEMBLY_VERSION` is left out (E5142): a neojac program links the Universal C
Runtime alone, and no Visual C++ runtime version.

## winreg

Every function of CPython's `winreg`: `OpenKey`, `OpenKeyEx`, `CreateKey`, `CreateKeyEx`,
`DeleteKey`, `DeleteKeyEx`, `DeleteTree`, `DeleteValue`, `EnumKey`, `EnumValue`, `QueryValue`,
`QueryValueEx`, `SetValue`, `SetValueEx`, `QueryInfoKey`, `FlushKey`, `LoadKey`, `SaveKey`,
`ConnectRegistry`, `ExpandEnvironmentStrings`, the reflection functions, `HKEYType` (a context
manager, closed with `Close` or `Detach`), and the `KEY_*`, `REG_*` constants. A value is
converted to and from its registry type as CPython converts it: `REG_SZ` and `REG_EXPAND_SZ` to
`str`, `REG_DWORD` and `REG_QWORD` to `int`, `REG_MULTI_SZ` to `list[str]`, `REG_BINARY` to
`bytes`.

**The predefined keys are left out** (E5142): CPython gives `HKEY_CLASSES_ROOT`,
`HKEY_CURRENT_USER`, `HKEY_LOCAL_MACHINE`, `HKEY_USERS`, `HKEY_PERFORMANCE_DATA`,
`HKEY_CURRENT_CONFIG` and `HKEY_DYN_DATA` as unsigned pointers, 18446744071562067968 and up,
wider than a 64-bit int. Every function takes the handle as the signed int it is: `-2147483648`
for `HKEY_CLASSES_ROOT`, `-2147483647` for `HKEY_CURRENT_USER`, `-2147483646` for
`HKEY_LOCAL_MACHINE`, `-2147483645` for `HKEY_USERS`, and so on up the list. The example above
declares the one it uses.

## _winapi

`_winapi` holds Win32 calls by their names, as CPython's does. Its calls are the pseudo-console's
(ConPTY), which CPython's `_winapi` does not have; it has none of CPython's other calls, and the
creation flags and `STARTUPINFO` constants are [`subprocess`](subprocess.md#platforms)'s.

| Name | What it does |
|---|---|
| `CreatePseudoConsole(size, input, output, flags)` | Makes a pseudo-console of `size`, `(columns, lines)`, that reads what is typed to it from the pipe handle `input` and writes what it draws, as VT sequences, to the pipe handle `output`; returns its handle. `flags` is 0 or `PSEUDOCONSOLE_INHERIT_CURSOR` |
| `ResizePseudoConsole(console, size)` | Gives it another size |
| `ClosePseudoConsole(console)` | Closes it, which ends every process on it. It may wait until what the console still draws is read, so read `output` on another thread meanwhile |

A failure raises the `OSError` of its error, with `winerror` set. A child is started on a
pseudo-console by `subprocess.Popen` with `startupinfo=subprocess.STARTUPINFO(lpAttributeList={"pseudo_console": console})`:
it is a terminal to the child, and the child's standard streams are the console's.

<!-- example: not checked: it runs on Windows only -->
```jac
import os;
import msvcrt;
import subprocess;
import threading;
import _winapi;

def drained(fd: int, drawn: list[bytes]) {
    while True {
        more = os.read(fd, 65536);
        if len(more) == 0 {
            break;
        }
        drawn.append(more);
    }
}

with entry {
    (theirs_in, typed) = os.pipe();
    (shown, theirs_out) = os.pipe();
    console = _winapi.CreatePseudoConsole(
        (80, 24), msvcrt.get_osfhandle(theirs_in), msvcrt.get_osfhandle(theirs_out), 0
    );
    os.close(theirs_in);
    os.close(theirs_out);
    drawn: list[bytes] = [];
    reading = threading.Thread(target=drained, args=(shown, drawn));
    reading.start();
    child = subprocess.Popen(
        ["cmd.exe", "/c", "echo on a terminal"],
        startupinfo=subprocess.STARTUPINFO(lpAttributeList={"pseudo_console": console}),
    );
    print(child.wait());
    _winapi.ClosePseudoConsole(console);
    reading.join();
    os.close(shown);
    os.close(typed);
    print(b"on a terminal" in b"".join(drawn));
}
```
