using System.Runtime.InteropServices;

namespace WindowsCore.Printer;

// Printing via GDI (gdi32.dll), source-generated P/Invoke.
internal static partial class Gdi32
{
    // Strings are native (HGlobal) pointers, not string fields: a blittable struct is required for source-generated
    // P/Invoke. The caller marshals DocName/Output/DataType with Marshal.StringToHGlobalUni and frees them.
    [StructLayout(LayoutKind.Sequential)]
    public struct DocInfo
    {
        public int Size;
        public IntPtr DocName;
        public IntPtr Output;
        public IntPtr DataType;
        public int Type;
    }

    [LibraryImport("gdi32.dll", EntryPoint = "CreateDCW", StringMarshalling = StringMarshalling.Utf16)]
    public static partial IntPtr CreateDC(string? driver, string device, string? output, IntPtr devMode);

    [LibraryImport("gdi32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool DeleteDC(IntPtr hdc);

    [LibraryImport("gdi32.dll", EntryPoint = "StartDocW")]
    public static partial int StartDoc(IntPtr hdc, in DocInfo docInfo);

    [LibraryImport("gdi32.dll")]
    public static partial int EndDoc(IntPtr hdc);

    [LibraryImport("gdi32.dll")]
    public static partial int StartPage(IntPtr hdc);

    [LibraryImport("gdi32.dll")]
    public static partial int EndPage(IntPtr hdc);

    [LibraryImport("gdi32.dll", EntryPoint = "TextOutW", StringMarshalling = StringMarshalling.Utf16)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool TextOut(IntPtr hdc, int x, int y, string text, int count);
}
