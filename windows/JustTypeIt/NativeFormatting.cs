// Just Type It – created by Stefano Roman Gunness · MIT License
using System.Runtime.InteropServices;

namespace JustTypeIt;

/// RichEdit formatting is presentation, not a user edit: retain the native text undo buffer.
static class NativeFormatting
{
    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wParam, out IntPtr lParam);

    [UnmanagedFunctionPointer(CallingConvention.StdCall)]
    delegate int UndoControl(IntPtr self, int count, IntPtr actualCount);

    public static bool Apply(RichTextBox editor, Action format)
    {
        IntPtr ole = IntPtr.Zero, document = IntPtr.Zero;
        UndoControl? undo = null;
        bool suspended = false;
        try
        {
            if (SendMessage(editor.Handle, 0x043C, IntPtr.Zero, out ole) == IntPtr.Zero || ole == IntPtr.Zero) return false; // EM_GETOLEINTERFACE
            var id = new Guid("8CC497C0-A1DF-11CE-8098-00AA0047BE5D");
            if (Marshal.QueryInterface(ole, ref id, out document) < 0 || document == IntPtr.Zero) return false;
            // ITextDocument inherits 7 IUnknown/IDispatch slots; Undo follows 15 document methods.
            var method = Marshal.ReadIntPtr(Marshal.ReadIntPtr(document), 22 * IntPtr.Size);
            undo = Marshal.GetDelegateForFunctionPointer<UndoControl>(method);
            if (undo(document, -9999995, IntPtr.Zero) < 0) return false; // tomSuspend preserves existing undo history
            suspended = true;
            format();
            return true;
        }
        finally
        {
            if (suspended) undo!(document, -9999994, IntPtr.Zero); // tomResume, not tomTrue (which resets history)
            if (document != IntPtr.Zero) Marshal.Release(document);
            if (ole != IntPtr.Zero) Marshal.Release(ole);
        }
    }
}
