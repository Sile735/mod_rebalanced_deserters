// Rebalanced Deserters origin
//  - "Better Part of Valor": negative morale states only have half their usual malus
//  - "Downtrodden": all mood loss is 75% greater
//  - No longer always acts first in the first round (vanilla gives +4000 initiative, this removes it)
//  - Only shady / outcast backgrounds show up for hire (incl. some from More Backgrounds and Events)
// Every change only applies while playing the Deserters origin.

local function isDesertersCampaign()
{
	return ("Assets" in ::World) && ::World.Assets != null && ::World.Assets.getOrigin() != null && ::World.Assets.getOrigin().getID() == "scenario.deserters";
}

// Attribute multipliers per morale state for the Deserters (vanilla: 0.9 / 0.8 / 0.7, i.e. the malus is halved)
local moraleMults = {};
moraleMults[::Const.MoraleState.Wavering] <- 0.95;
moraleMults[::Const.MoraleState.Breaking] <- 0.9;
moraleMults[::Const.MoraleState.Fleeing] <- 0.85;

local moraleDescriptions = {};
moraleDescriptions[::Const.MoraleState.Wavering] <- "Uh oh. This character is wavering and unsure if the battle will turn out to his advantage.";
moraleDescriptions[::Const.MoraleState.Breaking] <- "We can\'t win this! This character\'s morale is breaking and he is close to fleeing the battlefield.";
moraleDescriptions[::Const.MoraleState.Fleeing] <- "Run for your lives! This character has lost it and is fleeing the battlefield in panic.";

::mod_rebalanced_deserters.HooksMod.hook("scripts/skills/special/morale_check", function(q) {
	q.getTooltip = @(__original) { function getTooltip()
	{
		local actor = this.getContainer().getActor();
		local state = actor.getMoraleState();
		if (!actor.isPlayerControlled() || !isDesertersCampaign() || !(state in moraleMults))
			return __original();

		local malus = ::MSU.Text.colorNegative("-" + ::Math.round((1.0 - moraleMults[state]) * 100) + "%");
		local ret = [
			{ id = 1, type = "title", text = this.getName() },
			{ id = 2, type = "description", text = moraleDescriptions[state] },
			{ id = 11, type = "text", icon = "ui/icons/bravery.png", text = malus + " Resolve" },
			{ id = 12, type = "text", icon = "ui/icons/melee_skill.png", text = malus + " Melee Skill" },
			{ id = 13, type = "text", icon = "ui/icons/ranged_skill.png", text = malus + " Ranged Skill" },
			{ id = 14, type = "text", icon = "ui/icons/melee_defense.png", text = malus + " Melee Defense" },
			{ id = 15, type = "text", icon = "ui/icons/ranged_defense.png", text = malus + " Ranged Defense" }
		];
		if (state == ::Const.MoraleState.Fleeing)
		{
			ret.push({ id = 16, type = "text", icon = "ui/icons/special.png", text = "Acts at the end of the round" });
		}
		return ret;
	}}.getTooltip;

	// Same as vanilla onUpdate, but with the Deserters' multipliers
	q.onUpdate = @(__original) { function onUpdate( _properties )
	{
		local actor = this.getContainer().getActor();
		if (!actor.isPlayerControlled() || !isDesertersCampaign())
			return __original(_properties);

		local state = actor.getMoraleState();
		this.m.IsHidden = state == ::Const.MoraleState.Steady;
		this.m.Name = ::Const.MoraleStateName[state];

		switch (state)
		{
			case ::Const.MoraleState.Confident:
				this.m.Icon = "skills/status_effect_14.png";
				this.m.IconMini = "status_effect_14_mini";
				_properties.MeleeSkillMult *= 1.1;
				_properties.RangedSkillMult *= 1.1;
				_properties.MeleeDefenseMult *= 1.1;
				_properties.RangedDefenseMult *= 1.1;
				return;

			case ::Const.MoraleState.Wavering:
				this.m.Icon = "skills/status_effect_02_c.png";
				this.m.IconMini = "status_effect_02_c_mini";
				break;

			case ::Const.MoraleState.Breaking:
				this.m.Icon = "skills/status_effect_02_b.png";
				this.m.IconMini = "status_effect_02_b_mini";
				break;

			case ::Const.MoraleState.Fleeing:
				this.m.Icon = "skills/status_effect_02_a.png";
				this.m.IconMini = "status_effect_02_a_mini";
				_properties.InitiativeForTurnOrderAdditional -= 1000;
				break;

			default:
				return;
		}

		local mult = moraleMults[state];
		_properties.BraveryMult *= mult;
		_properties.MeleeSkillMult *= mult;
		_properties.RangedSkillMult *= mult;
		_properties.MeleeDefenseMult *= mult;
		_properties.RangedDefenseMult *= mult;
	}}.onUpdate;
});

