#!/bin/bash
#
# Install Zabbix Agent2 [Linux]
#
# Please ensure to run this script as root (or at least with sudo)
#
# Generated with info from
# https://www.zabbix.com/download?zabbix=7.0&os_distribution=debian&os_version=12&components=agent_2&db=&ws=
#
# Syntax:
#   NONINTERACTIVE=--noninteractive - Run in non-interactive mode, (will not ask for prompts)
#   VERSION=--version=<string> - Version of Zabbix to install (5.0|6.0|7.0|8.0|latest) DEFAULT=latest
#   ZABBIX_SERVER=--server=<string> - Hostname or IP of Zabbix server (optional unless non-interactive)
#   ZABBIX_AGENT_HOSTNAME=--hostname=<string> - Hostname of local device for matching with a Zabbix host entry (optional unless non-interactive)
#
# TRMM Arguments:
#   --noninteractive
#   --version=7.0
#   --server={{client.zabbix_hostname}}
#   --hostname={{agent.fqdn}}
#
# Supports:
#   Debian 12
#   Ubuntu 24.04
#   Rocky 8, 9
#   CentOS 8, 9
#   RHEL 8, 9
#
#
# Category:
#   Monitoring
#
# License:
#   AGPLv3
#
# Author:
#   Charlie Powell <cdp1337@bitsnbytes.dev>
#
# Link:
#   https://github.com/eVAL-Agency/ScriptsCollection
#
# @TRMM-TIMEOUT 120
#
# Changelog:
#   2026.12.04 - Only install agent2 plugins whose monitoring target is present on the host
#   2026.12.04 - Bump latest to 8.0
#   2025.01.30 - Change category to Monitoring
#   2025.01.01 - Initial release

# scriptlet:_common/require_root.sh
# scriptlet:zabbix/repo-setup.sh
# scriptlet:_common/package_install.sh
# scriptlet:_common/cmd_exists.sh
# scriptlet:_common/setconfigfile_orappend.sh
# scriptlet:_common/prompt_text.sh
# scriptlet:_common/print_header.sh

# Variable setup
ZABBIX_AGENT_CONFIGURATION="/etc/zabbix/zabbix_agent2.conf"
ZABBIX_AGENT_CONFIGURATION_EXTRAS="/etc/zabbix/zabbix_agent2.d"

# compile:usage
# compile:argparse

if [ "$VERSION" == "latest" ]; then
	VERSION="8.0"
fi

# User prompts (if not in non-interactive mode)
if [ $NONINTERACTIVE -eq 0 ]; then
	if [ -z "$ZABBIX_SERVER" ]; then
		ZABBIX_SERVER="$(prompt_text "Hostname or IP of Zabbix server")"
	fi
	if [ -z "$ZABBIX_AGENT_HOSTNAME" ]; then
		ZABBIX_AGENT_HOSTNAME="$(prompt_text "Hostname of local device for matching with a Zabbix host entry" --default="$(hostname -f)")"
	fi
else
	if [ -z "$ZABBIX_SERVER" ]; then
    	usage
	fi
	if [ -z "$ZABBIX_AGENT_HOSTNAME" ]; then
		usage
	fi
fi

# Setup Zabbix repo
zabbix_repo_setup "$VERSION"

# Install the agent
package_install "zabbix-agent2"

# Install only the agent2 plugins whose monitoring target is present on this host.
# The plugin packages exist in the repo regardless of what is installed locally, but
# plugins for absent targets (e.g. mssql without unixODBC) can prevent the agent
# from starting, so gate each plugin on its underlying target binary.
# ember-plus monitors network Ember Plus meters and is intentionally not installed.
ZABBIX_AGENT2_PLUGINS=(
	"ceph=ceph"
	"mongodb=mongod|mongo"
	"mssql=odbcinst"
	"nvidia-gpu=nvidia-smi"
	"postgresql=psql|postgres"
)
ZABBIX_AGENT2_PLUGINS_INSTALLED=""
ZABBIX_AGENT2_PLUGINS_SKIPPED=""
for PLUGIN_SPEC in "${ZABBIX_AGENT2_PLUGINS[@]}"; do
	PLUGIN="${PLUGIN_SPEC%%=*}"
	PLUGIN_TARGETS="${PLUGIN_SPEC#*=}"
	PLUGIN_TARGET_FOUND=0
	OLD_IFS="$IFS"; IFS='|'
	for PLUGIN_TARGET in $PLUGIN_TARGETS; do
		if cmd_exists "$PLUGIN_TARGET"; then
			PLUGIN_TARGET_FOUND=1
			break
		fi
	done
	IFS="$OLD_IFS"
	if [ "$PLUGIN_TARGET_FOUND" -eq 1 ]; then
		package_install "zabbix-agent2-plugin-${PLUGIN}"
		ZABBIX_AGENT2_PLUGINS_INSTALLED="${ZABBIX_AGENT2_PLUGINS_INSTALLED} ${PLUGIN}"
	else
		echo "Plugin skipped, monitoring target not found on this host: zabbix-agent2-plugin-${PLUGIN} (looked for: ${PLUGIN_TARGETS//|/, })"
		ZABBIX_AGENT2_PLUGINS_SKIPPED="${ZABBIX_AGENT2_PLUGINS_SKIPPED} ${PLUGIN}"
	fi
done

# Ensure the extra defines directory exists
[ -d "$ZABBIX_AGENT_CONFIGURATION_EXTRAS" ] || mkdir -p "$ZABBIX_AGENT_CONFIGURATION_EXTRAS"

# Setup config from user-definable parameters
setconfigfile_orappend "^Server=.*" "Server=${ZABBIX_SERVER}" "$ZABBIX_AGENT_CONFIGURATION"
setconfigfile_orappend "^ServerActive=.*" "ServerActive=${ZABBIX_SERVER}" "$ZABBIX_AGENT_CONFIGURATION"
setconfigfile_orappend "^Hostname=.*" "Hostname=${ZABBIX_AGENT_HOSTNAME}" "$ZABBIX_AGENT_CONFIGURATION"
setconfigfile_orappend "^Include=${ZABBIX_AGENT_CONFIGURATION_EXTRAS}/\*\.conf" "Include=${ZABBIX_AGENT_CONFIGURATION_EXTRAS}/*.conf" "$ZABBIX_AGENT_CONFIGURATION"

# Restart and enable the service
systemctl restart zabbix-agent2
systemctl enable zabbix-agent2

print_header 'Zabbix agent2 installed'
echo "Agent Version:     $VERSION"
echo "Zabbix Server:     $ZABBIX_SERVER"
echo "Device Hostname:   $ZABBIX_AGENT_HOSTNAME"
echo "Plugins Installed: ${ZABBIX_AGENT2_PLUGINS_INSTALLED:-none}"
echo "Plugins Skipped:   ${ZABBIX_AGENT2_PLUGINS_SKIPPED:-none}"
echo ''
echo 'If you have not done so already, please create a new Host in Zabbix for this device.'
