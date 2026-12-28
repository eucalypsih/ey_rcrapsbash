package config

import (
	"errors"
)

// ErrNoSuchFunction is returned when Call is executed on a function that does not exist
var ErrNoSuchFunction = errors.New("No such function exists")

// LoadAllPlugins loads all detected plugins (in runtime/plugins and ConfigDir/plugins)
func LoadAllPlugins() error {
	return nil
}

// RunPluginFn runs a given function in all plugins
// returns an error if any of the plugins had an error
func RunPluginFn(fn string, args ...any) error {
	return nil
}

// RunPluginFnBool runs a function in all plugins and returns
// false if any one of them returned false
// also returns an error if any of the plugins had an error
func RunPluginFnBool(settings map[string]any, fn string, args ...any) (bool, error) {
	return true, nil
}

// Plugin stores information about the source files/info for a plugin
type Plugin struct {
	DirName string        // name of plugin folder
	Name    string        // name of plugin
	Info    *PluginInfo   // json file containing info
	Srcs    []RuntimeFile // lua files
	Loaded  bool
	Builtin bool
}

// IsLoaded returns if a plugin is enabled
func (p *Plugin) IsLoaded() bool {
	return false
}

// Plugins is a list of all detected plugins (enabled or disabled)
var Plugins []*Plugin

// Load creates an option for the plugin and runs all source files
func (p *Plugin) Load() error {
	return nil
}

// Call calls a given function in this plugin
func (p *Plugin) Call(fn string, args ...any) (any, error) {
	return nil, ErrNoSuchFunction
}

// FindPlugin returns the plugin with the given name
func FindPlugin(name string) *Plugin {
	return nil
}
