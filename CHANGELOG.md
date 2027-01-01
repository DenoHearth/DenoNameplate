# Changelog

## v1.13.0 — 2027-01-02
- Bestial Wrath on your pet: a glowing icon with the seconds left shows beside your pet's health bar while it is active, yellow for the last 3 seconds. Option "Show Bestial Wrath On My Pet" (on)

## v1.12.2 — 2026-12-23
- Pet frame: the XP bar hides while your pet is the same level as you, and comes back when you level past it

## v1.12.1 — 2026-12-22
- The low health glow around your pet's bar is now the game's own moving ability glow in red, instead of a fading red band
- Mend Pet glows red on your action bars at the same moment. Option "Glow Mend Pet When My Pet Is Low" (on)
- Choose the colour of both glows: "My Pet Glow Color" and "Mend Pet Glow Color" (red by default). The glow shows while you choose

## v1.12.0 — 2026-12-20
- Your own pet's health bar glows red and pulses while its health is under 40%. Option "Glow When My Pet Is Low" (on) and the "My Pet Low Health Percent" slider (5-95) to pick the percent

## v1.11.1 — 2026-12-20
- Fixed "DenoNameplate was blocked from calling Frame:Show()" in combat: the pet frame's happiness face can show and hide itself again while you fight
- Pet frame: a small XP bar under your pet's focus bar, same size. Hidden when the pet has no XP to earn

## v1.11.0 — 2026-12-18
- Enemy NamePlates show your threat % at the right end of the bar, in the game's threat colour: green while low, turning yellow as it climbs, yellow close to pulling, orange it attacks you but someone is close behind, red it attacks you firmly. Same number as the game's tooltip. Option "Show Threat Percent" (on)

## v1.10.0 — 2026-12-18
- Your own pet's health bar is teal, so it no longer looks like other players' pets when Show All Pets is on. Option "Color My Pet" (on) and "My Pet's Color" to pick another colour
- Other friendly players' pets are faded (60%) and smaller (85%) until you target one. Option "Fade Other Players' Pets" (on)

## v1.9.5 — 2026-12-17
- Your pet's NamePlate: while your hunter pet is not Happy (below 125% damage), a glowing square with its face shows right beside the crowd control icon, so a stun or fear on the pet still shows too. Option "Show Pet Happiness Warning" (on)

## v1.9.4 — 2026-12-16
- Pet frame: feeding from the happiness face also finds food in your reagent bag

## v1.9.3 — 2026-12-16
- Pet frame: click the happiness face to feed your pet. It picks food from your bags that your pet eats, the best for its level first (food more than 14 levels below your pet is skipped, it would not eat it), then the biggest pile. Hover the face to see what a click feeds. Not in combat

## v1.9.2 — 2026-12-16
- Your pet's NamePlate shows every debuff on your pet (from any enemy, not only yours) above its bar, and the crowd control icon when it is stunned, feared or sheeped. Other friendly plates stay clean

## v1.9.1 — 2026-12-16
- Pet frame: your hunter pet's happiness shows left of its portrait, the same face as in the pet window. Hover it for the damage bonus, loyalty and diet
- Pet frame: the grey square peeking out behind the portrait ring is gone; the ring is cut round now
- Pet frame: the pet's mode ("Assist", "Defensive", "Passive") no longer shows above its name

## v1.9.0 — 2026-12-16
- Hunters: the yards box now shows every yard ("27 yd"), not only steps. How it is done comes from the addon Distance to Target by jlblancolb (MIT, its estimator is included with credit): the game gives your own position, so each range check read from a new spot narrows the circle the target can be in, and a particle filter turns that into one number. Its author measured about half a yard off on Forever, within 2 yards 90% of the time
- The number sharpens while you move; standing still it stays within the step. "~27 yd" means the estimate is still unsure
- Party and raid members in the open world (and a few NPCs): the exact distance, straight from the game
- In dungeons the game hides your position, so the box shows the step there as before ("30 yd" = 25 to 30)
- More checks: every spell in your spellbook with a range is used too; a spell that contradicts the item checks is ignored, and after three times dropped
- Interaction distances use the measured Forever edges for every race

## v1.8.0 — 2026-12-16
- Hunters: the distance to your target in yards, in a dark box left of its NamePlate (same look as the level box). Green: Auto Shot can fire (8-35 yards). Red: too close, the dead zone under 8 yards. Grey: too far
- The game does not tell addons the exact distance, so the number is the top of a step ("30 yd" means 25 to 30 yards, "40+ yd" past the longest check)
- Steps: 5, 8, 10, 15, 20, 25, 28, 30, 35, 40, 45 yards (the full Forever item list from LibRangeCheck-3.0)
- Every range item checked against Forever's own game data: one item in the 20-yard group really reaches 150 yards and froze the box on 20 yd. It and two other wrong items are out; a check that says "in range" while a longer one says "out of range" is ignored and, after three times, dropped
- New option on the General page: "Show Range In Yards (Hunter)", on by default
- The elite mark, raid icon and diminishing returns icons move out past the box while it shows

