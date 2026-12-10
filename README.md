[![Discord](https://img.shields.io/discord/1162274244487561216?style=for-the-badge&logo=discord&label=Discord)](https://repoocreforged.dev/discord) [![GitHub Repo stars](https://img.shields.io/github/stars/repooc/ElvUI_NamePlateBuddy?style=for-the-badge&logo=github)](https://github.com/Repooc/ElvUI_NamePlateBuddy)

# NamePlate Buddy *(ElvUI Plugin)*

[![CurseForge Game Versions](https://img.shields.io/curseforge/game-versions/1527058?style=for-the-badge&logo=curseforge)](https://curseforge.com/wow/addons/nameplate-buddy-elvui-plugin) [![Version (CF)](https://img.shields.io/curseforge/v/1527058?style=for-the-badge&logo=curseforge)](https://curseforge.com/wow/addons/nameplate-buddy-elvui-plugin) [![GitHub tag (with filter)](https://img.shields.io/github/v/tag/Repooc/ElvUI_NamePlateBuddy?logo=github&label=Version&style=for-the-badge)](https://github.com/Repooc/ElvUI_NamePlateBuddy/tags)

[![GitHub Sponsors](https://img.shields.io/github/sponsors/Repooc?style=for-the-badge&logo=github)](https://github.com/sponsors/Repooc) [![Patreon](https://img.shields.io/endpoint.svg?url=https%3A%2F%2Fshieldsio-patreon.vercel.app%2Fapi%3Fusername%3Drepoocreforged%26type%3Dpatrons&style=for-the-badge)](https://patreon.com/repoocreforged) [![ko-fi](https://img.shields.io/badge/_-KO--FI-red?style=for-the-badge&logo=ko-fi&logoColor=white)](https://ko-fi.com/repoocreforged) 

Customize ElvUI's nameplates with colored target arrow borders, important cast highlights, and a different health texture for your focus.

## Features

- **Target-arrow borders:** Add borders to supported ElvUI target arrows. Choose a custom color, your class color, or a health gradient with adjustable colors and breakpoints.
- **Important-cast highlights:** Add a border and optional glow to nameplate casts Blizzard marks as important. Customize the border's color and thickness, plus the glow's style, color, and animation settings. Pixel Glow supports adjustable segment length for short moving dashes; Pulsing Border fades the border in and out without stretched button artwork. Available on clients that provide spell-importance information.
- **Focus health texture:** Give your focus nameplate a different health-bar texture. Choose from SharedMedia textures, including the bundled **Trenchy Focus** texture. The previous texture returns when focus changes or the feature is disabled.

Each feature can be enabled and configured separately in your ElvUI profile.

## Getting started

**Requires ElvUI 16.04 or newer, with ElvUI nameplates enabled.**

Install NamePlate Buddy with your addon manager, or place the `ElvUI_NamePlateBuddy` folder in your WoW client's `Interface/AddOns` folder. Enable the addon, then open ElvUI options with `/ec`.

Go to **Repooc Reforged Plugins > NamePlate Buddy**:

- **Target Indicator Border:** Configure arrow-border colors and health breakpoints. Use **Open ElvUI Target Settings** to choose the arrow shape, indicator style, scale, and spacing.
- **Cast Bar:** Configure important-cast borders and glows. A message explains when this feature is unavailable on your WoW client.
- **Focus Health Texture:** Enable the focus effect and choose its texture.
- **Help:** Find support links and credits.

With target-arrow borders enabled, ElvUI's arrow picker shows shapes with matching border artwork. If a saved arrow has no matching border, a supported fallback is displayed; disabling borders restores your saved choice.

Health coloring takes priority over class coloring. Unchecked health colors use your class color, or your custom border color when class coloring is off.

**Appearance Preview** opens a movable sample window docked to the right of ElvUI options, showing target arrows, a side-by-side comparison of normal and focus textures, and important-cast highlights. Adjust sample health to check your arrow-border gradient while changing settings, or enable **Animate Health** for an automatic sweep. Dragging the health slider stops the sweep. Drag the preview to detach it; Shift-Click its close button to dock it again. Closing ElvUI options also hides the preview. Sample bars use a fixed size; arrows follow ElvUI's Arrow Scale setting. Important-cast highlights require a supported client.

Each feature has a **Reset to Defaults** button with confirmation. It restores only that feature in your current profile, leaving other plugin and ElvUI settings unchanged.

## WoW versions

NamePlate Buddy targets the WoW clients supported by ElvUI, including Wrath Titan Reforged. Features vary by client and by the information WoW allows addons to use. Blizzard's health curves allow your configured gradient to display even when health values are restricted. Class or custom border colors provide a fallback if health coloring is unavailable. Focus styling applies when the focus can be identified.

## Need help?

Visit the [Repooc Reforged Discord](https://repoocreforged.dev/discord) or [report an issue on GitHub](https://github.com/Repooc/ElvUI_NamePlateBuddy/issues). Include your WoW client/version, ElvUI and NamePlate Buddy versions, and any error message.

Feedback and feature suggestions are welcome. Support development through the links above if you'd like to help keep the addon going.
