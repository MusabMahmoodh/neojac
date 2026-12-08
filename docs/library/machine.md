---
description: machine.x86_64 and machine.aarch64, the processor's instructions as modules of the library - the vendors' intrinsics from Clang's own headers, each compiled into the function that calls it, and the instructions that are no function of values (cpuid, system registers, ports, a system call) as asm functions - in a hosted program and in a bare one.
keywords: machine, machine.x86_64, machine.aarch64, machine.x86_64.system, machine.aarch64.system, intrinsics, immintrin.h, arm_neon.h, arm_acle.h, _mm_add_ps, _mm256_fmadd_ps, vaddq_f32, SSE intrinsics, AVX intrinsics, NEON intrinsics, cpuid, rdtsc, rdmsr, system register, I/O port, syscall
---
# machine

`machine` is the processor's own instructions, as modules of the library: one for each
architecture, and under each a module `system`. A program imports what it uses and declares
nothing.

| Module | Is |
|---|---|
| `machine.x86_64` | Intel's and AMD's intrinsics, as Clang's `<immintrin.h>` defines them: `_mm_add_ps`, `_mm256_fmadd_ps`, `_mm_crc32_u64`, `_mm_pause` |
| `machine.aarch64` | Arm's intrinsics, NEON and the ACLE, as Clang's `<arm_neon.h>` and `<arm_acle.h>` define them: `vaddq_f32`, `vfmaq_f32`, `vaddvq_f32` |
| `machine.x86_64.system` | What x86-64 does that is no function of values: `cpuid`, the time stamp counter, model-specific and control registers, ports, the instructions of a kernel, a system call |
| `machine.aarch64.system` | The same of AArch64: its system registers, the instructions that wait, a system call |

