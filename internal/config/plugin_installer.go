package config

import (
	"fmt"
	"io"
)

// PluginPackage contains the meta-data of a plugin and all available versions
type PluginPackage struct {
	Name        string
	Description string
	Author      string
	Website     string
	Tags        []string
	Builtin     bool
}

// PluginPackages is a list of PluginPackage instances.
type PluginPackages []*PluginPackage

// GetAllPluginPackages gets all PluginPackages which may be available.
func GetAllPluginPackages(out io.Writer) PluginPackages {
	return nil
}

// SearchPlugin retrieves a list of all PluginPackages which match the given search text and
// could be or are already installed
func SearchPlugin(out io.Writer, texts []string) PluginPackages {
	return nil
}

// GetInstalledPluginVersion returns the string of the exported VERSION variable of a loaded plugin
func GetInstalledPluginVersion(name string) string {
	return ""
}

func PluginCommand(out io.Writer, cmd string, args []string) {
	fmt.Fprintln(out, "Lua plugin support is disabled in this build.")
}
