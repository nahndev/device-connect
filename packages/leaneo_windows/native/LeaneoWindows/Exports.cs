using System.Runtime.InteropServices;

namespace LeaneoWindows;

// C ABI declared in src/leaneo_windows.h. Keep both in sync.
public static class Exports
{
    private const int NotImplemented = -1;

    [UnmanagedCallersOnly(EntryPoint = "lw_version")]
    public static IntPtr Version() => Marshal.StringToCoTaskMemUTF8("0.1.0");

    [UnmanagedCallersOnly(EntryPoint = "lw_list_printers")]
    public static IntPtr ListPrinters() => Marshal.StringToCoTaskMemUTF8("[]");

    [UnmanagedCallersOnly(EntryPoint = "lw_print_pdf")]
    public static int PrintPdf(IntPtr printerName, IntPtr pdfPath) => NotImplemented;

    [UnmanagedCallersOnly(EntryPoint = "lw_free")]
    public static void Free(IntPtr ptr) => Marshal.FreeCoTaskMem(ptr);
}
