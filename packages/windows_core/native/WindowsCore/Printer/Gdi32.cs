using System.Runtime.InteropServices;

namespace WindowsCore.Printer;

// GDI (gdi32.dll), source-generated P/Invoke.
internal static unsafe partial class Gdi32
{
    public const int HorzRes = 8;
    public const int VertRes = 10;
    public const int LogPixelsX = 88;
    public const int LogPixelsY = 90;
    public const int Halftone = 4;
    public const uint DibRgbColors = 0;
    public const uint SrcCopy = 0x00CC0020;
    public const uint BiRgb = 0;
    public const int GdiError = -1;

    [StructLayout(LayoutKind.Sequential)]
    public struct DocInfo
    {
        public int Size;
        public char* DocName;
        public char* Output;
        public char* Datatype;
        public uint Type;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct BitmapInfoHeader
    {
        public uint Size;
        public int Width;
        public int Height;
        public ushort Planes;
        public ushort BitCount;
        public uint Compression;
        public uint SizeImage;
        public int XPelsPerMeter;
        public int YPelsPerMeter;
        public uint ClrUsed;
        public uint ClrImportant;
    }

    [LibraryImport("gdi32.dll", EntryPoint = "CreateDCW", StringMarshalling = StringMarshalling.Utf16, SetLastError = true)]
    public static partial IntPtr CreateDC(string driver, string device, IntPtr output, IntPtr devMode);

    [LibraryImport("gdi32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool DeleteDC(IntPtr dc);

    [LibraryImport("gdi32.dll", EntryPoint = "StartDocW", SetLastError = true)]
    public static partial int StartDoc(IntPtr dc, DocInfo* info);

    [LibraryImport("gdi32.dll", SetLastError = true)]
    public static partial int EndDoc(IntPtr dc);

    [LibraryImport("gdi32.dll")]
    public static partial int AbortDoc(IntPtr dc);

    [LibraryImport("gdi32.dll", SetLastError = true)]
    public static partial int StartPage(IntPtr dc);

    [LibraryImport("gdi32.dll", SetLastError = true)]
    public static partial int EndPage(IntPtr dc);

    [LibraryImport("gdi32.dll")]
    public static partial int GetDeviceCaps(IntPtr dc, int index);

    [LibraryImport("gdi32.dll")]
    public static partial int SetStretchBltMode(IntPtr dc, int mode);

    [LibraryImport("gdi32.dll", SetLastError = true)]
    public static partial int StretchDIBits(
        IntPtr dc, int xDest, int yDest, int destWidth, int destHeight,
        int xSrc, int ySrc, int srcWidth, int srcHeight,
        void* bits, BitmapInfoHeader* info, uint usage, uint rop);
}
