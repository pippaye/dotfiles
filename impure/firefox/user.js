// Firefox profile preferences (macOS / NixOS / Linux)
// Supports conditional blocks processed by deploy.sh:
//   // @if <tag...>   (tags: darwin, linux, nixos)
//   // @else
//   // @endif

// Allow auto-enabling extensions sideloaded into this profile's extensions/ dir
user_pref("extensions.autoDisableScopes", 0);

// Startup & homepage
user_pref("browser.startup.homepage", "https://inftab.com/");
user_pref("browser.startup.page", 1);
user_pref("browser.shell.checkDefaultBrowser", false);

// Tabs & links
user_pref("browser.link.open_newwindow", 1);
user_pref("sidebar.revamp", true);
user_pref("sidebar.verticalTabs", true);

// Privacy & telemetry
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("toolkit.telemetry.enabled", false);
user_pref("toolkit.telemetry.unified", false);
user_pref("extensions.pocket.enabled", false);

// Autofill
user_pref("extensions.formautofill.addresses.enabled", false);
user_pref("extensions.formautofill.creditCards.enabled", false);

// @if linux
// Hardware video acceleration (VA-API)
// https://wiki.archlinux.org/title/firefox#Hardware_video_acceleration
user_pref("media.ffmpeg.vaapi.enabled", true);
user_pref("media.hardware-video-decoding.enabled", true);
user_pref("media.hardware-video-decoding.force-enabled", true);
// @endif

// @if darwin
// macOS-specific overrides can be added here
// @endif
