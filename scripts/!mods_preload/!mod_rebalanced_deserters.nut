// Rebalanced Deserters - preload / registration
// Reworks the Deserters origin (see script_hooks/srvo_deserters.nut).
// Rewritten from the legacy mod_hooks API (::mods_registerMod / ::mods_queue) to Modern Hooks.

::mod_rebalanced_deserters <- {
	ID = "mod_rebalanced_deserters",
	Name = "Rebalanced Deserters",
	Version = "2.0.0"
};

::mod_rebalanced_deserters.HooksMod <- ::Hooks.register(::mod_rebalanced_deserters.ID, ::mod_rebalanced_deserters.Version, ::mod_rebalanced_deserters.Name);

::mod_rebalanced_deserters.HooksMod.require(["mod_msu"]);

// Load after MSU (">" = after), whose text helpers are used for the tooltips
::mod_rebalanced_deserters.HooksMod.queue(">mod_msu", function() {
	::include("script_hooks/srvo_deserters");
});