// "Downtrodden": all mood loss is 75% greater
::mod_rebalanced_deserters.HooksMod.hook("scripts/entity/tactical/player", function(q) {
	q.worsenMood = @(__original) { function worsenMood( _a = 1.0, _reason = "" )
	{
		if (isDesertersCampaign())
			_a *= 1.75;
		return __original(_a, _reason);
	}}.worsenMood;
});

// Cancels vanilla's "always acts first in the very first round" (+4000 initiative in round 1)
::mod_rebalanced_deserters.HooksMod.hook("scripts/skills/special/stats_collector", function(q) {
	q.onUpdate = @(__original) { function onUpdate( _properties )
	{
		__original(_properties);

		if (!isDesertersCampaign() || !("State" in ::Tactical) || ::Tactical.State == null || ::Tactical.State.isScenarioMode())
			return;

		if (::Time.getRound() <= 1)
			_properties.InitiativeForTurnOrderAdditional -= 4000;
	}}.onUpdate;
});

::mod_rebalanced_deserters.HooksMod.hook("scripts/scenarios/world/deserters_scenario", function(q) {
	q.create = @(__original) { function create()
	{
		__original();
		this.m.Description = "[p=c][img]gfx/ui/events/event_88.png[/img][/p][p]For too long have you been dragged from one bloody battle to another at the whim of lords sitting in high towers. Last night, you absconded from camp together with three others. You\'re dressed like soldiers still, but you\'re deserters, and the noose will be your end if you stay here for too long.\n\n[color=#bcad8c]Deserters:[/color] Start with three deserters and decent armor, but lower funds and a noble house that wants to hunt you down.\n[color=#bcad8c]Downtrodden:[/color] All mood loss is increased by 75%.\n[color=#bcad8c]Better Part of Valor:[/color] The malus of negative morale effects is halved.[/p]";
	}}.create;

	// Replaces vanilla's "Always acts first in the very first round of combat" line on purpose
	q.onGetBackgroundTooltip = @() { function onGetBackgroundTooltip( _background, _tooltip )
	{
		_tooltip.push({
			id = 16,
			type = "text",
			icon = "ui/icons/special.png",
			text = "Halves the malus of negative morale effects"
		});
		_tooltip.push({
			id = 17,
			type = "text",
			icon = "ui/icons/special.png",
			text = "All mood loss is " + ::MSU.Text.colorNegative("75%") + " greater"
		});
	}}.onGetBackgroundTooltip;

	// Only these backgrounds can be hired (the "hackflows_" ones come from More Backgrounds and Events)
	q.m.AllowedBackgrounds <- [
		"background.anatomist",
		"background.assassin",
		"background.assassin_southern",
		"background.barbarian",
		"background.bastard",
		"background.beast_slayer",
		"background.beggar",
		"background.brawler",
		"background.cultist",
		"background.deserter",
		"background.disowned_noble",
		"background.flagellant",
		"background.graverobber",
		"background.historian",
		"background.killer_on_the_run",
		"background.manhunter",
		"background.monk",
		"background.nomad",
		"background.pimp",
		"background.poacher",
		"background.raider",
		"background.ratcatcher",
		"background.servant",
		"background.slave",
		"background.thief",
		"background.vagabond",
		"background.wildman",
		"background.witchhunter",
		"background.hedge_knight",

		"background.hackflows_berserker",
		"background.hackflows_bounty_hunter",
		"background.hackflows_con_artist",
		"background.hackflows_dissenter",
		"background.hackflows_drifter",
		"background.hackflows_druid",
		"background.hackflows_myrmidon",
		"background.hackflows_outlander",
		"background.hackflows_pirate"
	];

	q.onUpdateHiringRoster = @(__original) { function onUpdateHiringRoster( _roster )
	{
		__original(_roster);

		local notAllowed = [];
		foreach (bro in _roster.getAll())
		{
			if (this.m.AllowedBackgrounds.find(bro.getBackground().getID()) == null)
				notAllowed.push(bro);
		}

		foreach (bro in notAllowed)
		{
			_roster.remove(bro);
		}
	}}.onUpdateHiringRoster;
});
