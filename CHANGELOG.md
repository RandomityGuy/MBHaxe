# 1.4.3
This release brings the following improvements:
- Added support for the original game's navigation UI style, can be changed in the Misc Options menu.
- Improved the Custom Level Select to show level icon and description, and add sorting.
- Improved the game's graphics to resemble the original more accurately.
- Added true full-screen support for notched displays for android.
- Fixed some stability and connectivity issues with Multiplayer.
- Fixed timing of moving platforms for Marbleland sourced levels.
- Fixed certain types of triggers having an incorrect bounding box.
- Fixed issues with selection persistance on the Custom Level Select.

# 1.4.2
This release fixes the following issues:
- Increased the effectiveness of blast on the soccer ball.
- Fixed loss of marble control in multiplayer after playing for a certain amount of time.
- Fixed teams assigned to players randomly shuffling after a player joins or leaves.
- Fixed name tags of other players not showing up, again.
- Fixed game not handling unknown platforms correctly.

# 1.4.1
This release fixes the following issue:
- Fixed name tags of players not rendering.

# 1.4.0
This update brings out an all new Soccer game mode available in multiplayer!
It also brings out the following changes:
- Added Soccer multiplayer game mode along with its original and inspired maps to go with it.
- Added Team Gem Hunt game mode.
- Added custom shader material support for custom levels.
- Added 8-way controller input style. Available in Misc Options menu.
- Added controller Dead Zone settings in Input & Sounds options.
- Added radar indicator to identify the King marble in King game mode.
- Added way to completely disable camera movement while holding down a button, set Button-Camera Factor to 0.
- Added support for invisible surfaces.
- Various Marbleland compatibility improvements.
- Fixed a regression in Multiplayer where prolonged connection would cause high ping.
- Fixed a bug where player name tags were not visible from a distance.
- Fixed trapdoor sounds and custom reset times not working.
- Fixed shapes from Marbleland custom level being offset/rotated.

# 1.3.2
This update brings the following regression fix:
- Fixed a critical regression where the marble didn't move as fast.

# 1.3.1
This update brings the following improvements and bugfixes:
- Improved the movement smoothing of marbles in multiplayer.
- Implemented PowerUp pickup sounds when other players collect them in multiplayer.
- Minor performance improvements.
- Increased Chat message text duration.
- Fixed a critical performance issue when any one of the players are spectating.
- Fixed glass being rotated incorrectly in some custom levels.
- Fixed Chat and Competitive Mode timer being positioned incorrectly at some resolutions.
- Fixed various issues with chat focus.
- Fixed not being able to rewind properly during gravity changes.
- Fixed ice restitution being incorrect.

# 1.3.0
This update fixes a ton of bugs and adds more gameplay to Multiplayer!
- New multiplayer game modes: Competitive Gem Hunt and King.
- Added Spectator Mode for Multiplayer.
- Implemented support for Moving Platforms and Trapdoors in Multiplayer.
- The collision system is now identical to that of the original game, making the physics significantly more accurate.
- Added Console Cheats.
- Properly implemented Marble Trail and Bounce particles to look as close as the original game as possible.
- Optimized performance some more.
- Added proper TURN server support so that you can join multiplayer servers even if your network doesn't allow you to.
- Fixed camera sometimes going through shapes and interiors.
- Fixed lag caused when completing a level.
- Fixed various bugs with joining a multiplayer match while one is ongoing.
- Fixed not being able to join multiplayer match in some cases.
- Fixed certain powerup effects not showing in multiplayer.

# 1.2.5
Finally, the ability to play Marbleland custom levels has arrived, check it out in the Singleplayer Custom Levels menu!
This update brings the following changes:
- Added support for Marbleland custom levels in Singleplayer Custom Levels menu. Only those which are marked for "Ultra" are supported.
- Fixed a bug where player names were not escaped properly in places.
- Fixed black screen on exiting replays.
- Fixed exiting replays opening wrong menus.
- Added momentum based scrolling on touch devices for menus.
- Improve camera sensitivity on touch devices.

Lastly, with this update, you can now play this game on the Xbox console via the Xbox Dev Mode! 
Just enable Developer Mode on your Xbox, install the game as a Universal Windows Platform (UWP) app, and you're good to go!

# 1.2.4
This update brings the following changes:
- Added Import and Export Progress to Options menu to transfer game progress between devices.
- Fixed a critical bug causing the game to leak memory.

