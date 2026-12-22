#import <AppKit/AppKit.h>

BOOL DPIsCornerHeader(NSView *header);
BOOL DPInFloatingSidebar(NSView *view);
BOOL DPSidebarClosed(NSView *corner);
NSStackView *DPHeaderRow(NSView *header);
void DPRelayoutCorner(NSView *header);
void DPRelayoutToolbars(void);
// Set by a tweak that puts a toolbar Dia laid out below the window controls beside them, so it needs room for them.
// With nil it answers whether any toolbar may.
extern BOOL (*DPNeedsCornerRoom)(NSView *bar);
void DPInstallCornerGap(void);
NSString *DPVerifyCornerGap(void);
