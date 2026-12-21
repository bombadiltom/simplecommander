// Copyright (C) 2013-2025 Michael Kazakov. Subject to GNU General Public License version 3.
#include "PreferencesWindowGeneralTab.h"
#include "../Core/SandboxManager.h"
#include "../Bootstrap/AppDelegate.h"
#include <Base/dispatch_cpp.h>
#include <Base/debug.h>

using namespace std::literals;

@interface PreferencesWindowGeneralTab ()

@property(nonatomic) IBOutlet NSButton *FSAccessResetButton;
@property(nonatomic) IBOutlet NSTextField *FSAccessLabel;

@end

@implementation PreferencesWindowGeneralTab
@synthesize FSAccessResetButton;
@synthesize FSAccessLabel;

- (void)loadView
{
    [super loadView];
    if( !nc::base::AmISandboxed() ) {
        self.FSAccessResetButton.enabled = false;
        [self addAdminModeOption];
    }
    [self.view layoutSubtreeIfNeeded];
}

// SimpleCommander: "Admin Mode: [x] Turn on at startup" row below the existing ones, bound to the config directly.
- (void)addAdminModeOption
{
    NSView *const view = self.view;

    NSTextField *const label = [NSTextField
        labelWithString:NSLocalizedStringFromTable(@"Admin Mode:", @"Preferences", "Label of the admin mode option")];
    label.alignment = NSTextAlignmentRight;
    label.translatesAutoresizingMaskIntoConstraints = false;
    [view addSubview:label];

    NSButton *const checkbox = [NSButton
        checkboxWithTitle:NSLocalizedStringFromTable(@"Turn on at startup (confirm with Touch ID or password)",
                                                     @"Preferences",
                                                     "Checkbox for turning on admin mode when the app starts")
                   target:nil
                   action:nil];
    checkbox.translatesAutoresizingMaskIntoConstraints = false;
    [checkbox bind:NSValueBinding toObject:NSApp withKeyPath:@"delegate.config.general.startInAdminMode" options:nil];
    [view addSubview:checkbox];

    [NSLayoutConstraint activateConstraints:@[
        [checkbox.leadingAnchor constraintEqualToAnchor:self.FSAccessResetButton.leadingAnchor],
        [checkbox.topAnchor constraintEqualToAnchor:self.FSAccessResetButton.bottomAnchor constant:16.],
        [checkbox.trailingAnchor constraintLessThanOrEqualToAnchor:view.trailingAnchor constant:-20.],
        [label.trailingAnchor constraintEqualToAnchor:self.FSAccessLabel.trailingAnchor],
        [label.firstBaselineAnchor constraintEqualToAnchor:checkbox.firstBaselineAnchor],
    ]];

    // The preferences window sizes itself to the tab's view, so make room for the new row.
    [view setFrameSize:NSMakeSize(view.frame.size.width, view.frame.size.height + 34.)];
}

- (NSString *)identifier
{
    return NSStringFromClass(self.class);
}

- (NSImage *)toolbarItemImage
{
    return [NSImage imageNamed:@"preferences.toolbar.general"];
}

- (NSString *)toolbarItemLabel
{
    return NSLocalizedStringFromTable(@"General", @"Preferences", "General preferences tab title");
}

- (IBAction)ResetToDefaults:(id) [[maybe_unused]] _sender
{
    [NCAppDelegate.me askToResetDefaults];
}

- (IBAction)OnFSAccessReset:(id) [[maybe_unused]] _sender
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText =
        NSLocalizedStringFromTable(@"Are you sure you want to reset granted filesystem access?",
                                   @"Preferences",
                                   "Message text asking if user really wants to reset current file system access");
    alert.informativeText = NSLocalizedStringFromTable(
        @"This will cause Nimble Commander to ask you for access when necessary.",
        @"Preferences",
        "Informative text saying that Nimble Commander will ask for filesystem access when need "
        "it");
    [alert addButtonWithTitle:NSLocalizedString(@"OK", "")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", "")];
    [[alert.buttons objectAtIndex:0] setKeyEquivalent:@""];
    if( [alert runModal] == NSAlertFirstButtonReturn )
        SandboxManager::Instance().ResetBookmarks();
}

@end