## v1.7.2 — 2026-12-07
- Hunter Freezing Trap now shows as the crowd control icon. The list held only the trap itself, not the frozen effect on the mob
- Icons on NamePlates (crowd control, debuffs, removable buffs) no longer take the mouse: no tooltip, and a click goes through to whatever is behind them

## v1.7.1 — 2026-12-02
- Code comments only: the game is called Forever everywhere in the source now. Nothing changes in game.

## v1.7.0 — 2026-11-11

- Enemy players who cannot attack you, because you are not flagged for PvP, now have an orange health bar instead of red, as the game colours their name. Red again as soon as they can attack you
- New colour button on the Enemy page: "Can't Attack Me Color" (orange by default). It applies while Use Class Color is off, like Enemy Player Color

## v1.6.9 — 2026-11-07

- Debuffs, the crowd control icon and removable enemy buffs now show at once on a mob pulled during a fight. Before, a NamePlate the game first made mid-fight got them only after the fight ended. Ready-made rows are now built out of combat and handed to such plates

## v1.6.8 — 2026-11-07

- The level number on a NamePlate now has the same colour as on the game's target frame: green, grey, yellow, orange or red by the game's own difficulty rating for that mob. Before, a mob the target frame showed green could show yellow on the NamePlate

## v1.6.7 — 2026-11-05

- Enemy players' pets now always get a NamePlate. Since 1.6.4 they had none at all (neither ours nor the game's) while "Show All Pets" was off, because they were treated like friendly players' pets. "Show All Pets" now only decides about friendly players' pets

## v1.6.6 — 2026-11-05

- Crowd control icon, debuffs and diminishing returns now show on a player you duel. Forever keeps a duel opponent a friend to the game's friend check while making them attackable, so the NamePlate stayed a friendly one with all three switched off. A plate now counts as an enemy as soon as you can attack the unit, also when a duel starts or ends while the plate is on screen
- The crowd control icon now shows on a NamePlate first seen during a fight once the fight ends, and also while "Show Auras" is off

## v1.6.5 — 2026-11-05

- Demon frame and pet buttons now move with Alt + left drag instead of Ctrl + drag. No blue box or label shows any more; the piece itself follows the mouse. The "Ctrl + Drag To Move" switch is gone from the options (moving is always available out of combat); "Reset Demon Frame And Pet Buttons" stays

## v1.6.4 — 2026-11-05

- Pet NamePlates: only your own pet has one by default, also when the game's setting for friendly players' pets was already on. New switch "Show All Pets" on the General page (off by default) gives other players' pets a NamePlate too

## v1.6.3 — 2026-11-05

- New: your own pet gets a NamePlate. Switch: "Show My Pet's NamePlate" on the General page, on by default. It turns on the game's setting for friendly players' pets (off by default in the game) and keeps other players' pets without a plate; switched off, the game's setting goes back to what it was

## v1.6.2 — 2026-11-05

- New: player NamePlates show the Forever last name after the first name. Until now only the first name was shown. Switch: "Show Last Names" on the General page, on by default (also for settings saved by an older version)

## v1.6.1 — 2026-10-23

- Messages that ask for a reload now come as a small window with a "Reload now" button and a "Later" button, instead of a line in chat (style change, demon frame on or off, pet buttons reset)

## v1.6.0 — 2026-10-23

- New: demon frame for your pet, on by default (General page, "Show Demon Frame"). The pet frame's own round portrait and ring, a wider health bar with the pet's name and health on it, its stance (Aggressive, Defensive, Passive) above, a thin mana line, and a cast bar under it with spell name, icon and time left. Left-click targets the pet, right-click opens its menu. It replaces the game's pet frame; switching it off or on takes effect after /reload
- New: hold Ctrl out of combat and a blue box shows over the demon frame and over the pet action bar. Drag a box with the left mouse button to move that piece; the position is kept. "Ctrl + Drag To Move" switches this off, "Reset Demon Frame And Pet Buttons" puts both back where the game has them. The pet bar stays the game's own, so its buttons are changed the usual way

## v1.5.1 — 2026-10-22

- Fixed: "DenoNameplate was forbidden from calling UNKNOWN()" every time a spell button was clicked with the mouse (key presses were fine). The Friendly and Enemy options handed the game's settings panel a function as their default value; the game ran it inside its own protected setup, and every mouse click on an action button read that setting list afterwards. The defaults are now plain values
- After switching between Standard and Modern style, the addon now tells you in chat to type /reload before pressing Defaults on the Friendly or Enemy page; until then Defaults puts back the sizes of the style you had before. The Style options say the same in their tooltips

