using JustTypeIt;

public class WritingActivityTests
{
    [Fact] public void CountsChangeNotificationsRatherThanCommandsOrKeystrokes()
    {
        var activity = new WritingActivity();
        activity.WithToolEdit(() => { }); // No change notification.
        activity.RecordChange(); // Could be paste, undo, typing, etc.
        activity.WithToolEdit(activity.RecordChange);
        Assert.Equal((1L, 1L), (activity.ToolEdits, activity.OtherEdits));
        activity.Reset();
        Assert.Equal((0L, 0L), (activity.ToolEdits, activity.OtherEdits));
    }

    [Fact] public void FailedToolCannotMisclassifyTheNextEdit()
    {
        var activity = new WritingActivity();
        Assert.Throws<InvalidOperationException>(() => activity.WithToolEdit(() => throw new InvalidOperationException()));
        activity.RecordChange();
        Assert.Equal((0L, 1L), (activity.ToolEdits, activity.OtherEdits));
    }
}
