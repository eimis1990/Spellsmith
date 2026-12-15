# Owner feedback, 2026-12-15: an endless single-player tower, co-op maps in three difficulties, a gear screen

Received in chat on the Mac over one conversation, after Claude's review of the game against a study of 2026's most played Roblox games and a video on why players leave in the first three minutes. The owner's messages are below unchanged, in order. Lines in square brackets are notes, not the owner's words. The pictures sent with them are not kept: they are screenshots of other Roblox games and generated concept pictures, and one view of the lobby that shows the licensed map pack's pieces.

## 0. Before the redesign: the study, the video and the review

[The conversation began with a request for a study of the market. Claude answered with a cited report and five ideas for new games.]

I need you to check most popular and most earning Roblox games of 2026 and give me short summary of why do you think they're so popular and successful and what is their game loops and then try to predict next viral game or it's game loop and give me 5 suggestions.
We also need to follow some rules from this video : https://www.youtube.com/watch?v=8px0Q9J9v-4
It talks about players experience from the very first second, so I think your suggested games should follow suggestions from this video.

[Claude could not read the video's spoken text, so the owner pasted its transcript. The transcript is the video author's text and is not kept here; the video is "Why Players Leave Your Roblox Game in the First 3 Minutes" by Nic devs, at the address above.]

THIS IS TRANSCRIPT OF THAT VIDEO, see if that changes anything.

[Then, with the game's folder added to the session:]

Before we continue with suggested games, please review my Spellsmith game which is opened in Roblox Studio at the moment. Also adding its folder. We have wiki with the game information, decisions etc. So now after you investigation and research what do you think about our game, does it have potential is it missing something (like maybe more roles instead of just grinding as wizard or more missions, or different types of maps like for a co-op gameplay too or smth else).

[The Mac's copy of the repo was then four days behind the place. Asked to pull, GitHub had nothing newer yet:]

Please pull the wiki from here https://github.com/eimis1990/Spellsmith maybe it will give more information

Not now, ok let's skip it for now. Yo usee what we have in studio, that's the latest stage of our game.

## 1. The redesign

[With five pictures: a simple walled lane from another game with the banner "Steal an egg from the nest"; two views of another game's translucent stage gate, "Dungeon / Stage 2 / Defeat the enemy", red; the owner's own top-down sketch of the endless map, a chain of four octagonal arenas joined by narrow necks between brown side walls; and the lobby seen from above: the spawn star, the bridge over the river, both markets and the mission gate north of it, the training grounds to the west, the Cape Hall to the east, an orange tree south-east of the spawn.]

Ok, good insights! Let's work on this game instead of quick spike ones.
Let's re-think and re-do some things here! I will tell my ideas you evaluate and let's see is it worth or not.

* Instead of missions with each having hand built map those would be for co-op, we would have 5 maps (for a first launch) with 3 difficulties levels (Easy, Medium and Hard, just maybe we need better names more related with magic or smth) which would be dynamic depending on how many players comes to a map, 2 players minimum and let's say 5 is max. So difficulty would be one aspect and then players count another so more enemies, enemies are stronger, enemies has more HP, maybe introduces more attack patterns so same enemies might start attacking in different ways etc.
* For a single player we do a infinite map smth like steal an egg, just with a bit of twist, like we have those walls on sides too but each stage is more like rounded arena, player comes through the holographic walls (green when player have that stage unlocked and red when it's locked (see second and third image from other game)) and the map layout would be like last image, I made top down layout how I imagine, so we come into a stage 1 and have some enemies there, then going to second and have more enemies there and they would get stronger of course etc etc. we could have like a boss stages where each 10 stages we get one boss fight (which also have some supporting minions). So from our missions we already have 3 bosses I would create 7 more and we would have bosses for 100 stages for now. Stages should be quite clean we don't need any specific objects it can have some but mainly clean like in first image.


So in this case we could spawn player with first wand in hand and first fireball spell selected and show arrows to go to stage 1 there we would have some green slimes and maybe couple those ice enemies from mission one, it should be quite easy win for player and right away level 1 or even 2 reached with nice sound effect and visual presentation (not in middle of screen of course to not disturb the player if he still fights, progress line view would be perfect I think). So this endless map would start where our gates are at the moment, in front of a player once he is spawn. We could extend a back side of a player spawn point (next to that orange tree it could go back more and have our both markets and missions gate, just call it co-op missions or smth like that. Leader boards also somewhere there, so basically infinite map starts a bit after our river and small bridge so after bridge we don't need there wooden paths to sides and anything else it should be clean and show the stage 1 where the gate stand now.

## 2. Private enemies, and a gear view

[After Claude's evaluation, which proposed among other things: no hard two-player minimum for co-op; the names Apprentice, Adept and Archmage; 30 stages at launch with the three existing bosses, repeating stronger after that; a rune for clearing Stage 1; power that keeps growing. With two pictures of equipment panels from other games.]

I agree with your suggestions. But we need to think about single player endless map. Is it possible to let player run through the same stages but each player sees only its enemies and its spells, so for me playing I would see other players just running around if they're in same stage or it's impossible? We also don't need 60 players we can lessen the max count to 20 if that helps.
Runes is nice idea, maybe we could introduce a player gear view, where player sees what it has equipped and can use runes or smth to increase stats of items player has.

## 3. The gear slots

[With a generated concept picture, "CHARACTER EQUIPMENT": the avatar between two columns of slots: Head, Cape, Wings, Robe, Boots on the left; Staff (main), Wand (offhand), Grimoire, Amulet, Ring on the right; a Bonuses panel.]

Check the image, I think we should have these items, but for now just show those as coming soon (just write "Coming") so we would have Cape, staff and wand at the moment.

## 4. The weapon slots, and an upgrade screen for reference

[Asked whether the staff and the wand are worn together as in the picture, or stay as today: one in hand and one carried to swap to. With a generated concept picture, "RUNE FORGE": equipped items with "+3", an item over a magic circle with three sockets, a panel "+3 → +4" with before and after numbers, materials, "Success Rate: 85%", "UPGRADE · 350 COINS", a row of owned runes.]

Keep today's rule.
Also check this image of runes and upgrading gear, for reference or inspiration.

## 5. The order, the tower as played back, and how to build it

[Asked whether to design and build three projects one at a time, the tower first, then the gear screen, then co-op:]

Yes!

[Shown the tower, the first minute and the lobby move played back, with Claude's additions (replaying a stage, falling, a jump stone, themes, a third leaderboard, removing the forced tutorial steps):]

Nothing missing, lay out how to build it

[Shown two ways to build private enemies: A, keep the server's enemies and give each an owner, hidden for everyone else; B, numbers on the server and models on each player's device:]

A: tag and hide

[Asked how the other PC's work reaches the Mac, and how the Stage 1 rune is offered:]

I've just commited all the work from other pc, please now continue

## 6. The approval, and where the work continues

[Shown the tower's design, with the note that it lifts the join screen's 5-second minimum the owner had asked for on 2026-12-12, and with Claude's calls listed (three floating runes for Stage 1, a starting purse of 0, a portal that refuses nobody, players not colliding on lobby servers, the lobby's music in the tower, a rebirth keeping tower progress):]

Approve it

[Told that a build plan was being drafted and that the first build step needs the place open in Studio on the Mac:]

Please write a plan all we talked about and all we decided but don't start building here, let's commit everything with wiki, so I could continue on other pc instead. Just don't forget anything we agreed on all should be in wiki and in this plan
