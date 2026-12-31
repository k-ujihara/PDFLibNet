using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Threading;
using System.Windows.Forms;
using PDFLibNet;

static class Report
{
    public static void Result(string name, bool ok, string detail)
    {
        Console.WriteLine((ok ? "PASS " : "FAIL ") + name + " [" + detail + "]");
        Console.Out.Flush();
    }

    public static void WaitFor(Func<bool> condition)
    {
        var end = DateTime.Now.AddSeconds(8);
        while (!condition() && DateTime.Now < end) Thread.Sleep(1);
    }
}

// File names of exported pages. The width of page N is N + a base width, so that mixed up pages are found
public static class NumberingTest
{
    static int WidthOf(string file) { using (var b = new Bitmap(file)) return b.Width; }

    static void Check(string what, string pdf, string dir, string name, int first, int last, int baseWidth, Func<int, string> nameOf)
    {
        Directory.CreateDirectory(dir);
        using (var w = new PDFWrapper())
        {
            w.LoadPDF(pdf);
            if (first == 0)
            {
                w.RenderDPI = 72;
                w.ExportJpg(dir + "\\" + name, 80);
                while (w.IsJpgBusy) Thread.Sleep(10);
                first = 1;
            }
            else w.ExportJpg(dir + "\\" + name, first, last, 72, 80, -1);
        }
        var pages = Enumerable.Range(first, last - first + 1).ToArray();
        var got = Directory.GetFiles(dir).Select(Path.GetFileName).OrderBy(x => x, StringComparer.Ordinal).ToArray();
        var want = pages.Select(nameOf).OrderBy(x => x, StringComparer.Ordinal);
        bool ok = got.SequenceEqual(want) && pages.All(p => WidthOf(dir + "\\" + nameOf(p)) == baseWidth + p);
        Report.Result(what, ok, got.Length + " files");
    }

    public static void Run(string pages40, string pages1000, string dir)
    {
        Func<int, string> normal = p => "out_" + p.ToString("000") + ".jpg";
        Check("all pages", pages40, dir + "\\a", "out.jpg", 0, 40, 200, normal);
        Check("pages 3-5", pages40, dir + "\\b", "out.jpg", 3, 5, 200, normal);
        Check("single page", pages40, dir + "\\c", "out.jpg", 7, 7, 200, p => "out.jpg");
        Check("no extension, dotted folder", pages40, dir + "\\d.x", "out", 1, 2, 200, p => "out_" + p.ToString("000"));
        Check("two dots", pages40, dir + "\\e", "a.b.jpeg", 1, 2, 200, p => "a.b_" + p.ToString("000") + ".jpeg");
        // The second byte of these characters is 0x5C (a backslash) in Shift_JIS
        // PDFLibNet converts file names to the ANSI code page, so they only work if it has these characters
        const string japanese = "\u8868\u30BD";
        if (System.Text.Encoding.Default.GetString(System.Text.Encoding.Default.GetBytes(japanese)) == japanese)
        {
            Check("0x5C in name", pages40, dir + "\\f.x", "\u8868\u30BD", 1, 2, 200, p => "\u8868\u30BD_" + p.ToString("000"));
            Check("0x5C after dot", pages40, dir + "\\g", "\u8868.\u30BD", 1, 2, 200, p => "\u8868_" + p.ToString("000") + ".\u30BD");
        }
        else Console.WriteLine("SKIP Japanese file names (the ANSI code page has no Japanese characters)");
        Check("4 digits", pages1000, dir + "\\h", "out.jpg", 998, 1000, 100, p => "out_" + p.ToString("0000") + ".jpg");
    }
}

// Progress and cancelling of exports, with two instances and with events of other programs
public static class EventTest
{
    class Doc
    {
        public PDFWrapper W = new PDFWrapper();
        public volatile int Page;
        readonly string output;

        public Doc(string pdf, string output)
        {
            this.output = output;
            W.LoadPDF(pdf);
            W.ExportJpgProgress += (count, page) => { Page = page; Thread.Sleep(15); return true; };
        }
        public void Start(int last, int wait) { Page = 0; W.ExportJpg(output, 1, last, 72, 80, wait); }
        public void WaitForPage(int n) { Report.WaitFor(() => Page >= n); }
        public bool Finish() { Report.WaitFor(() => !W.IsJpgBusy); return !W.IsJpgBusy; }
    }

