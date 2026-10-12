# Third-party notices

This project includes third-party AutoHotkey libraries and Microsoft WebView2 loader binaries.

## AutoHotkey v2

AutoHotkey v2 is used as the scripting runtime for the Praxis automation project. The environment
validated against this repository uses v2.0.30, since Praxis V3 is a 64-bit runtime only.

`vendor/AutoHotkey64.exe` is that interpreter (1,284,608 bytes, SHA-256
`2EAB99848EBC07F8AB0CC448BF69AF8C700B2FC7FCD1FF8794DF743DCC58DA51`). It is versioned because the
build passes it to Ahk2Exe as `/base`, and the bitness of the produced executable comes from its PE
header. It is not code-signed.

License and project details: https://www.autohotkey.com/

## AutoHotkey Ahk2Exe compiler

`vendor/Ahk2Exe.exe` is the official AutoHotkey script compiler, version `1.1.37.02a2`
(995,328 bytes, SHA-256 `E54A599B19BAA5C1688849BBAE7A9CF049EEFCCD4F704C67941B40DA13A625B2`). It is
versioned in the repository so every machine compiles Praxis V3 with the same compiler.

The compiler is distributed under the AutoHotkey license (GPL v2) as part of the AutoHotkey
distribution. The binary is **not code-signed**; this does not affect compilation.

### Known defect in this compiler build

This Ahk2Exe build does not embed a string literal longer than **65.521 characters on a single
line**. Measured on 2026-10-08 with the versioned binary: a 65.521-character literal is embedded
correctly; at 65.522 the compiler still exits with code `0` but silently drops the literal, and
the produced executable fails at load time with `Missing """`. The same script loads without error
when run from source, so this is a compiler defect and not a defect in the input.

Two consequences for this repository:

- Generated AutoHotkey artifacts must never place a single literal above 65.521 characters on one
  line. `build/generated/Praxis_Ui.ahk` embeds the interface as Base64 and is emitted as several
  lines concatenated with `.` for this reason.
- A successful compiler exit code does **not** prove that a long literal reached the executable.
  The distribution checklist verifies the executable at runtime (`Praxis.exe --integrity-check`
  plus a normal start) rather than trusting the build result.

License and project details: https://www.autohotkey.com/

## Microsoft Edge WebView2

The vendored WebView2 AutoHotkey wrapper is version 2.0.5 and targets WebView2 SDK 1.0.2903.40.
The vendored 64-bit `WebView2Loader.dll` reports version 1.0.3485.44 and is stored under
`vendor/WebView2Loader/WebView2Loader-x64.dll`. The 32-bit loader is not vendored: Praxis V3 is a
64-bit runtime only.

The wrapper and loader binary came from the preserved Praxis V1 sources. The corresponding loader
binary in Praxis V2 was verified byte-identical. The WebView2 wrapper from V1 is retained as the
canonical copy; the V2 wrapper differs only in its two `#Include` paths.

The build copies the loader into the portable package under `WebView2Loader/`, next to the
executable. `docs/DISTRIBUTION.md` describes that layout.

Microsoft WebView2 terms and distribution documentation:
https://learn.microsoft.com/en-us/microsoft-edge/webview2/

## AutoHotkey libraries from `thqby/ahk2_lib`

`ComVar.ahk`, `JSON.ahk`, `Promise.ahk`, and `WebView2.ahk` are from
[`thqby/ahk2_lib`](https://github.com/thqby/ahk2_lib), under the MIT License. The V1 and V2
copies of `ComVar.ahk`, `JSON.ahk`, and `Promise.ahk` were verified byte-identical. Version
headers identify JSON 1.0.8, Promise 1.0.10, and WebView2 2.0.5. ComVar has no version in its
preserved header. `JSON.ahk` also identifies derivation from HotKeyIt/Yaml. The files' upstream
copyright and SPDX notices remain in each source file.

```text
MIT License

Copyright (c) 2023 thqby

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## AutoHotkey OCR by Descolada

`vendor/OCR.ahk` is `Descolada/OCR` v2.0.0, pinned to the official release tag
[`v2.0.0`](https://github.com/Descolada/OCR/tree/v2.0.0). The vendored file SHA-256 is
`16BA93108853585AB5B6DCB39844B9964033DFFFACBAAEB932D84A47B1E672E6`.

The library wraps Windows `Windows.Media.Ocr`; OCR language packs may need to be installed
separately. Praxis requires the `pt-BR` OCR language pack and does not silently fall back.
The library is included in the AutoHotkey source and compiled into Praxis.

```text
MIT License

Copyright (c) 2023 Descolada

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Distribution

Preserve upstream headers and licenses. Include this notice with distributed builds that contain
these files. The proprietary Praxis license does not replace third-party terms.
