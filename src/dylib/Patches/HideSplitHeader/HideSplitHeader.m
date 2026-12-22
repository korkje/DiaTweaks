#import "StdPatch/StdPatch.h"
#import "Patches/HideToolbar/HideToolbar.h"
#import "Patches/WindowControlsInSidebar/CornerGap.h"

extern DPPatch DPHideSplitHeader;

static NSView *DPSplitHeaderIn(NSView *page) {
    for (NSView *sub in page.subviews)
        if (DPIsKind(sub.nextResponder, DPDiaSplitHeaderController)) return sub;
    return nil;
}

// A minimized pane can only be brought back from the header, so the header stays while there is one.
static BOOL DPHasMinimizedPanes(NSView *header) {
    NSView *tray = DPFindView(header, ^BOOL(NSView *view) { return DPIsKind(view, DPDiaMinimizedPaneTray); });
    return tray && !tray.enclosingScrollView.hidden && tray.subviews.count;
}

static BOOL DPDropsSplitHeader(NSView *header) {
    return header && DPHideSplitHeader.on && !DPHasMinimizedPanes(header);
}

// Dia puts the panes right below the header, so give them the place a page without a split has.
static void DPPanes_setFrame(NSView *self, SEL _cmd, NSRect frame) {
    if (DPHideSplitHeader.on && DPIsKind(self.superview, DPDiaDropContainer)) {
        NSView *header = DPSplitHeaderIn(self.superview);
        CGFloat bottom = NSMaxY(frame);
        if (DPDropsSplitHeader(header) && NSMinY(frame) >= NSHeight(header.frame) - 0.5) {
            frame.origin.y = DPTabsAtTop(self.window) ? 0 : NSHeight(self.superview.bounds) - bottom;
            frame.size.height = bottom - NSMinY(frame);
        }
    }
    DPCallOriginal(DPPanes_setFrame, self, frame);
}

static void DPPresentation_viewWillLayout(NSViewController *self, SEL _cmd) {
    DPCallOriginal(DPPresentation_viewWillLayout, self);
    NSView *header = DPSplitHeaderIn(self.view);
    BOOL drop = DPDropsSplitHeader(header);
    if (!header || header.hidden == drop) return;
    header.hidden = drop;
    DPRelayoutToolbars();
}

// The header kept the window controls off the panes while the sidebar is closed, so the first pane’s toolbar makes room.
static BOOL DPBelowDroppedHeader(NSView *bar) {
    if (!DPHideSplitHeader.on || !bar) return DPHideSplitHeader.on;
    for (NSView *view = bar.superview; view; view = view.superview)
        if (DPIsKind(view, DPDiaDropContainer)) return DPSplitHeaderIn(view).hidden;
    return NO;
}

static void DPInstallHideSplitHeader(void) {
    DPHook(DPDiaTabPresentationController, @selector(viewWillLayout), (IMP)DPPresentation_viewWillLayout);
    DPHook(DPDiaFlippedView, @selector(setFrame:), (IMP)DPPanes_setFrame);
    DPNeedsCornerRoom = DPBelowDroppedHeader;
    DPInstallCornerGap();
}

static void DPApplyHideSplitHeader(DPPatch *patch) {
    for (NSView *page in DPFindAllViews(DPDiaDropContainer)) page.needsLayout = YES;
}

static NSString *DPVerifyHideSplitHeader(DPPatch *patch) {
    for (NSView *page in DPFindViews(DPDiaDropContainer)) {
        NSView *header = DPSplitHeaderIn(page);
        if (!header) continue;
        BOOL drop = DPDropsSplitHeader(header);
        if (header.hidden != drop) return drop ? @"split header still shows" : @"split header is still hidden";
        for (NSView *panes in page.subviews) {
            if (!DPIsKind(panes, DPDiaFlippedView) || panes.hidden) continue;
            if (NSMinY(panes.frame) < NSHeight(header.frame) - 0.5 != drop) return drop ? @"panes didn’t move up into the header’s place" : @"panes aren’t below the split header";
        }
    }
    return DPVerifyCornerGap();
}

DP_PATCH(DPHideSplitHeader) {
    .key = @"hideSplitHeader",
    .order = 52,
    .title = @"Hide Split Header",
    .detail = @"Hide the bar above split tabs, with the split’s name and the Add button. It shows while a pane is minimized, so you can bring it back.",
    .symbol = @"rectangle.split.2x1.fill",
    .tint = @"systemIndigoColor",
    .section = @"Toolbar",
    .classes = DPClasses(DPDiaDropContainer, DPDiaFlippedView, DPDiaTabPresentationController, DPDiaSplitHeaderController),
    .installLate = YES,  // Edge-to-Edge must get the frame without the header, or it can’t close the gap above the page.
    .install = DPInstallHideSplitHeader,
    .apply = DPApplyHideSplitHeader,
    .verify = DPVerifyHideSplitHeader,
};
