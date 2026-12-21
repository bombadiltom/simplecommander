// Copyright (C) 2014-2026 Michael Kazakov. Subject to GNU General Public License version 3.
#include "FilePanelsTabbedHolder.h"
#include "PanelTabBarThemeProviderImpl.h"
#include <Panel/UI/PanelTabBarView.h>
#include <NimbleCommander/States/FilePanels/PanelController.h>
#include <NimbleCommander/States/FilePanels/PanelView.h>
#include <NimbleCommander/States/FilePanels/Helpers/LocationFormatter.h>
#include <NimbleCommander/Bootstrap/AppDelegate.h>
#include <Utility/ActionsShortcutsManager.h>
#include <Utility/NativeFSManager.h>
#include <Utility/ObjCpp.h>
#include <Utility/StringExtras.h>
#include <string>
#include <vector>

static const CGFloat g_VolumesBarHeight = 24.;
static const CGFloat g_VolumeButtonHeight = 20.;
static const CGFloat g_VolumeButtonPadding = 12.; // extra width around the icon and title

// A volume button drawn with the colors and font the current theme defines for the file panels' tabs.
@interface NCPanelVolumeButton : NSButton
@property(nonatomic, strong) id<NCPanelTabBarThemeProvider> themeProvider;
- (void)applyTheme;
@end

@implementation NCPanelVolumeButton {
    bool m_Hovered;
    NSTrackingArea *m_TrackingArea;
}

@synthesize themeProvider;

- (NSSize)intrinsicContentSize
{
    const NSSize size = super.intrinsicContentSize;
    return NSMakeSize(size.width + g_VolumeButtonPadding, g_VolumeButtonHeight);
}

- (void)updateTrackingAreas
{
    [super updateTrackingAreas];
    if( m_TrackingArea )
        [self removeTrackingArea:m_TrackingArea];
    m_TrackingArea = [[NSTrackingArea alloc]
        initWithRect:NSZeroRect
             options:NSTrackingMouseEnteredAndExited | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect
               owner:self
            userInfo:nil];
    [self addTrackingArea:m_TrackingArea];
}

- (void)mouseEntered:(NSEvent *) [[maybe_unused]] _event
{
    m_Hovered = true;
    self.needsDisplay = true;
}

- (void)mouseExited:(NSEvent *) [[maybe_unused]] _event
{
    m_Hovered = false;
    self.needsDisplay = true;
}

- (void)drawRect:(NSRect)_dirty_rect
{
    NSColor *background = nil;
    if( self.state == NSControlStateValueOn )
        // Always the "active" selection color: in some themes (e.g. Classic) the inactive one equals the bar's
        // background, which would hide which volume a panel is on whenever the window isn't in front.
        background = self.themeProvider.selectedKeyWndActiveBackgroundColor;
    else if( m_Hovered )
        background = self.themeProvider.regularKeyWndHoverBackgroundColor;
    if( background ) {
        [background set];
        [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:4. yRadius:4.] fill];
    }
    [super drawRect:_dirty_rect];
}

- (void)applyTheme
{
    NSMutableParagraphStyle *const paragraph = [[NSMutableParagraphStyle alloc] init];
    paragraph.lineBreakMode = NSLineBreakByTruncatingTail;
    paragraph.alignment = NSTextAlignmentCenter;
    NSDictionary *const attributes = @{
        NSFontAttributeName: self.themeProvider.font,
        NSForegroundColorAttributeName: self.themeProvider.textColor,
        NSParagraphStyleAttributeName: paragraph
    };
    self.attributedTitle = [[NSAttributedString alloc] initWithString:self.attributedTitle.string
                                                           attributes:attributes];
    [self invalidateIntrinsicContentSize];
    self.needsDisplay = true;
}

@end

@implementation NCPanelVolumesBar {
    NSStackView *m_Stack;
    std::vector<std::string> m_MountPaths; // parallel to the buttons in m_Stack, indexed by button tag
    NSString *m_HighlightedMountPath;
    id<NCPanelTabBarThemeProvider> m_Theme;
}

@synthesize onVolumeSelected;

