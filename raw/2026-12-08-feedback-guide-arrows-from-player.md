Owner, 2026-12-08 (chat with Claude Code), three messages about the tutorial's arrows:

1. With a screenshot of the chevrons on the ground between the spawn and the bridge:

arrows should be going always from player and not backwards...

(Claude read this as the direction the chevrons scroll and reversed it.)

2. With a screenshot of the chevrons on the ground beside the player, after that change:

Arrows still just moving on ground... I was talking about smth like this https://note.com/robloxken/n/n4a9a11450651?hl=en

The linked article (note.com, robloxken, read in its English machine translation on 2026-12-08) describes a tutorial guidance line: a Beam with a scrolling arrow texture whose one end is the `RootAttachment` of the player's `HumanoidRootPart` and whose other end is an Attachment in a target part, so the line starts at the player, follows them, and says "go here". It notes that a negative `TextureSpeed`, or swapping the attachments, turns the arrows round, and that the beam is destroyed when the step is done.
