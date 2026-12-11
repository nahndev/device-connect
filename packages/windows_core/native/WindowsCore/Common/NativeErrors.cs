namespace WindowsCore.Common;

// Error codes shared by every area. Keep in sync with the Spec in README.md.
public static class NativeErrors
{
    public const int Success = 0;
    public const int NotImplemented = -1;
    public const int InvalidArgument = -2;
    public const int ProtectionFailed = -3;
    public const int KeyNotFound = -4;
    public const int KeyFailed = -5;
    public const int PrinterNotFound = -6;
    public const int PdfInvalid = -7;
    public const int SpoolerFailed = -8;
    public const int NotPackaged = -9;
    public const int StartupFailed = -10;
}