    public static void Run(string pdf, string dir)
    {
        var a = new Doc(pdf, dir + "\\a.jpg");
        var b = new Doc(pdf, dir + "\\b.jpg");
        a.Start(40, -1);
        Report.Result("export all", a.Page == 40, a.Page + "/40 pages");
        a.Finish();
        using (var e = new EventWaitHandle(false, EventResetMode.ManualReset, "CancellEvent"))
        {
            a.Start(40, 0); a.WaitForPage(3); e.Set();
            bool idle = a.Finish();
            Report.Result("cancel event of another program is ignored", idle && a.Page == 40, a.Page + "/40 pages");
        }
        using (var e = new EventWaitHandle(false, EventResetMode.ManualReset, "FinishedEvent"))
        {
            a.Page = 0;
            var t = new Thread(() => { a.WaitForPage(5); e.Set(); });
            t.Start(); a.Start(40, -1);
            int n = a.Page;
            t.Join(); a.Finish();
            Report.Result("finish event of another program is ignored", n == 40, "returned at page " + n);
        }
        b.Start(1, -1); b.Finish();
        a.Start(40, 0); a.WaitForPage(3); b.W.CancelJpgExport();
        bool done = a.Finish();
        Report.Result("cancelling another instance", done && a.Page == 40, a.Page + "/40 pages");
        a.Start(40, 0); a.WaitForPage(3); a.W.CancelJpgExport();
        done = a.Finish();
        Report.Result("cancelling", done && a.Page < 40, a.Page + "/40 pages");
        a.Start(40, 0); a.WaitForPage(3); a.Start(5, -1);
        Report.Result("restart while running", a.Page == 5, a.Page + "/5 pages");
        a.Finish();

        a.W.RenderDPI = 72; a.W.CurrentPage = 1;
        bool ok = a.W.RenderPage(IntPtr.Zero, true, false);
        for (int i = 2; i <= 10; i++)
        {
            a.W.CurrentPage = i; a.W.RenderPageThread(IntPtr.Zero, false);
            a.W.CurrentPage = i + 1; ok &= a.W.RenderPage(IntPtr.Zero, true, false);
        }
        Report.Result("render thread", ok && a.W.PageWidth == 211, "width " + a.W.PageWidth);
        a.W.Dispose(); b.W.Dispose();
    }
}

// Dispose while an export is running
public static class DisposeTest
{
    static bool IsFree(string file)
    {
        try { using (new FileStream(file, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) return true; }
        catch (IOException) { return false; }
    }

    public static void Run(string mode, string pdf, string dir)
    {
        string copy = dir + "\\copy.pdf", output = dir + "\\out.jpg";
        File.Copy(pdf, copy, true);
        if (mode == "ui") { RunUi(copy, output); return; }

        bool inCallback = mode == "progress" || mode == "finished";
        int rounds = inCallback ? 5 : 15, late = 0, locked = 0;
        long longest = 0;
        for (int r = 0; r < rounds; r++)
        {
            var w = new PDFWrapper();
            int page = 0;
            bool disposed = false;
            var done = new ManualResetEvent(false);
            Stream stream = null;
            if (mode == "stream") { stream = new MemoryStream(File.ReadAllBytes(copy)); w.LoadPDF(stream); }
            else w.LoadPDF(copy);
            w.ExportJpgProgress += (count, p) =>
            {
                if (disposed) Interlocked.Increment(ref late);
                page = p;
                if (mode == "slow") Thread.Sleep(30);
                if (mode == "progress" && p == 3) { w.Dispose(); disposed = true; done.Set(); }
                return true;
            };
            w.ExportJpgFinished += () =>
            {
                if (disposed) Interlocked.Increment(ref late);
                if (mode == "finished") { w.Dispose(); disposed = true; done.Set(); }
            };
            w.ExportJpg(output, 1, mode == "finished" ? 3 : 40, mode == "render" || mode == "stream" ? 300 : 72, 80, 0);
            if (inCallback)
            {
                if (!done.WaitOne(8000)) { Report.Result("dispose " + mode, false, "hang"); return; }
            }
            else
            {
                if (mode != "early") Report.WaitFor(() => page >= 2 + r % 4);
                var time = Stopwatch.StartNew();
                w.Dispose(); disposed = true;
                longest = Math.Max(longest, time.ElapsedMilliseconds);
                if (stream != null) stream.Dispose();
                if (mode != "slow" && !IsFree(copy)) locked++;
            }
            GC.Collect();
            Thread.Sleep(60);
            if (!IsFree(copy)) locked++;
        }
        Report.Result("dispose " + mode, late == 0 && locked == 0,
            rounds + " rounds, late callbacks " + late + ", file still locked " + locked + ", longest " + longest + "ms");
    }

    // Dispose on the UI thread while the callback waits for the UI thread
    static void RunUi(string pdf, string output)
    {
        string result = null;
        var thread = new Thread(() =>
        {
            var form = new Form { ShowInTaskbar = false, Opacity = 0 };
            var w = new PDFWrapper();
            w.LoadPDF(pdf);
            int notified = 0;
            long ms = 0;
            bool finished = false;
            w.ExportJpgProgress += (count, page) =>
            {
                if (page == 3)
                {
                    form.BeginInvoke((Action)(() =>
                    {
                        Thread.Sleep(100);
                        var time = Stopwatch.StartNew();
                        w.Dispose();
                        ms = time.ElapsedMilliseconds;
                        finished = true;
                    }));
                    Thread.Sleep(20);
                }
                form.Invoke((Action)(() => { notified = page; }));
                return true;
            };
            form.Shown += (s, e) => w.ExportJpg(output, 1, 40, 72, 80, 0);
            var timer = new System.Windows.Forms.Timer { Interval = 1000 };
            timer.Tick += (s, e) =>
            {
                if (!finished) return;
                result = "Dispose " + ms + "ms, " + notified + " pages notified";
                timer.Stop();
                form.Close();
            };
            timer.Start();
            Application.Run(form);
        });
        thread.SetApartmentState(ApartmentState.STA);
        thread.IsBackground = true;
        thread.Start();
        bool ended = thread.Join(15000);
        Report.Result("dispose ui", ended && result != null, result ?? "UI thread hung");
        if (!ended) Environment.Exit(3);
    }
}