- (instancetype)initWithFrame:(NSRect)_frame themesManager:(nc::ThemesManager &)_themes_manager
{
    self = [super initWithFrame:_frame];
    if( self ) {
        // An own provider, as each provider holds only one change observation (the tab bar has the other one).
        m_Theme = [[NCPanelTabBarThemeProviderImpl alloc] initWithThemesManager:_themes_manager];
        __weak NCPanelVolumesBar *weak_self = self;
        [m_Theme observeChangesWith:^{
          [weak_self applyTheme];
        }];
        self.translatesAutoresizingMaskIntoConstraints = false;

        m_Stack = [[NSStackView alloc] initWithFrame:NSMakeRect(0, 0, 100, g_VolumesBarHeight)];
        m_Stack.translatesAutoresizingMaskIntoConstraints = false;
        m_Stack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
        m_Stack.alignment = NSLayoutAttributeCenterY;
        m_Stack.distribution = NSStackViewDistributionGravityAreas;
        m_Stack.spacing = 2.;
        m_Stack.edgeInsets = NSEdgeInsetsMake(0, 4, 0, 4);
        [m_Stack setClippingResistancePriority:NSLayoutPriorityDefaultLow
                                forOrientation:NSLayoutConstraintOrientationHorizontal];
        [self addSubview:m_Stack];

        const auto views = NSDictionaryOfVariableBindings(m_Stack);
        [self addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"|-(0)-[m_Stack]-(0)-|"
                                                                     options:0
                                                                     metrics:nil
                                                                       views:views]];
        [self addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"V:|-(0)-[m_Stack]-(1)-|"
                                                                     options:0
                                                                     metrics:nil
                                                                       views:views]];
        [self addConstraint:[NSLayoutConstraint constraintWithItem:self
                                                         attribute:NSLayoutAttributeHeight
                                                         relatedBy:NSLayoutRelationEqual
                                                            toItem:nil
                                                         attribute:NSLayoutAttributeNotAnAttribute
                                                        multiplier:1.0
                                                          constant:g_VolumesBarHeight]];

        NSNotificationCenter *const center = NSWorkspace.sharedWorkspace.notificationCenter;
        for( NSNotificationName name in @[
                 NSWorkspaceDidMountNotification,
                 NSWorkspaceDidUnmountNotification,
                 NSWorkspaceDidRenameVolumeNotification
             ] )
            [center addObserver:self selector:@selector(onVolumesChanged:) name:name object:nil];

        [self reloadVolumes];
    }
    return self;
}

- (void)dealloc
{
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}

- (BOOL)isOpaque
{
    return true;
}

- (void)drawRect:(NSRect) [[maybe_unused]] _dirty_rect
{
    [m_Theme.regularKeyWndBackgroundColor set];
    NSRectFill(self.bounds);
    [m_Theme.separatorColor set];
    NSRectFill(NSMakeRect(0, 0, self.bounds.size.width, 1));
}

- (void)applyTheme
{
    for( NSView *view in m_Stack.views )
        if( auto button = nc::objc_cast<NCPanelVolumeButton>(view) )
            [button applyTheme];
    self.needsDisplay = true;
}

- (void)onVolumesChanged:(NSNotification *) [[maybe_unused]] _notification
{
    // NativeFSManager processes the same workspace notifications, so give it a moment to catch up before reading
    // the list. The second pass picks up slow mounts whose details arrive later.
    __weak NCPanelVolumesBar *weak_self = self;
    for( const double delay : {0.5, 2.0} )
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, static_cast<int64_t>(delay * NSEC_PER_SEC)),
                       dispatch_get_main_queue(),
                       ^{
                         [weak_self reloadVolumes];
                       });
}

- (void)reloadVolumes
{
    for( NSView *view in m_Stack.views.copy )
        [m_Stack removeView:view];
    m_MountPaths.clear();

    using nc::panel::loc_fmt::Formatter;
    using nc::panel::loc_fmt::VolumeFormatter;
    for( const auto &volume : NCAppDelegate.me.nativeFSManager.Volumes() ) {
        if( !volume || volume->mount_flags.dont_browse )
            continue;

        const auto rep = VolumeFormatter::Render(Formatter::RenderEverything, *volume);
        NCPanelVolumeButton *const button = [[NCPanelVolumeButton alloc] initWithFrame:NSZeroRect];
        [button setButtonType:NSButtonTypePushOnPushOff];
        button.bordered = false;
        button.title = rep.menu_title ? rep.menu_title : @"";
        button.image = rep.menu_icon;
        button.target = self;
        button.action = @selector(onVolumeButtonClicked:);
        button.themeProvider = m_Theme;
        [button applyTheme];
        button.imagePosition = NSImageLeading;
        button.imageScaling = NSImageScaleProportionallyDown;
        button.toolTip = rep.menu_tooltip;
        button.refusesFirstResponder = true;
        button.tag = static_cast<NSInteger>(m_MountPaths.size());
        button.cell.lineBreakMode = NSLineBreakByTruncatingTail;
        [button setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow
                                         forOrientation:NSLayoutConstraintOrientationHorizontal];
        [m_Stack addView:button inGravity:NSStackViewGravityLeading];
        m_MountPaths.emplace_back(volume->mounted_at_path);
    }
    [self updateButtonStates];
}

