// Copyright (C) 2021 Michael Kazakov. Subject to GNU General Public License version 3.
#pragma once

#ifdef __OBJC__
#include <Cocoa/Cocoa.h>
#endif

#include <string>

namespace nc::routedio {

#ifdef __OBJC__
NSBundle *Bundle() noexcept;

#undef NSLocalizedString
NSString *NSLocalizedString(NSString *_key, const char *_comment) noexcept;

#endif

std::string MessageAuthAsAdmin() noexcept;
std::string MessageInstallHelperApp() noexcept;

enum class DeviceOwnerAuthResult {
    Success,
    Failed,     // the user cancelled or failed to authenticate
    Unavailable // LocalAuthentication can't be used on this machine, use another way to authenticate
};

// Asks the user to confirm who they are with Touch ID / Apple Watch, falling back to the account password.
// Blocks the calling thread until the user responds.
DeviceOwnerAuthResult AuthenticateDeviceOwner() noexcept;

} // namespace nc::routedio
