#import "Patches/HideSplitHeader/HideSplitHeader.m"

DPPatch *const *DPPatches;
NSUInteger DPPatchCount;
BOOL DPTesting = YES;

static BOOL gTabsAtTop;
BOOL DPTabsAtTop(NSWindow *window) { return gTabsAtTop; }
BOOL (*DPNeedsCornerRoom)(NSView *bar);
void DPInstallCornerGap(void) {}
void DPRelayoutToolbars(void) {}
NSString *DPVerifyCornerGap(void) { return nil; }

@interface _TtC5ARCUI11FlippedView : NSView
@end
@implementation _TtC5ARCUI11FlippedView
- (BOOL)isFlipped { return YES; }
@end

@interface _TtC15TabPresentation24TabPaneDropContainerView : NSView
@end
@implementation _TtC15TabPresentation24TabPaneDropContainerView
- (BOOL)isFlipped { return YES; }
@end

@interface _TtC10TabToolbar24TabMinimizedPaneTrayView : NSView
@end
@implementation _TtC10TabToolbar24TabMinimizedPaneTrayView
@end

@interface _TtC10TabToolbar24TabToolbarViewController : NSViewController
@property(nonatomic) NSScrollView *scroll;
@end
@implementation _TtC10TabToolbar24TabToolbarViewController
- (void)loadView {
    self.view = [NSView new];
    self.scroll = [NSScrollView new];
    self.scroll.documentView = [_TtC10TabToolbar24TabMinimizedPaneTrayView new];
    self.scroll.hidden = YES;
    [self.view addSubview:self.scroll];
}
@end

// Lays out like Dia 1.62: the header on top and the panes below it, or a single page 5 pt from the edges.
@interface _TtC15TabPresentation29TabPresentationViewController : NSViewController
@property(nonatomic) _TtC10TabToolbar24TabToolbarViewController *toolbar;
@property(nonatomic) NSView *panes;
@property(nonatomic) BOOL split;
@end
@implementation _TtC15TabPresentation29TabPresentationViewController
- (void)loadView {
    self.view = [[_TtC15TabPresentation24TabPaneDropContainerView alloc] initWithFrame:NSMakeRect(0, 0, 1000, 800)];
    self.panes = [_TtC5ARCUI11FlippedView new];
    self.toolbar = [_TtC10TabToolbar24TabToolbarViewController new];
    [self.view addSubview:self.panes];
}
- (void)viewWillLayout {
    [super viewWillLayout];
    CGFloat header = gTabsAtTop ? 42 : 50, top = self.split ? header : gTabsAtTop ? 0 : 5;
    if (self.split && !self.toolbar.view.superview) [self.view addSubview:self.toolbar.view];
    if (!self.split) [self.toolbar.view removeFromSuperview];
    self.toolbar.view.frame = NSMakeRect(0, 0, 1000, header);
    self.panes.frame = NSMakeRect(5, top, 990, 795 - top);
}
@end

static int failures;
static void Check(BOOL ok, NSString *name) {
    printf("%s %s\n", ok ? "ok  " : "FAIL", name.UTF8String);
    failures += !ok;
}

int main(void) {
    @autoreleasepool {
        DPInstallHideSplitHeader();
        _TtC15TabPresentation29TabPresentationViewController *page = [_TtC15TabPresentation29TabPresentationViewController new];
        NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 1000, 800) styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
        window.releasedWhenClosed = NO;
        window.contentView = page.view;
        NSView *header = page.toolbar.view;
        for (int top = 0; top < 2; top++) {
            gTabsAtTop = top;
            NSString *layout = top ? @"top tabs" : @"sidebar";
            NSRect single = NSMakeRect(5, top ? 0 : 5, 990, top ? 795 : 790);
            NSRect below = NSMakeRect(5, top ? 42 : 50, 990, top ? 753 : 745);
            void (^layOut)(BOOL, BOOL) = ^(BOOL on, BOOL split) {
                DPHideSplitHeader.on = on;
                page.split = split;
                [page viewWillLayout];
            };
            layOut(NO, YES);
            Check(!header.hidden && NSEqualRects(page.panes.frame, below), [layout stringByAppendingString:@": off leaves the header and panes alone"]);
            layOut(YES, YES);
            Check(header.hidden && NSEqualRects(page.panes.frame, single), [layout stringByAppendingString:@": on gives the panes the place of a single page"]);
            page.panes.frame = page.panes.frame;
            Check(NSEqualRects(page.panes.frame, single), [layout stringByAppendingString:@": setting the moved frame again doesn’t move it twice"]);
            page.toolbar.scroll.hidden = NO;
            [page.toolbar.scroll.documentView addSubview:[NSView new]];
            layOut(YES, YES);
            Check(!header.hidden && NSEqualRects(page.panes.frame, below), [layout stringByAppendingString:@": the header comes back while a pane is minimized"]);
            page.toolbar.scroll.hidden = YES;
            [page.toolbar.scroll.documentView.subviews.firstObject removeFromSuperview];
            layOut(YES, YES);
            Check(header.hidden && NSEqualRects(page.panes.frame, single), [layout stringByAppendingString:@": and goes again once it’s restored"]);
            layOut(YES, NO);
            Check(NSEqualRects(page.panes.frame, single), [layout stringByAppendingString:@": a page without a split keeps Dia’s frame"]);
            layOut(YES, YES);
            layOut(NO, YES);
            Check(!header.hidden && NSEqualRects(page.panes.frame, below), [layout stringByAppendingString:@": turning it off restores the header"]);
        }
        [window close];
    }
    printf(failures ? "%d failed\n" : "all passed\n", failures);
    return failures != 0;
}
