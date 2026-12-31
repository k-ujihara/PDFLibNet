# PDFLibNet

A .NET Framework library to display and search PDF files, extract text, and export pages to JPEG.
It is a C++/CLI wrapper around a modified version of [Xpdf](https://www.xpdfreader.com/) 4.06.

## Requirements

- 64-bit Windows, and an application that runs as x64 (for AnyCPU, turn off "Prefer 32-bit")
- .NET Framework 4.8 (not tested with .NET 5 or later)
- The latest [Microsoft Visual C++ Redistributable (x64)](https://aka.ms/vc14/vc_redist.x64.exe)

## Usage

Add a reference to `PDFLibNet.dll`, and set the platform of your project to x64.

```csharp
using (var pdf = new PDFLibNet.PDFWrapper())
{
    if (!pdf.LoadPDF(@"C:\sample.pdf")) return;
    int pages = pdf.PageCount;
    string text = pdf.Pages[1].Text;                      // text of page 1
    using (var image = pdf.Pages[1].GetBitmap(150, true)) // page 1 at 150 dpi
        image.Save(@"C:\page1.png");
}
```

## Building

Visual Studio 2026 is required, with the "Desktop development with C++" workload, C++ MFC, C++/CLI support,
and a Windows 10 or 11 SDK. Open `PDFLibNet.sln` and build `Release|x64`, or run this in a Developer Command Prompt:

```
msbuild PDFLibNet.sln -m -p:Configuration=Release -p:Platform=x64
```

The result is `Release\x64\PDFLibNet.dll`. There is no 32-bit configuration.

To run the regression tests, build both `Release|x64` and `Debug|x64`, and run `tests\Run-Tests.cmd`.
See [tests/README.md](tests/README.md) (in Japanese).

## Source tree

| Folder | Contents |
|---|---|
| `PDFLibNet` | The .NET classes (C++/CLI) |
| `libAFPDFLib` | The native layer between the .NET classes and Xpdf |
| `xpdf-4.06` | Xpdf. Changes for this library are marked with `PDFLibNet:` comments |
| `freetype-2.15.0` | FreeType |
| `jpeg` | libjpeg-turbo |
| `tests` | Regression tests |
| `packaging` | Makes the zip file of a release |

[THIRD-PARTY.md](THIRD-PARTY.md) lists the versions of the libraries, and what was changed in them.

## Version numbers

The file version is in `PDFLibNet/PDFLibNet.rc`. `AssemblyVersion` in `PDFLibNet/AssemblyInfo.cpp` stays at 2.0.0.0,
because the DLL is strong-named: changing it breaks applications that were built with an earlier version.

## Making a release

Development takes place on `develop`. Pushing to it does not start a build.

1. Set the file version, and open a pull request from `develop` to `master`. GitHub Actions builds and tests it.
   Use a draft pull request if it is not a release candidate yet.
2. Merge it, tag the commit on `master`, and push the tag: `git tag v2.1.0.0`, `git push origin v2.1.0.0`
3. GitHub Actions builds and tests the tag, and makes a draft release with the zip file. Check it, and publish it.

To make the same zip file on your computer, run `packaging\Make-Release.cmd v2.1.0.0`. It does not publish anything.

## Changes in 2.1.0.0

- Xpdf was updated from 3.02 to 4.06, FreeType to 2.15.0, and libjpeg 6b was replaced with libjpeg-turbo.
- Damaged PDF files no longer terminate the application.
- `Dispose` is safe while pages are being exported, and instances no longer interfere with each other.
- `ExportJpg` writes each page to its own file.
- `FindText`, `PDFPage.ExtractText`, and `PDFPage.HasText` were fixed.
- The 32-bit version and rendering with MuPDF were removed.
- PostScript output is now Level 3.

## License

Xpdf is licensed under the GNU General Public License (GPL), version 2 or version 3. If you distribute this library,
or an application that includes it, you must comply with the GPL.
See [xpdf-4.06/README](xpdf-4.06/README), [COPYING](xpdf-4.06/COPYING), and [COPYING3](xpdf-4.06/COPYING3).

- Xpdf: Copyright 1996-2025 Glyph & Cog, LLC
- FreeType: Portions of this software are copyright The FreeType Project (www.freetype.org). All rights reserved.
  See [LICENSE.TXT](freetype-2.15.0/LICENSE.TXT).
- libjpeg-turbo: This software is based in part on the work of the Independent JPEG Group.
  See [LICENSE.md](jpeg/LICENSE.md).
