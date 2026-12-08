Owner, 2026-12-08 (chat with Claude Code):

Now check our first mission, make sure it's not connected to the lobby, we should be teleported to the mission's map via portal. Generate nice loading screen wallpaper and show progress bar line while teleporting then do a nice cinematic cut scene once we appear on mission 1.
Make sure mission makes sense and enemies not just respawns forever... we should need to reach some goal there and then get mission completed view and loading screen back to lobby. Also generate nice wallpaper for lobby loading screen.

Claude found that Mission 1 is in the same place as the lobby, behind the gate's wall, that the experience has one place, and that teleports cannot run in a Studio playtest. It asked two questions; the owner's answers:

- How to separate the mission: "Staged real split (Recommended)": build the loading screens, cutscene, goal and completion now so the whole trip works in Studio by moving the player inside the place; the same code does a real teleport to a solo mission server once the owner adds a "Mission 1" place to the experience (a published copy of this place), and the owner tests the real teleport in the Roblox client. Not chosen: "Same place for now" (no teleport code yet), "Full split right away" (two places now, each with only its own map).
- What happens when the player dies in the mission: "Respawn at mission start (Recommended)": back at the trail head with progress kept, defeated enemies stay defeated, the Guardian heals to full. Not chosen: "Mission failed" (back to the lobby, the next run from scratch), "Checkpoints" (three along the trail).
