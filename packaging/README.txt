PDFLibNet @VERSION@ (x64)
=======================

A .NET Framework library to display and search PDF files, extract text, and
export pages to JPEG.


Requirements
------------
- 64-bit Windows, and an application that runs as x64
  (for AnyCPU, turn off "Prefer 32-bit")
- .NET Framework 4.8 (not tested with .NET 5 or later)
- The latest Microsoft Visual C++ Redistributable (x64)
  https://aka.ms/vc14/vc_redist.x64.exe


Usage
-----
1. Before extracting the zip file, open its properties and select "Unblock".
   Skip this step if the option is not shown.
2. Add a reference to PDFLibNet.dll to your project, and set the platform to
   x64.

    using (var pdf = new PDFLibNet.PDFWrapper())
    {
        if (!pdf.LoadPDF(@"C:\sample.pdf")) return;
        int pages = pdf.PageCount;
        string text = pdf.Pages[1].Text;                      // text of page 1
        using (var image = pdf.Pages[1].GetBitmap(150, true)) // page 1 at 150 dpi
            image.Save(@"C:\page1.png");
    }


Replacing an earlier version (based on Xpdf 3.02)
-------------------------------------------------
- AssemblyVersion is still 2.0.0.0. Check the file version (@VERSION@) to tell
  the versions apart.
- There is no 32-bit version.
- Rendering with MuPDF has been removed.
- PostScript output is now Level 3.


Troubleshooting
---------------
- "Could not load file or assembly 'PDFLibNet.dll' or one of its dependencies":
  install the Visual C++ Redistributable (x64).
- "An attempt was made to load a program with an incorrect format":
  the application is running as a 32-bit process.


License and source code
-----------------------
This DLL contains a modified version of Xpdf 4.06 (Copyright 1996-2025
Glyph & Cog, LLC), which is licensed under the GNU General Public License
(GPL), version 2 or version 3. If you distribute this DLL, or an application
that includes it, you must comply with the GPL.

Source code of this DLL, including the modified Xpdf:
  https://github.com/k-ujihara/PDFLibNet/tree/@TAG@

It also contains:
- FreeType 2.15.0: Portions of this software are copyright The FreeType Project
  (www.freetype.org). All rights reserved.
- libjpeg-turbo: This software is based in part on the work of the Independent
  JPEG Group.

The license texts are in the "licenses" folder. There is NO WARRANTY.