- (void)highlightVolumeAtMountPath:(NSString *)_mount_path
{
    if( m_HighlightedMountPath == _mount_path || [m_HighlightedMountPath isEqualToString:_mount_path] )
        return;
    m_HighlightedMountPath = [_mount_path copy];
    [self updateButtonStates];
}

- (void)updateButtonStates
{
    const std::string highlighted = m_HighlightedMountPath ? m_HighlightedMountPath.fileSystemRepresentation : "";
    for( NSView *view in m_Stack.views )
        if( auto button = nc::objc_cast<NSButton>(view) ) {
            const auto index = static_cast<size_t>(button.tag);
            const bool on = index < m_MountPaths.size() && m_MountPaths[index] == highlighted;
            button.state = on ? NSControlStateValueOn : NSControlStateValueOff;
        }
}

- (void)onVolumeButtonClicked:(NSButton *)_sender
{
    // The button toggled itself on click - restore the state, the panel will report where it actually went.
    [self updateButtonStates];
    const auto index = static_cast<size_t>(_sender.tag);
    if( index >= m_MountPaths.size() || !self.onVolumeSelected )
        return;
    self.onVolumeSelected([NSString stringWithUTF8StdString:m_MountPaths[index]]);
}

@end

@implementation FilePanelsTabbedHolder {
    const nc::utility::ActionsShortcutsManager *m_ActionsShortcutsManager;
    NCPanelTabBarView *m_TabBar;
    NSTabView *m_TabView;
    NCPanelVolumesBar *m_VolumesBar;
    bool m_TabBarShown;
    bool m_VolumesBarShown;
}

