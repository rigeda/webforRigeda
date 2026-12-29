-- The catalog of rigeda's plugins: the ones rigeda ships (bundled) and the ones we recommend (in their own
-- repositories). tools/plugins2tw.lua makes a page per plugin from it and from each plugin's README, and the pages of
-- the groups (the documentation's Bundled plugins) list the plugins of each group.
-- Later rigeda's Plugin manager can read it to find and install plugins.
--
-- An entry:
--   name       the plugin's name (rigeda.plugins.get(name)); its page is "<name> plugin"
--   kind       "bundled" (comes with rigeda) or "recommended"
--   group      what it is for, the documentation page that lists it: "project" (Project manager), "editor" (Editor
--              plugins), "simulation" (Simulation) or "mcp" (MCP server)
--   repo       its git repository (GitHub)
--   folder     the plugin's folder in the repository (the one to add in Tools > Plugin manager)
--   readme     its README in the repository (Markdown); the page is made from it
--   summary    one line for its group's page
--   library    (optional) a library that comes with it, its folder in the repository
--   rigeda     (recommended ones) the rigeda version it needs, at least
--   license    (recommended ones)
-- The version is the plugin's _VERSION, read from its init.lua.
--
-- To suggest a plugin: a pull request adding its entry. It should have a README (what it does, how to use it, its
-- settings and functions), a license, and tests.

local RIGEDA = "https://github.com/rigeda/rigeda"

local function bundled(name, group, summary)
	return {name = name, kind = "bundled", group = group, repo = RIGEDA, folder = "plugins/" .. name,
		readme = "plugins/" .. name .. "/README.md", summary = summary}
end

return {
	bundled("projectmanager", "project", "The Project manager window: projects, libraries, components, preview and "
		.. "placing; the hierarchy and going up and down it; numbering the references."),
	bundled("properties", "editor", "The Properties page: the properties of whatever is selected, editable."),
	bundled("netlister", "simulation", "Netlists from the libraries' netlist guidance (ngspice), hierarchical, "
		.. "with checks."),
	bundled("ngspice", "simulation", "Simulate with ngspice in the background and read the results."),
	bundled("waves", "simulation", "The waveform viewer, plots and probes on the schematic, and back annotation "
		.. "of results."),
	bundled("mcpserver", "mcp", "An MCP server: AI clients such as Claude Code control rigeda."),
	bundled("connections", "editor", "An annotator: each pin shows how many pins of other parts its net reaches."),
	bundled("instances", "editor", "The Instances page, and a small example of a plugin."),
	{
		name = "switchcap",
		kind = "bundled",		-- in the packages (switchcap/ in them), from its own repository
		group = "simulation",
		repo = "https://github.com/rigeda/switchcap",
		folder = "rigeda/plugin",
		readme = "rigeda/README.md",
		library = "rigeda/library",
		summary = "Switched capacitor circuits: AC response and transient from the charges, phase by phase, without "
			.. "a SPICE run. With its own library.",
		rigeda = "1.2026.12.19.01",
		license = "MIT",
	},
}
