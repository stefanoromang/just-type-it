// Read-only Sparkle integration probe. Never downloads or installs the offered application.
#import <Cocoa/Cocoa.h>
#import <Sparkle/Sparkle.h>

@interface Probe : NSObject <SPUUpdaterDelegate>
@property BOOL authenticated;
@property(copy) NSString *url, *expected;
@end
@implementation Probe
- (NSString *)feedURLStringForUpdater:(SPUUpdater *)updater { return self.url; }
- (void)updater:(SPUUpdater *)updater didFinishLoadingAppcast:(SUAppcast *)appcast {
    self.authenticated = appcast.signingValidationStatus == SPUAppcastSigningValidationStatusSucceeded;
}
- (void)updater:(SPUUpdater *)updater didFindValidUpdate:(SUAppcastItem *)item {
    exit(self.authenticated && [self.expected isEqual:item.versionString] ? 0 : 1);
}
- (void)updaterDidNotFindUpdate:(SPUUpdater *)updater error:(NSError *)error {
    exit(self.authenticated && [self.expected isEqual:@"none"] ? 0 : 1);
}
- (void)updater:(SPUUpdater *)updater didAbortWithError:(NSError *)error {
    if ([self.expected isEqual:@"invalid"] && [error.domain isEqual:SUSparkleErrorDomain] && error.code == SUAppcastParseError) exit(0);
    if ([self.expected isEqual:@"offline"]) {
        for (NSError *cause = error; cause; cause = cause.userInfo[NSUnderlyingErrorKey]) {
            if ([cause.domain isEqual:NSURLErrorDomain] && cause.code == NSURLErrorCannotConnectToHost) exit(0);
        }
    }
    NSLog(@"%@", error); exit(1);
}
@end

int main(int argc, const char **argv) { @autoreleasepool {
    if (argc != 4) return 2;
    NSBundle *host = [NSBundle bundleWithPath:@(argv[1])];
    Probe *probe = [Probe new]; probe.url = @(argv[2]); probe.expected = @(argv[3]);
    SPUStandardUserDriver *driver = [[SPUStandardUserDriver alloc] initWithHostBundle:host delegate:nil];
    SPUUpdater *updater = [[SPUUpdater alloc] initWithHostBundle:host applicationBundle:host userDriver:driver delegate:probe];
    NSError *error = nil;
    if (![updater startUpdater:&error]) { NSLog(@"%@", error); return 1; }
    if (updater.updateCheckInterval != 604800 || !updater.automaticallyChecksForUpdates || !updater.automaticallyDownloadsUpdates) return 1;
    updater.automaticallyChecksForUpdates = NO;
    if (updater.automaticallyChecksForUpdates || updater.automaticallyDownloadsUpdates) return 1;
    updater.automaticallyChecksForUpdates = YES;
    [updater checkForUpdateInformation];
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:15]];
    NSLog(@"Probe timed out"); return 2;
} }