- (id)initWithFrame:(NSRect)frameRect
    actionsShortcutsManager:(const nc::utility::ActionsShortcutsManager &)_actions_shortcuts_manager
              themesManager:(nc::ThemesManager &)_themes_manager
{
    self = [super initWithFrame:frameRect];
    if( self ) {
        m_ActionsShortcutsManager = &_actions_shortcuts_manager;
        self.translatesAutoresizingMaskIntoConstraints = false;

        m_TabBarShown = false;

        m_TabView = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
        m_TabView.translatesAutoresizingMaskIntoConstraints = false;
        m_TabView.tabViewType = NSNoTabsNoBorder;
        [m_TabView addConstraint:[NSLayoutConstraint constraintWithItem:m_TabView
                                                              attribute:NSLayoutAttributeWidth
                                                              relatedBy:NSLayoutRelationGreaterThanOrEqual
                                                                 toItem:nil
                                                              attribute:NSLayoutAttributeNotAnAttribute
                                                             multiplier:1.0
                                                               constant:50]];

        NSLayoutConstraint *c = [NSLayoutConstraint constraintWithItem:m_TabView
                                                             attribute:NSLayoutAttributeHeight
                                                             relatedBy:NSLayoutRelationGreaterThanOrEqual
                                                                toItem:nil
                                                             attribute:NSLayoutAttributeNotAnAttribute
                                                            multiplier:1.0
                                                              constant:50];
        c.priority = NSLayoutPriorityDefaultLow;
        [m_TabView addConstraint:c];
        [self addSubview:m_TabView];

        m_TabBar = [[NCPanelTabBarView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
        m_TabBar.translatesAutoresizingMaskIntoConstraints = NO;
        m_TabBar.tabView = m_TabView;
        m_TabBar.themeProvider = [[NCPanelTabBarThemeProviderImpl alloc] initWithThemesManager:_themes_manager];
        [m_TabBar addConstraint:[NSLayoutConstraint constraintWithItem:m_TabBar
                                                             attribute:NSLayoutAttributeWidth
                                                             relatedBy:NSLayoutRelationGreaterThanOrEqual
                                                                toItem:nil
                                                             attribute:NSLayoutAttributeNotAnAttribute
                                                            multiplier:1.0
                                                              constant:50]];
        c = [NSLayoutConstraint constraintWithItem:m_TabBar
                                         attribute:NSLayoutAttributeHeight
                                         relatedBy:NSLayoutRelationEqual
                                            toItem:nil
                                         attribute:NSLayoutAttributeNotAnAttribute
                                        multiplier:1.0
                                          constant:24.];
        c.priority = NSLayoutPriorityDefaultLow + 1;
        [m_TabBar addConstraint:c];
        m_TabView.delegate = m_TabBar;

        m_VolumesBarShown = false;
        m_VolumesBar = [[NCPanelVolumesBar alloc] initWithFrame:NSMakeRect(0, 0, 100, g_VolumesBarHeight)
                                                  themesManager:_themes_manager];

        [self doLayout];
    }
    return self;
}

- (BOOL)isOpaque
{
    return true;
}

// Stacks, from top to bottom: the volumes bar (if shown), the tab bar (if shown) and the panels themselves.
- (void)doLayout
{
    [self removeConstraints:self.constraints];
    NSMutableDictionary *views = [NSMutableDictionary dictionaryWithObject:m_TabView forKey:@"m_TabView"];
    NSMutableString *vertical = [NSMutableString stringWithString:@"V:|"];
    if( m_VolumesBarShown ) {
        views[@"m_VolumesBar"] = m_VolumesBar;
        [vertical appendString:@"-(==0)-[m_VolumesBar]"];
    }
    if( m_TabBarShown ) {
        views[@"m_TabBar"] = m_TabBar;
        [vertical appendString:@"-(==0)-[m_TabBar]"];
    }
    [vertical appendString:@"-(==0)-[m_TabView]-(==0)-|"];

    for( NSString *name in views )
        [self addConstraints:[NSLayoutConstraint
                                 constraintsWithVisualFormat:[NSString stringWithFormat:@"|-(0)-[%@]-(0)-|", name]
                                                     options:0
                                                     metrics:nil
                                                       views:views]];
    [self addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:vertical options:0 metrics:nil views:views]];
}

- (NCPanelVolumesBar *)volumesBar
{
    return m_VolumesBar;
}

- (bool)volumesBarShown
{
    return m_VolumesBarShown;
}

- (void)setVolumesBarShown:(bool)_shown
{
    if( m_VolumesBarShown == _shown )
        return;
    m_VolumesBarShown = _shown;
    if( _shown ) {
        [m_VolumesBar reloadVolumes];
        [self addSubview:m_VolumesBar];
    }
    else {
        [m_VolumesBar removeFromSuperview];
    }
    [self doLayout];
}

- (NCPanelTabBarView *)tabBar
{
    return m_TabBar;
}

- (NSTabView *)tabView
{
    return m_TabView;
}

- (void)addPanel:(PanelView *)_panel
{
    NSTabViewItem *item = [[NSTabViewItem alloc] initWithIdentifier:nil];
    item.view = _panel;
    item.initialFirstResponder = _panel;
    [m_TabView addTabViewItem:item];
}

- (PanelView *)current
{
    NSTabViewItem *it = m_TabView.selectedTabViewItem;
    if( !it )
        return nil;

    assert(nc::objc_cast<PanelView>(it.view));

    return static_cast<PanelView *>(it.view);
}

- (unsigned)tabsCount
{
    return static_cast<unsigned>(m_TabView.numberOfTabViewItems);
}

- (NSTabViewItem *)tabViewItemForController:(PanelController *)_controller
{
    PanelView *v = _controller.view;
    for( NSTabViewItem *it in m_TabView.tabViewItems )
        if( it.view == v )
            return it;
    return nil;
}

- (void)doShowTabBar
{
    if( !m_TabBarShown ) {
        [self addSubview:m_TabBar];
        m_TabBarShown = true;
        [self doLayout];
    }
}

- (void)doHideTabBar
{
    if( m_TabBarShown ) {
        [m_TabBar removeFromSuperview];
        m_TabBarShown = false;
        [self doLayout];
    }
}

- (bool)tabBarShown
{
    return m_TabBarShown;
}

- (void)setTabBarShown:(bool)tabBarShown
{
    if( m_TabBarShown == tabBarShown )
        return;
    if( m_TabBarShown && !tabBarShown )
        [self doHideTabBar];
    else if( !m_TabBarShown && tabBarShown )
        [self doShowTabBar];
}

- (BOOL)performKeyEquivalent:(NSEvent *)_event
{
    struct Tags {
        int prev = -1;
        int next = -1;
        int t1 = -1;
        int t2 = -1;
        int t3 = -1;
        int t4 = -1;
        int t5 = -1;
        int t6 = -1;
        int t7 = -1;
        int t8 = -1;
        int t9 = -1;
        int t10 = -1;
    };
    static const Tags tags = [&] {
        Tags t;
        t.prev = m_ActionsShortcutsManager->TagFromAction("panel.show_previous_tab").value();
        t.next = m_ActionsShortcutsManager->TagFromAction("panel.show_next_tab").value();
        t.t1 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_1").value();
        t.t2 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_2").value();
        t.t3 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_3").value();
        t.t4 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_4").value();
        t.t5 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_5").value();
        t.t6 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_6").value();
        t.t7 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_7").value();
        t.t8 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_8").value();
        t.t9 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_9").value();
        t.t10 = m_ActionsShortcutsManager->TagFromAction("panel.show_tab_no_10").value();
        return t;
    }();

    const auto resp_view = nc::objc_cast<NSView>(self.window.firstResponder);
    if( !resp_view || ![resp_view isDescendantOf:m_TabView] )
        return [super performKeyEquivalent:_event];

    const std::optional<int> event_action_tag = m_ActionsShortcutsManager->FirstOfActionTagsFromShortcut(
        {reinterpret_cast<const int *>(&tags), sizeof(tags) / sizeof(int)},
        nc::utility::ActionShortcut::EventData(_event));

    if( event_action_tag == tags.prev ) {
        [self selectPreviousFilePanelTab];
        return true;
    }
    if( event_action_tag == tags.next ) {
        [self selectNextFilePanelTab];
        return true;
    }
    if( event_action_tag == tags.t1 ) {
        [self selectTabAtIndex:0];
        return true;
    }
    if( event_action_tag == tags.t2 ) {
        [self selectTabAtIndex:1];
        return true;
    }
    if( event_action_tag == tags.t3 ) {
        [self selectTabAtIndex:2];
        return true;
    }
    if( event_action_tag == tags.t4 ) {
        [self selectTabAtIndex:3];
        return true;
    }
    if( event_action_tag == tags.t5 ) {
        [self selectTabAtIndex:4];
        return true;
    }
    if( event_action_tag == tags.t6 ) {
        [self selectTabAtIndex:5];
        return true;
    }
    if( event_action_tag == tags.t7 ) {
        [self selectTabAtIndex:6];
        return true;
    }
    if( event_action_tag == tags.t8 ) {
        [self selectTabAtIndex:7];
        return true;
    }
    if( event_action_tag == tags.t9 ) {
        [self selectTabAtIndex:8];
        return true;
    }
    if( event_action_tag == tags.t10 ) {
        [self selectTabAtIndex:9];
        return true;
    }

    return [super performKeyEquivalent:_event];
}

- (void)selectPreviousFilePanelTab
{
    unsigned long tabs = [m_TabBar numberOfTabViewItems];
    if( tabs == 1 )
        return;

    unsigned long now = [m_TabBar indexOfTabViewItem:m_TabBar.selectedTabViewItem];
    if( now == NSNotFound )
        return;

    unsigned long willbe = now >= 1 ? now - 1 : tabs - 1;
    [m_TabBar selectTabViewItem:m_TabBar.tabView.tabViewItems[willbe]];
}

- (void)selectNextFilePanelTab
{
    unsigned long tabs = [m_TabBar numberOfTabViewItems];
    if( tabs == 1 )
        return;

    unsigned long now = [m_TabBar indexOfTabViewItem:m_TabBar.selectedTabViewItem];
    if( now == NSNotFound )
        return;

    unsigned long willbe = now + 1 < tabs ? now + 1 : 0;
    [m_TabBar selectTabViewItem:m_TabBar.tabView.tabViewItems[willbe]];
}

- (int)selectedIndex
{
    auto it = m_TabView.selectedTabViewItem;
    if( !it )
        return -1;

    auto ind = [m_TabView indexOfTabViewItem:it];
    if( ind == NSNotFound )
        return -1;

    return static_cast<int>(ind);
}

- (void)selectTabAtIndex:(int)_index
{
    if( _index < 0 )
        return;

    const auto tabs = static_cast<int>([m_TabBar numberOfTabViewItems]);
    if( _index >= tabs )
        return;

    const auto now = static_cast<int>([m_TabBar indexOfTabViewItem:m_TabBar.selectedTabViewItem]);
    if( now == _index )
        return;

    [m_TabBar selectTabViewItem:m_TabBar.tabView.tabViewItems[_index]];
}

@end