The names are the vendors' own, so their references say what each does: Intel's
[Intrinsics Guide](https://www.intel.com/content/www/us/en/docs/intrinsics-guide/index.html) and
Arm's [intrinsics reference](https://developer.arm.com/architectures/instruction-sets/intrinsics/).
This page says how they are written in Jac.

## The intrinsics

An intrinsic is a C function of numbers and vectors, and a vector is the
[`simd[T, N]`](../accel/vectors.md) of its lanes: `__m128` and `float32x4_t` are
`simd[f32, 4]`, `__m128d` is `simd[float, 2]`, and `__m128i` and `__m256i`, which C types as
64-bit lanes whatever an instruction makes of them, are `simd[int, 2]` and `simd[int, 4]`
([Vectors in C](../interop/c-libraries.md#vectors)). A vector's own casts give the lanes an
instruction computes on: [`v.as_lanes(u8)`](../accel/vector-methods.md).

This program is x86-64's:

<!-- example: not checked: a program for x86-64 alone -->
```jac
import from machine.x86_64 { _mm_add_ps, _mm_cvtss_f32, _mm_mul_ps, _mm_set1_ps }

with entry {
    a = _mm_set1_ps(f32(1.5));
    print(_mm_cvtss_f32(_mm_mul_ps(_mm_add_ps(a, a), a)));
}
```

```text
4.5
```

and this one AArch64's:

<!-- example: not checked: a program for AArch64 alone -->
```jac
import from machine.aarch64 { vaddq_f32, vaddvq_f32, vdupq_n_f32 }

with entry {
    both = vaddq_f32(vdupq_n_f32(f32(1.5)), vdupq_n_f32(f32(2.0)));
    print(vaddvq_f32(both));
}
```

```text
14.0
```

- **A call of an intrinsic is the instruction it names.** Each module is an
  [inline C module](../interop/c-modules.md#inline-modules) over Clang's own header, so an
  intrinsic is compiled into the function of Jac that calls it, and no call is left. That holds
  in a [bare program](../apps/bare.md) as in a hosted one.
- **Each module is its architecture's.** `machine.x86_64` holds nothing in a build for AArch64,
  and a name imported from it there is E1145. A program for both keeps each one's calls in a
  [module variant](../language/modules.md) (`dot.x86_64.jac`, `dot.aarch64.jac`), or under a
  `comptime if target().arch == "x86_64"`
  ([compile-time values](../language/compile-time-values.md#target)).
- **An intrinsic needs the processor it is an instruction of.** The header says which feature
  each function needs (`_mm_shuffle_epi8` SSSE3, `_mm256_add_epi32` AVX2, `__crc32w` CRC), and
  importing one into a program built for a processor without it is E2355. A project names the
  processor it is built for in jac.toml's [`[cpu]`](../reference/jac-toml.md#cpu), and
  [`--cpu`](../toolchain/build.md#--cpu-a-newer-processor) names one for a build. A program
  that runs on any processor keeps such calls under a `comptime if target().vector_bits >= 256`.
- **An intrinsic that is a macro is no function.** One whose argument must be a constant
  (`_mm_shuffle_ps`, `_mm_extract_epi32`, `vgetq_lane_f32`), and in Clang's `<arm_neon.h>` a
  load or a store (`vld1q_f32`), is a macro in the vendor's header and no name of the module
  (E1145). A vector's own methods do what most of them do
  ([vector memory](../accel/vector-memory.md), [vector methods](../accel/vector-methods.md)),
  and an [asm body](../language/impl.md#asm-bodies) writes any instruction.
- **Importing one is importing the header.** The interface of `<immintrin.h>` is some thousands
  of functions, which a program that imports from `machine.x86_64` is checked against: a fraction
  of a second and some 150 MB more for each check. Only the functions a program imports are
  compiled.

## system

`machine.<arch>.system` is the instructions a program asks the processor itself with, each an
asm function written in Jac. They are compiled as any [asm function](../language/impl.md#asm-bodies)
is: for the calling convention of the platform, called as a function.

`machine.x86_64.system`:

| Function | Is |
|---|---|
| `cpuid(leaf: u32, sub: u32, into: ptr[u32])` | `cpuid` of a leaf and a subleaf: `eax`, `ebx`, `ecx` and `edx`, in that order, at `into` |
| `rdtsc() -> u64` | The time stamp counter |
| `xgetbv(index: u32) -> u64` | An extended control register: `xgetbv(0)` says which vector state the system keeps |
| `rdmsr(msr: u32) -> u64`, `wrmsr(msr: u32, value: u64)` | A model-specific register, read and written |
| `inb`, `inw`, `inl` `(port: u16)`, `outb`, `outw`, `outl` `(port: u16, value)` | A port, read and written, 8, 16 and 32 bits wide |
| `cr0()`, `cr2()`, `cr3()`, `cr4() -> u64`, `set_cr0`, `set_cr3`, `set_cr4` `(value: u64)` | The control registers |
| `invlpg(at: ptr[u8])` | One page's entry out of the translation buffer |
| `lgdt(table: ptr[u8])`, `lidt(table: ptr[u8])` | The descriptor tables, each loaded from the ten bytes at `table` |
| `hlt()`, `cli()`, `sti()` | Wait for an interrupt; interrupts off, and on |
| `syscall(number: int, a: int, b: int, c: int, d: int, e: int, f: int) -> int` | Linux's system call, by its number and six arguments |

`machine.aarch64.system`:

| Function | Is |
|---|---|
| `current_el() -> u64` | `CurrentEL`, the exception level the program runs at |
| `midr_el1() -> u64` | The processor's identification register |
| `cntfrq_el0() -> u64`, `cntvct_el0() -> u64` | The counter's frequency and the virtual count |
| `tpidr_el0() -> u64`, `set_tpidr_el0(value: u64)` | The thread's pointer register |
| `daif() -> u64`, `set_daif(value: u64)` | The interrupt masks |
| `isb()`, `wfi()`, `wfe()` | A barrier in the instruction stream; wait for an interrupt, and for an event |
| `syscall(number: int, a: int, b: int, c: int, d: int, e: int, f: int) -> int` | Linux's system call, by its number and six arguments |

<!-- example: not checked: a program for x86-64 alone -->
```jac
import from machine.x86_64.system { cpuid, rdtsc }

glob named: array[u32, 4] = array[u32, 4]();

with entry {
    early = rdtsc();
    cpuid(u32(0), u32(0), addressof(named));
    print(rdtsc() > early, named[1] != u32(0));
}
```

```text
True True
```

- **What the processor refuses, it refuses as the program runs.** A register or an instruction
  of a kernel (`rdmsr`, `cr3`, a port, `hlt`, `midr_el1` on some systems) stops a program the
  system runs as a user's, as the instruction does in any language. These are for a program that
  is the system: a [bare program](../apps/bare.md) for UEFI.
- **Each is its architecture's**, as the intrinsics are: a function of `machine.x86_64.system`
  has no body in a build for AArch64 (E2087).
- **What `system` has not, an asm body writes**: these are functions of Jac over instructions,
  and a program's own are written the same way.

## See also

- [Asm bodies](../language/impl.md#asm-bodies), for an instruction neither module has.
- [Vectors](../accel/vectors.md), the values the intrinsics take and give.
- [C modules](../interop/c-modules.md#the-vendors-intrinsics), which is what the two modules of
  intrinsics are.
- [Bare programs](../apps/bare.md), where the processor is all a program has.