## v1.5.0 — 2026-10-21

- New: incoming heals show on the health bar as a green part after the health
- New: absorb shields (Power Word: Shield and others) show as a white striped part after the health; a shield bigger than the missing health makes the end of the bar glow
- Both have a switch on the General page ("Show Incoming Heals", "Show Absorb Shields"), on by default
- The amounts come from the game's own heal prediction, the way Blizzard's raid frames draw them, so they work in combat

## v1.4.1 — 2026-10-19

- Fixed: "DenoNameplate was blocked from calling StanceButton:SetShown()" in fights (warriors and other classes with a stance bar). The addon now does its login setup a moment after login instead of during it, which tainted the game's own action bars for the whole session
- Fixed: pressing an ability with no target sometimes gave "forbidden from calling UNKNOWN()"; the click area is only changed while the game allows it, and set again after combat
- Fixed: the game's own nameplate could show under ours when a mob was engaged. The hidden game plate is now held invisible every frame and its own updates are switched off, as EllesmereUI and Tempus do
- View Distance tops out at 40 yards, the most Forever allows (a saved 60 becomes 40). The addon only writes the game's settings when the value really changes
- Diminishing returns no longer switch Blizzard's "diminishing returns on PvP enemies" option on by themselves; if it is off, one chat line per session says where to turn it on
- Fixed: an "attempt to call a nil value" error every frame in restricted combat

## v1.4.0 — 2026-10-19

- New Style choice (General): Standard, the familiar compact look and still the default, or Modern: the name above a tall health bar with one-decimal percent, a power bar under it (mana, energy or rage, following druid forms) and the cast bar with spell name, time left and the spell icon. The old Classic Style is gone; a saved Classic choice goes back to Standard
- "Modern Style On" puts Modern on enemy plates only (default) or on friendly plates too; "Modern Power Bar" shows the power bar on all units or players only. Mobs without a second resource get no empty bar
- Modern keeps its own Friendly and Enemy settings: with Modern picked, those pages change only Modern's look (including a new Power Bar Height), and Standard's settings stay as they were, and the other way round
- Enemy page: with Use Class Color off, enemy players take a colour you pick ("Enemy Player Color", in place of the background colour buttons). Mobs keep their usual colours

## v1.3.7 — 2026-10-19

- Click a nameplate to target: the plate itself is now the click area (the size set by Clickable Width and Height); before, you had to click the body. "Show Clickable Box" draws exactly that area
- Stacking nameplates work again: with stacking switched on in the game's settings, plates move apart instead of piling up
- Text outlines are smooth on every screen: the jagged Monochrome outlines are gone, and a saved Monochrome setting turns into its smooth version
- The addon no longer changes the game's name settings by itself. "Hide The Game's Large Names" (General) is off by default and now also covers player names; switching it off puts your own name settings back

## v1.3.2 — 2026-10-13

- New option "Hide The Game's Names On Mobs" (on by default): the game no longer writes its own large name over creatures that have no nameplate, so a mob is named once, on its nameplate. Quest givers, vendors and trainers keep their name; switching it off brings your own name settings back
- A mob tagged by another player has a clearly grey bar instead of a nearly white one

## v1.3.1 — 2026-10-12

- The crowd control icon over an enemy plate now shows anybody's crowd control, not only your own: a mob another player stunned or feared is marked too
- Diminishing returns count every kind of crowd control, whoever applied it, not only the kinds your own class has

## v1.3.0 — 2026-10-11

- Crowd control diminishing returns, left of the enemy plate: one icon per kind of crowd control, framed yellow (the next one lasts half), orange (a quarter) or red (immune), with the seconds until it resets; a grey icon is partly an estimate. Enemy players by default, hostile NPCs with a switch. The tracking is Forever Simple DR by Tarolg (MIT), built in with his licence
- Removable enemy buffs (right of the plate) show only while you can remove one: a Felhunter out, or a Shaman or Priest

## v1.2.1 — 2026-10-11

- Enemy bars keep their plain colour in a fight: the red threat glow no longer lies over every enemy you are fighting (it washed the bar out to pink). The target highlight takes the bar colour on friendly plates.

## v1.2.0 — 2026-10-08

- Enemy health bar turns orange in execute range (25% by default); enemy magic buffs that can be removed show in a blue frame beside the plate

## v1.1.0 — 2026-10-08

- Your own crowd control (Fear, Polymorph, Sap ...) shows as a larger icon over the middle of the enemy plate, with a glow and a red number in its last seconds; the small debuff row leaves it out

## v1.0.1 — 2026-10-07

- Fix aura timer text: the font it asked for does not exist on WoW: Forever, now the tiny game font with an outline

## v1.0.0 — 2026-10-06

- First release for WoW: Forever.