# 1.2.3
This update brings the following changes:
- Balanced out the Rating curves for a lot of levels.
- Added a Rating column to the Leaderboards.
- Added Global Player Leaderboards.
- Added a new option to emulate modded controller inputs for Controller users.
- Added a new menu to modify the controller bindings.
- Added support for controllers for list navigation.
- Tweaked the controller camera sensitivity.
- Fixed a friction material having incorrect values.
- Fixed a bug with the timer when playing a replay.
- Fixed a bug with the server list showing an incorrect number of players.

# 1.2.2
This update brings the following changes:
- Added Leaderboards for Gem Hunt levels.
- Added an option to change the quick respawn key when out of bounds.
- Changed Replay Center's UI a bit.
- Fixed buggy collisions with Trapdoors.
- Fixed a bug where you'd get stuck after restarting a certain number of times in Singleplayer Gem Hunt.

# 1.2.1
This update brings the following bugfixes:
- Fixed a crash when the marble goes out of bounds.
- Fixed vsync being a little laggy.
- Fixed scores not being sent in certain cases.

# 1.2.0
It's the fabled Leaderboards update!
Leaderboards have been implemented for all the levels with automatic replay uploading for official levels as well as watching top replays. Additionally, segregation has been made to allow switching between rewind and non-rewind scores on the leaderboards.

Changes:
- Added a few more custom levels in the Multiplayer custom level list as well as bouncy floor support which some customs needed.
- Added custom friction support as well as custom marble attributes. Now levels can modify the marble's physics parameters to their liking.
- Fixed Superspeed powerup sometimes throwing you in the wrong direction in Multiplayer.
- Fixed the marble being wonky at times in replays.
- Fixed certain maps not being rendered correctly.
- 
# 1.1.3
This update brings the following changes:
- Added IOS support for the Web version of the game.
- Added Dynamic Joystick for Touch Controls.
- Improved server list with status.
- Improved marble smoothing in Multiplayer.
- Increase chat character limit.
- Now you will be prompted to set display name if the name is not valid.
- Fixed marbles glitching out in Marble Picker.
- Fixed server crash caused when players try to join a game more than 8 times.
- Fixed trapdoor not having correct duration.
- Minor performance improvement.

# 1.1.2
This update fixes the following critical issue:
- Fixed persistent jitter when you are not the host in Multiplayer.

# 1.1.1
This update brings the following changes:
- Implemented Chat: Non-Mobile only for now, press T to bring up chat in Multiplayer.
- Added a new Touch Options Page.
  - Configure visibility of On-Screen Controls
  - Configure behavior of buttons acting as camera joystick by altering Button Camera Factor
  - Configure your camera sensitivity and swipe extent.
- Improved Controller support for Android.
- Improved Touch Camera sensitivity a bit.
- Tried to improve network latency.
- Fixed minor UI bugs.
- Fixed Super Speed throwing you in the wrong direction.
- Fixed Out of Bounds ceiling.
- Fixed Blast force of Mega Marble.

# 1.1.0
After all these years, Marble Blast Online is finally back!
Implemented as the Multiplayer update to Marble Blast Ultra Haxe Port.
Multiplayer is *fully* cross platform allowing you to join and host matches across all the following platforms: Windows, Mac, Web, Android.

Changelog:
- Added Cross Platform Multiplayer
	- Server Browser, Join and Hosting, Invite Code support.
	- Multiplayer Customs Browser
	- Related Multiplayer Achievements are added.
- Optimized the game to run at much higher frame rates.
- Matched marble shadow to match with MBU.
- Fixed a bug regarding marble rotations when the game is playing at low fps.
- Fixed a minor shader bug with tiles.

# 1.0.2
This update fixes the following bugs.
- Optimized rewind to use memory better.
- Fixed a handful of memory leaks.
- Match with MBG Collision code.

# 1.0.1
This update fixes the following bugs:
- Updated the skyboxes for specific levels.
- Fixed a softlock caused by exiting a level to main menu while recording.
- Fixed achievement popup at wrong times.
- Fixed camera orientation bug when changing gravity.
- Fixed moving platform timings.
- Fixed some UI issues for higher resolutions.
- Fixed a softlock caused by running out of time while OOB in Gem Hunt.

# 1.0.0
Initial Release of Marble Blast Ultra Haxe Port.  
Differences from OpenMBU/MBU Xbox:
- No Multiplayer support, for the forseeable future.
- No leaderboards support yet, not until OpenMBU gets leaderboards.
- Replay recording and watching support, even for Gem Hunt.
- Rewind TAS support.
- Minor shader differences.
- Options may differ slightly.
Please report any bugs.