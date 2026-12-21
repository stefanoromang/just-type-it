using System;

namespace JustTypeIt;

/// Counts synchronous editor changes for one open document. No text or event history.
public sealed class WritingActivity
{
    public long ToolEdits { get; private set; }
    public long OtherEdits { get; private set; }
    private bool toolEdit;

    public void RecordChange()
    {
        if (toolEdit) ToolEdits++; else OtherEdits++;
    }

    public void WithToolEdit(Action edit)
    {
        var previous = toolEdit;
        toolEdit = true;
        try { edit(); } finally { toolEdit = previous; }
    }

    public void Reset() => ToolEdits = OtherEdits = 0;
}
