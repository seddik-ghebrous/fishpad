# Fishpad - Advanced Fishing Addon for WoW

Version 2.0.0 - Now with Keybind Casting!

## Features

✨ **Keybind-Based Fishing** - Set a keybind that casts fishing AND interacts with the bobber
📊 **Session Tracking** - Track catches, gold value, and session duration
🎯 **Achievement Tracking** - Monitor fishing-related achievements
⭐ **Reputation Tracking** - Track fishing reputations by zone
🐟 **Cycle Fish Alerts** - Get notified when time-based fish are available
💰 **AH Price Integration** - Shows auction house prices (TSM/Auctionator support)
🎣 **Auto Lure Application** - Automatically apply fishing lures
🔊 **Enhanced Sounds** - Louder fishing sounds for easy detection

## Installation

1. Extract the `Fishpad` folder to your `World of Warcraft\_retail_\Interface\AddOns\` directory
2. Make sure you have the Ace3 libraries in the `Libs` folder (or install separately)
3. Restart WoW or reload UI with `/reload`

## Setting Up Your Keybind

**This is the most important step!**

1. Press `ESC` to open the Game Menu
2. Click on **Keybindings**
3. Scroll down to find the **FISHPAD** section
4. Click on **Cast and Interact** and press your desired key (I recommend `F` or a mouse button)
5. Click **Okay**

Now when you press your keybind:
- If you're not fishing → It casts your fishing line
- If you're already fishing → It interacts with the bobber to loot

## Usage

### Commands
- `/fp` or `/fishpad` - Open settings
- `/fp show` - Show the main window
- `/fp hide` - Hide the main window
- `/fp reset` - Reset current fishing session

### How to Fish

1. **Equip a fishing pole** (or have high enough fishing skill to fish without one)
2. **Press your keybind** to cast
3. **Wait for the bobber to splash**
4. **Press your keybind again** to loot

The addon will:
- Track everything you catch
- Calculate total gold value
- Show your fishing skill
- Display session duration
- Track achievements and reputations

### Main Window

The side window shows:
- **Fishing Skill** - Your current fishing skill level
- **Zone** - Where you're fishing
- **Session Time** - How long you've been fishing
- **Total Value** - Gold value of all catches
- **Catches List** - All items caught with quantities

### Minimap Button

- **Left-click** - Toggle main window
- **Right-click** - Open settings
- **Drag** - Move button around minimap (when unlocked in settings)

## Settings

Access settings via `/fp config` or right-click the minimap button.

### General Settings
- Enable/disable the addon
- Session timeout duration
- Reset session

### Sound Settings
- Enhanced sounds (louder bobber splash and reel sounds)
- Adjust volume multipliers
- Test sounds

### Lure Settings
- Prompt for lure application
- Auto-apply best lure
- Auto-apply giant bobber

### Window Settings
- Show/hide main window
- Lock window position
- Reset window position
- Minimap button settings

## Keybind Tips

**Recommended Keybinds:**
- `F` key - Easy to reach, not used by default
- `Mouse Button 4 or 5` - Side mouse buttons
- `` ` `` (backtick) - Near 1 key
- `X` - Default sit key, but you won't need it while fishing

**Advanced Tips:**
- You can set TWO keybinds for the same action
- Works great with gaming mouse macros
- Controller support via ConsolePort addon

## Troubleshooting

### Keybind Not Working?
1. Make sure you've set the keybind in WoW's Keybindings menu
2. Check that the key isn't already bound to something else
3. Try `/reload` to reload the UI

### Not Tracking Catches?
- The addon only tracks items when you successfully loot them
- Make sure auto-loot is enabled or manually loot each catch

### Window Not Showing?
- Type `/fp show` to display it
- Check if it's off-screen: `/fp reset` will reset position

### Bobber Icon Issue?
- If you use nameplate addons, they may hide the bobber icon
- Enable "Disable icon above bobber" in settings

## Compatibility

- **WoW Version:** The War Within (11.0.2)
- **Classic Support:** Partially (keybind range is limited due to game restrictions)
- **Required:** Ace3 libraries
- **Optional:** TSM (for AH prices), Auctionator (for AH prices)

## Known Limitations

### Classic Era/MoP Limitations
- Soft targeting range is limited on classic
- Keybind fishing may not work at max range
- Cycle fish database may need updates for classic fish

### Combat
- Keybinds are disabled during combat (Blizzard restriction)
- Any pending actions will resume after combat ends

## Credits

Inspired by **BetterFishing** addon for the keybind system implementation.

Built with ❤️ for the fishing community!

## Support

Having issues? Here's what to check:

1. **Make sure you set up your keybind!** (most common issue)
2. Ensure Ace3 libraries are installed
3. Check for addon conflicts
4. Try `/reload` to restart the UI
5. Check for error messages in BugSack or similar addon

## Changelog

### Version 2.0.0
- 🎉 **NEW: Keybind-based casting!** (replaces double-click system)
- Press one key to cast AND loot
- Better integration with WoW's keybinding system
- Improved performance and reliability
- Enhanced sound system
- Better CVar management

### Version 1.0.0
- Initial release
- Double-click fishing
- Session tracking
- Achievement/reputation tracking
- Cycle fish alerts

---

**Happy Fishing!** 🎣
