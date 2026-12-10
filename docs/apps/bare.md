---
description: A bare program - a space whose host is bare, or a file built with --bare, compiled with no runtime and no C library - what it may use, its data and its C modules, the words its entry is given, a static Linux executable, a UEFI application with the disk image that boots it, and neojac run in QEMU.
keywords: bare, bare program, bare space, --bare, bare metal, freestanding, no runtime, no libc, static executable, UEFI, EFI application, uefi-x86_64, uefi-aarch64, boot image, QEMU, OVMF, firmware, system call, efi_main, _start
---
# Bare programs

A bare program is its own code and nothing else. It is built with no runtime and no C library, so
it has no heap, no strings, no exceptions and no `print`: what it does, it does with numbers, with
memory it holds in place, and with the instructions of
[asm functions](../language/impl.md#asm-bodies), which are how it asks anything of the system
that started it. On Linux it is a static executable of a
few kilobytes; for UEFI it is an application a machine's firmware starts, with a disk image that
boots it.

## Saying a program is bare

In a project, a space's host says it ([the archwire](archwire.md)):

<!-- example: not checked: an archwire, with the modules it names -->
```jac
graph layers {
    layer program { main; }
    layer platform { sys; }
}

graph import {
    edge Uses: platform --> program;

    sys ++> main { show, leave }
}

graph spaces {
    space boot: bare { entry main; sys; }

    app boot { run boot; }
}
```

A file outside a project is built bare with `--bare`, on `neojac build`, `neojac run` and
`neojac check`. A program built for UEFI is always bare.

```sh
neojac build main.jac --bare -o main
neojac build boot
neojac build boot --target linux-aarch64
neojac build boot --target uefi-x86_64
```

A bare space is one program. It has an `entry`, whose code is the program (E2353 without one). It
is the only space its app runs, since it has no runtime to reach another by (E2354). And nothing in
it is what another space calls: a declaration tagged `:pub` or `:prot` in a bare space is E2352.

## What a bare program may use

A bare program is held to its place as a kernel is
([what code needs from the place it runs](../accel/requirements.md)): each thing it writes needs
something, and what a bare program does not provide is E1540 where it is written.

| Provided | Not provided |
|---|---|
| Numbers: ints, floats, bools, and their arithmetic | A str, a list, a dict, a set, a tuple, an `obj`, `None`, an `any`: counted references and allocation |
| Values held in place: a struct, an `array[T, N]`, a `simd[T, N]`, narrow floats | `raise`, `try`, `assert`, `with`: exceptions |
| Globals of the module, read and written | `print()`, `input()`, files |
| Pointers and raw memory: `ptr[T]`, its items, its arithmetic, `addressof()` of a global, `ptr(f)` of a function | A C library's function (`import from c`), a Rust crate |
| A C module's functions: freestanding C compiled into the program ([below](#c-in-a-bare-program)) | A C record as a value, a C function's `str` |
| The bit intrinsics and a float's bits | Tasks, threads, a graph, walkers |
| Functions, loops, `comptime` | Tensors and kernels, 128-bit ints |
| Asm functions, and the processor's own instructions as [`machine`](../library/machine.md) has them | A function value, a closure, a generator |
| `math`'s functions the runtime has in Jac (`exp`, `log`, `sin`, `cos`, `tanh`, `pow` and the rest of [kernel math](../accel/kernel-math.md)) | `math`'s functions that are the C library's |

The square root, the absolute value and `copysign` are an instruction on every target. `floor`,
`ceil`, `trunc` and `fma` are one on AArch64, and on x86-64 from `--cpu x86-64-v2` (`fma` from
`x86-64-v3`); a bare program that calls one where it is no instruction is told so (E5090), since
what stands in for it elsewhere is the C library's.

## Data

A bare program has no heap, so what it holds is its globals, and what it starts with is in its
image. A global array whose value is a compile-time list, bytes or a file's bytes
(`embed("weights.bin")`) is data the image holds, with no code run to make it, and a table of
addresses is data too ([Data in the image](../accel/arrays.md#data-in-the-image)). A decorator
aligns a global (`@align(4096)`), and `addressof(g)` is where it is.

```jac
import from jaclang.comptime { align, embed }

glob primes: array[u16, _] = [2, 3, 5, 7, 11, 13],
     word: array[u8, _] = b"bare\n",
     source: array[u8, _] = embed("main.jac"),
     names: array[ptr[u8], _] = [addressof(word), addressof(source)];

@align(4096)
glob arena: array[u8, 8192] = array[u8, 8192]();

with entry {
    arena[0] = names[0][0] + u8(primes[5]);
}
```

## C in a bare program

A C module of a bare program is freestanding C: compiled for the program's target with the
compiler's own headers and no C library's, and linked into the program with nothing else. Jac
calls its functions where they take and give numbers, pointers and vectors, C calls the
functions of Jac the archwire gives it, and what the C needs that nothing in the program defines
is E5276. [C modules](../interop/c-modules.md#in-a-bare-program) says what such a module may be.

The processor vendors' intrinsics are C functions of this kind, which neojac carries as
[`machine.x86_64` and `machine.aarch64`](../library/machine.md): in a bare program too, a call
of one is the instruction it names.

## Traps

A check a hosted program answers with an exception (an index past an array's end, a division by
zero, an overflow) stops a bare program with the processor's trap instruction: on Linux the
program ends by a signal, and on UEFI the firmware reports the exception.

## The entry, and what it is given

A bare program starts at an entry of its own, which runs the program as a hosted one runs: each
global's initial value and each module's `with entry` code, in the order of the modules. When that
code ends, the program ends: on Linux by the `exit` system call with status 0, on UEFI by
returning `EFI_SUCCESS` to the firmware.

The entry keeps what it was started with in two words of the runtime's module `bare`:

| Word | On Linux | On UEFI |
|---|---|---|
| `first` | The stack pointer as the kernel made it: the count of arguments at `ptr[int](first)[0]`, the arguments' addresses after it, then the environment's | The image's handle |
| `second` | 0 | The address of the system table |

In a hosted program both are 0.

## A program for Linux

This program writes a line and ends with a status, by two system calls. It is the same source for
x86-64 and for AArch64: each asm function has a body for each.

```jac
import from bare { first }

glob text: array[u8, _] = b"hi\n";

def write(fd: int, at: ptr[u8], n: int) -> int;

impl write(fd: int, at: ptr[u8], n: int) -> int asm sysv {
    mov eax, 1;
    syscall;
    ret;
}

impl write(fd: int, at: ptr[u8], n: int) -> int asm aapcs {
    mov x8, 64;
    svc 0;
    ret;
}

def leave(status: int);

impl leave(status: int) asm sysv {
    mov eax, 60;
    syscall;
    ud2;
}

impl leave(status: int) asm aapcs {
    mov x8, 93;
    svc 0;
    brk 1;
}

with entry {
    write(1, addressof(text), len(text));
    leave(ptr[int](first)[0]);
}
```

```sh
$ neojac build hello.jac --bare -o hello
$ ./hello a b; echo $?
hi
3
```

The executable is static: an ELF file with no interpreter, no dynamic section and nothing to load,
linked by neojac's own linker from the program's one object. A global is where the program's
memory is: `text` is three bytes of its image, and `addressof(text)` is where they are.
[`machine.x86_64.system` and `machine.aarch64.system`](../library/machine.md#system) have a
`syscall` function for a program that would not write its own.

## A program for UEFI

`--target uefi-x86_64` and `--target uefi-aarch64` build the program for a machine's firmware. The
build writes two files:

| File | Is |
|---|---|
| `<out>.efi` | The program: a PE32+ image of the EFI application subsystem, its entry `efi_main` |
| `<out>.img` | A disk image that boots it: a GPT disk whose one partition is an EFI system partition, a FAT32 volume holding the program as `EFI/BOOT/BOOTX64.EFI` or `EFI/BOOT/BOOTAA64.EFI`, the name firmware starts from a disk it knows nothing else of |

The image is the same bytes wherever it is built. It is about 35 MB, nearly all of it empty, which
is the least a FAT32 volume is; written to a USB stick it starts a machine, and the `.efi` file
alone may be copied to a system partition that exists.

On UEFI the platform's convention is Microsoft's on x86-64 (`asm win64`) and AAPCS64 on AArch64,
and the firmware's services are functions the system table names, called by that convention. A
service is reached through its table, so a program calls one by a small asm function that jumps
to it with the arguments moved down one place:

```jac
import from bare { second }

glob text: array[u16, _] = [104, 105, 13, 10, 0];

def call2(f: int, a: int, b: int) -> int;

impl call2(f: int, a: int, b: int) -> int asm win64 {
    mov rax, rcx;
    mov rcx, rdx;
    mov rdx, r8;
    jmp rax;
}

impl call2(f: int, a: int, b: int) -> int asm aapcs {
    mov x9, x0;
    mov x0, x1;
    mov x1, x2;
    br x9;
}

with entry {
    console = ptr[int](second)[8];
    call2(ptr[int](console)[1], console, int(addressof(text)));
}
```

The system table's ninth word is the text console, and the console's second word is
`OutputString`, which takes the console and text of 16-bit units that a zero ends. A program that
is done powers the machine off by `ResetSystem`, the fourteenth word of the runtime services the
system table's twelfth word names; one that returns instead goes back to the firmware, which goes
on to whatever it would start next.

A module that differs between the two systems is written as [variants](../language/modules.md):
`sys.linux.jac` and `sys.uefi.jac` are one module `sys`, and a build takes the one for its target.

## neojac run, in QEMU

`neojac run` builds a UEFI program and boots its disk image in QEMU, a machine with the image as
its one disk and its console on the terminal:

```sh
neojac run main.jac --target uefi-x86_64
neojac run boot --target uefi-aarch64
```

It runs the `qemu-system-x86_64` or `qemu-system-aarch64` on `PATH`, with the UEFI firmware a
QEMU firmware descriptor names for that machine (`share/qemu/firmware/*.json` of that QEMU, of
`/etc/qemu/firmware` and of `~/.config/qemu/firmware`): the first, in the order QEMU reads them,
that is UEFI for the architecture and needs no system management mode. The machine is `q35` for
x86-64 and `virt` for AArch64, with 256 MB, hardware virtualization where the machine running it
is of the same architecture, and nothing kept: the image and the firmware's variables are as they
were when the machine is off. `neojac run` ends when QEMU does, with its status.

With no QEMU on `PATH`, or none with UEFI firmware, `neojac run` says so and names the disk image
it built, which any machine or emulator boots.

## Diagnostics

| Code | Reported when |
|---|---|
| `E1540` | a bare program writes what it does not provide. The message names the construct, the need and the path of calls |
| `E5090` | a bare program calls `print()`, a math function that is no instruction on the target and that the runtime has only as the C library's, or a C function that takes C's `...`; or a C module of it is more than its sources |
| `E5276` | a C file of a bare program calls what nothing in the program defines |
| `E2352` | a declaration of a bare space is tagged for another space to call |
| `E2353` | a bare space has no `entry` |
| `E2354` | an app runs a bare space beside other spaces |
| `E1226` | a space's host is none of the seven words |
