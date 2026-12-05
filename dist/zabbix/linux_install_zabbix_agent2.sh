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
#   --noninteractive  - Run in non-interactive mode, (will not ask for prompts)
#   --version=<string> - Version of Zabbix to install (5.0|6.0|7.0|8.0|latest) DEFAULT=latest
#   --server=<string> - Hostname or IP of Zabbix server (optional unless non-interactive)
#   --hostname=<string> - Hostname of local device for matching with a Zabbix host entry (optional unless non-interactive)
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

##
# Simple check to enforce the script to be run as root
if [ $(id -u) -ne 0 ]; then
	echo "This script must be run as root or with sudo!" >&2
	exit 1
fi
##
# Get the operating system
#
# almalinux, alpine, amzn, antergos, arch, archarm, arcolinux,
# centos, clear-linux-os, clearos,
# debian,
# elementary, endeavouros,
# fedora, freebsd,
# gentoo,
# kali,
# linuxmint,
# mageia, manjaro,
# nixos,
# opensuse, ol,
# pop,
# raspbian, rhel, rocky,
# scientific, slackware, sles,
# ubuntu,
# virtuozzo
#
function os() {
	if [ "$(uname -s)" == 'FreeBSD' ]; then
		echo 'freebsd'

	elif [ -f '/etc/os-release' ]; then
		local DISTRO="$(grep -E '^ID=' /etc/os-release | sed 's:ID=::')"

		if [[ "$DISTRO" =~ '"' ]]; then
			# Strip quotes around the OS name
			DISTRO="$(echo "$DISTRO" | sed 's:"::g')"
		fi

		# Cleanup a few known distro names
		if [ "$DISTRO" == "manjaro-arm" ]; then
			# Manjaro on ARM
			DISTRO="manjaro"
		elif [ "$DISTRO" == "opensuse-leap" ]; then
			# OpenSuSE Leap 15.x
			DISTRO="opensuse"
		elif [ "$DISTRO" == "sles_sap" ]; then
			# SuSE Enterprise SAP 12.x
			DISTRO="sles"
		fi

		echo "$DISTRO"

	else
		echo 'unknown'
	fi
}
##
# Get the operating system version
#
# Just the major version number is returned
#
function os_version() {
	if [ "$(uname -s)" == 'FreeBSD' ]; then
		local _V="$(uname -K)"
		if [ ${#_V} -eq 6 ]; then
			echo "${_V:0:1}"
		elif [ ${#_V} -eq 7 ]; then
			echo "${_V:0:2}"
		fi

	elif [ -f '/etc/os-release' ]; then
		local VERS="$(grep -E '^VERSION_ID=' /etc/os-release | sed 's:VERSION_ID=::')"

		if [[ "$VERS" =~ '"' ]]; then
			# Strip quotes around the OS name
			VERS="$(echo "$VERS" | sed 's:"::g')"
		fi

		if [[ "$VERS" =~ \. ]]; then
			# Remove the decimal point and everything after
			# Trims "24.04" down to "24"
			VERS="${VERS/\.*/}"
		fi

		if [[ "$VERS" =~ "v" ]]; then
			# Remove the "v" from the version
			# Trims "v24" down to "24"
			VERS="${VERS/v/}"
		fi

		echo "$VERS"

	else
		echo 0
	fi
}
##
# Check if the OS is "like" a certain type
#
# Returns 0 if true, 1 if false
#
# Usage:
#   if os_like debian; then ... ; fi
#
function os_like() {
	local OS="$1"

	if [ -f '/etc/os-release' ]; then
		ID="$(grep -E '^ID=' /etc/os-release | sed 's:ID=::')"
		LIKE="$(grep -E '^ID_LIKE=' /etc/os-release | sed 's:ID_LIKE=::')"

		if [[ "$LIKE" =~ "$OS" ]] || [ "$ID" == "$OS" ]; then
			return 0;
		fi
	fi
	return 1
}

##
# Check if the OS is "like" a certain type
#
# ie: "ubuntu" will be like "debian"
#
# Returns 0 if true, 1 if false
# Prints 1 if true, 0 if false
#
# Usage:
#   if [ "$(os_like_debian)" -eq 1 ]; then ... ; fi
#   if os_like_debian -q; then ... ; fi
#
function os_like_debian() {
	local QUIET=0
	while [ $# -ge 1 ]; do
		case $1 in
			-q)
				QUIET=1;;
		esac
		shift
	done

	if os_like debian || os_like ubuntu; then
		if [ $QUIET -eq 0 ]; then echo 1; fi
		return 0;
	fi

	if [ $QUIET -eq 0 ]; then echo 0; fi
	return 1
}

##
# Check if the OS is "like" a certain type
#
# ie: "ubuntu" will be like "debian"
#
# Returns 0 if true, 1 if false
# Prints 1 if true, 0 if false
#
# Usage:
#   if [ "$(os_like_ubuntu)" -eq 1 ]; then ... ; fi
#   if os_like_ubuntu -q; then ... ; fi
#
function os_like_ubuntu() {
	local QUIET=0
	while [ $# -ge 1 ]; do
		case $1 in
			-q)
				QUIET=1;;
		esac
		shift
	done

	if os_like ubuntu; then
		if [ $QUIET -eq 0 ]; then echo 1; fi
		return 0;
	fi

	if [ $QUIET -eq 0 ]; then echo 0; fi
	return 1
}

##
# Check if the OS is "like" a certain type
#
# ie: "ubuntu" will be like "debian"
#
# Returns 0 if true, 1 if false
# Prints 1 if true, 0 if false
#
# Usage:
#   if [ "$(os_like_rhel)" -eq 1 ]; then ... ; fi
#   if os_like_rhel -q; then ... ; fi
#
function os_like_rhel() {
	local QUIET=0
	while [ $# -ge 1 ]; do
		case $1 in
			-q)
				QUIET=1;;
		esac
		shift
	done

	if os_like rhel || os_like fedora || os_like rocky || os_like centos; then
		if [ $QUIET -eq 0 ]; then echo 1; fi
		return 0;
	fi

	if [ $QUIET -eq 0 ]; then echo 0; fi
	return 1
}

##
# Check if the OS is "like" a certain type
#
# ie: "ubuntu" will be like "debian"
#
# Returns 0 if true, 1 if false
# Prints 1 if true, 0 if false
#
# Usage:
#   if [ "$(os_like_suse)" -eq 1 ]; then ... ; fi
#   if os_like_suse -q; then ... ; fi
#
function os_like_suse() {
	local QUIET=0
	while [ $# -ge 1 ]; do
		case $1 in
			-q)
				QUIET=1;;
		esac
		shift
	done

	if os_like suse; then
		if [ $QUIET -eq 0 ]; then echo 1; fi
		return 0;
	fi

	if [ $QUIET -eq 0 ]; then echo 0; fi
	return 1
}

##
# Check if the OS is "like" a certain type
#
# ie: "ubuntu" will be like "debian"
#
# Returns 0 if true, 1 if false
# Prints 1 if true, 0 if false
#
# Usage:
#   if [ "$(os_like_arch)" -eq 1 ]; then ... ; fi
#   if os_like_arch -q; then ... ; fi
#
function os_like_arch() {
	local QUIET=0
	while [ $# -ge 1 ]; do
		case $1 in
			-q)
				QUIET=1;;
		esac
		shift
	done

	if os_like arch; then
		if [ $QUIET -eq 0 ]; then echo 1; fi
		return 0;
	fi

	if [ $QUIET -eq 0 ]; then echo 0; fi
	return 1
}

##
# Check if the OS is "like" a certain type
#
# ie: "ubuntu" will be like "debian"
#
# Returns 0 if true, 1 if false
# Prints 1 if true, 0 if false
#
# Usage:
#   if [ "$(os_like_bsd)" -eq 1 ]; then ... ; fi
#   if os_like_bsd -q; then ... ; fi
#
function os_like_bsd() {
	local QUIET=0
	while [ $# -ge 1 ]; do
		case $1 in
			-q)
				QUIET=1;;
		esac
		shift
	done

	if [ "$(uname -s)" == 'FreeBSD' ]; then
		if [ $QUIET -eq 0 ]; then echo 1; fi
		return 0;
	else
		if [ $QUIET -eq 0 ]; then echo 0; fi
		return 1
	fi
}

##
# Check if the OS is "like" a certain type
#
# ie: "ubuntu" will be like "debian"
#
# Returns 0 if true, 1 if false
# Prints 1 if true, 0 if false
#
# Usage:
#   if [ "$(os_like_macos)" -eq 1 ]; then ... ; fi
#   if os_like_macos -q; then ... ; fi
#
function os_like_macos() {
	local QUIET=0
	while [ $# -ge 1 ]; do
		case $1 in
			-q)
				QUIET=1;;
		esac
		shift
	done

	if [ "$(uname -s)" == 'Darwin' ]; then
		if [ $QUIET -eq 0 ]; then echo 1; fi
		return 0;
	else
		if [ $QUIET -eq 0 ]; then echo 0; fi
		return 1
	fi
}
##
# Disable a package from a given yum repo
function yum_repo_excludepkg() {
	local REPO_FILE="$1"
	local PACKAGE="$2"
	if [ ! -e "$REPO_FILE" ]; then
		# If the repo file does not exist at all, nothing to do.
		return 1
	fi
	local STARTED=0
	local FOUND=0
	local TMP_FILE="$(mktemp)"
	local SECTION=""

	if [ -z "$TMP_FILE" ]; then
		# Ensure a temp file exists for temporary writing, (even if mktemp fails)
		TMP_FILE="/tmp/tmp.$(tr -dc A-Za-z0-9 </dev/urandom | head -c 13)"
		touch $TMP_FILE
	fi

	while read LINE; do
		if [[ "$LINE" =~ ^\[.*\] ]]; then
			# "[...] indicates the start of a new section
			if [ $STARTED -eq 1 -a $FOUND -eq 0 ]; then
				# If a new section has started with the directive being written, ensure it's written
				# prior to the next section starting.
				# Exception is the first section in the file.
				echo "Excluding $PACKAGE from $SECTION in $REPO_FILE"
				echo "excludepkgs=$PACKAGE" >> $TMP_FILE
				echo "" >> $TMP_FILE
			fi
			SECTION="$LINE"
			STARTED=1
			FOUND=0
		fi

		if [[ "$LINE" =~ ^excludepkgs= ]]; then
			# Line contains "excludepkgs", just append the requested package if necessary!
			FOUND=1
			if [ -z "$(echo $LINE | grep "$PACKAGE")" ]; then
				echo "Excluding $PACKAGE from $SECTION in $REPO_FILE"
				if [ "$LINE" == "excludepkgs=" ]; then
					LINE="$LINE$PACKAGE"
				else
					LINE="$LINE,$PACKAGE"
				fi
			fi
		fi

		if [ "$LINE" == "" -a $STARTED -eq 1 ]; then
			# End of a section
			if [ $FOUND -eq 0 ]; then
				echo "Excluding $PACKAGE from $SECTION in $REPO_FILE"
				echo "excludepkgs=$PACKAGE" >> $TMP_FILE
				FOUND=1
			fi
		fi
		echo "$LINE" >> $TMP_FILE
	done <$REPO_FILE

	if [ $FOUND -eq 0 ]; then
		# Last section in the file, if it was not written yet, ensure it's set.
		echo "Excluding $PACKAGE from $SECTION in $REPO_FILE"
		echo "excludepkgs=$PACKAGE" >> $TMP_FILE
	fi

	# Now that all operations are complete, replace the original file with the parsed one.
	mv $TMP_FILE $REPO_FILE
}
##
# Simple wrapper to emulate `which -s`
#
# The -s flag is not available on all systems, so this function
# provides a consistent way to check for command existence
# without having to include '&>/dev/null' everywhere.
#
# Returns 0 on success, 1 on failure
#
# Arguments:
#   $1 - Command to check
#
# CHANGELOG:
#   2025.12.15 - Initial version (for a regression fix)
#
function cmd_exists() {
	local CMD="$1"
	which "$CMD" &>/dev/null
	return $?
}

_PACKAGE_INSTALL_UPDATED=0

##
# Install a package with the system's package manager.
#
# Uses Redhat's yum, Debian's apt-get, and SuSE's zypper.
#
# Usage:
#
# ```syntax-shell
# package_install apache2 php7.0 mariadb-server
# ```
#
# @param $1..$N string
#        Package, (or packages), to install.  Accepts multiple packages at once.
#
#
# CHANGELOG:
#   2026.09.12 - Revert paru; it requires NOT root access, which is counter to these scripts
#              - Add update support to issue a repo update once per execution
#   2026.07.08 - Add paru support for Arch's AUR
#   2026.01.09 - Cleanup os_like a bit and add support for RHEL 9's dnf
#   2025.04.10 - Set Debian frontend to noninteractive
#
function package_install (){
	echo "package_install: Installing $*..."

	if [ $_PACKAGE_INSTALL_UPDATED -eq 0 ]; then
		# Perform a system update before requesting the install.
		# This is cached in the runtime so it's only executed once per run
		if os_like_bsd -q; then
			pkg update -y
		elif os_like_debian -q; then
			DEBIAN_FRONTEND="noninteractive" apt-get update -y
		elif os_like_rhel -q; then
			if [ "$(os_version)" -ge 9 ]; then
				dnf makecache
			else
				yum makecache
			fi
		elif os_like_arch -q; then
			pacman -Sy --noconfirm
		elif os_like_suse -q; then
			zypper refresh
		fi

		_PACKAGE_INSTALL_UPDATED=1
	fi

	if os_like_bsd -q; then
		pkg install -y $*
	elif os_like_debian -q; then
		DEBIAN_FRONTEND="noninteractive" apt-get -o Dpkg::Options::="--force-confold" -o Dpkg::Options::="--force-confdef" install -y $*
	elif os_like_rhel -q; then
		if [ "$(os_version)" -ge 9 ]; then
			dnf install -y $*
		else
			yum install -y $*
		fi
	elif os_like_arch -q; then
		pacman -S --noconfirm $*
	elif os_like_suse -q; then
		zypper install -y $*
	else
		echo 'package_install: Unsupported or unknown OS' >&2
		echo 'Please report this at https://github.com/eVAL-Agency/ScriptsCollection/issues' >&2
		exit 1
	fi
}

##
# Perform a package installation IF the requested binary is not located
#
# If one argument is requested, the argument is used for both binary check and install package.
# When two arguments are provided, the first is the binary to check and the second is the package name.
#
# Examples:
#
# Simple check
#   package_install_if jq
#
# Varying package name vs binary
#   package_install_if php php8.4
#
# CHANGELOG:
#   2026.09.12 - Initial version
#
function package_install_if() {
	local PKG_NAME=""
	local PKG_BIN=""
	if [ $# -ge 2 ]; then
		PKG_BIN="$1"
		PKG_NAME="$2"
	elif [ $# -eq 1 ]; then
		PKG_BIN="$1"
		PKG_NAME="$1"
	else
		echo "package_install_if: Requires at least one argument" >&2
		exit 1
	fi

	if ! cmd_exists "$PKG_BIN"; then
		package_install "$PKG_NAME"
	fi
}

##
# Setup the Zabbix repo for this OS, shared between agent, agent2, server, and proxy.
#
# Changelog:
#   2026.12.04 - Add support for Zabbix 8.0
function zabbix_repo_setup() {
	local ZABBIX_VERSION="$1"
	local OS_NAME="$(os)"
	local OS_VERSION="$(os_version)"
	local BASE="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}"

	if [ -z "$(which wget)" ]; then
		package_install wget
	fi

	case "${ZABBIX_VERSION}_${OS_NAME}" in
		"8.0_almalinux" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/alma/${OS_VERSION}/noarch/zabbix-release-latest-${ZABBIX_VERSION}.el${OS_VERSION}.noarch.rpm";;
		"8.0_debian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/debian/pool/main/z/zabbix-release/zabbix-release_latest_${ZABBIX_VERSION}+debian${OS_VERSION}_all.deb";;
		"8.0_raspbian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/raspbian/pool/main/z/zabbix-release/zabbix-release_latest_${ZABBIX_VERSION}+debian${OS_VERSION}_all.deb";;
		"8.0_rhel" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/rhel/${OS_VERSION}/noarch/zabbix-release-latest-${ZABBIX_VERSION}.el${OS_VERSION}.noarch.rpm";;
		"8.0_rocky" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/rocky/${OS_VERSION}/noarch/zabbix-release-latest-${ZABBIX_VERSION}.el${OS_VERSION}.noarch.rpm";;
		"8.0_ubuntu" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_${ZABBIX_VERSION}+ubuntu${OS_VERSION}.04_all.deb";;

		"7.2_almalinux" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/alma/${OS_VERSION}/noarch/zabbix-release-latest-${ZABBIX_VERSION}.el${OS_VERSION}.noarch.rpm";;
		"7.2_debian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/debian/pool/main/z/zabbix-release/zabbix-release_latest_${ZABBIX_VERSION}+debian${OS_VERSION}_all.deb";;
		"7.2_raspbian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/raspbian/pool/main/z/zabbix-release/zabbix-release_latest_${ZABBIX_VERSION}+debian${OS_VERSION}_all.deb";;
		"7.2_rhel" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/rhel/${OS_VERSION}/noarch/zabbix-release-latest-${ZABBIX_VERSION}.el${OS_VERSION}.noarch.rpm";;
		"7.2_rocky" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/rocky/${OS_VERSION}/noarch/zabbix-release-latest-${ZABBIX_VERSION}.el${OS_VERSION}.noarch.rpm";;
		"7.2_ubuntu" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_${ZABBIX_VERSION}+ubuntu${OS_VERSION}.04_all.deb";;

		"7.0_almalinux" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/alma/${OS_VERSION}/x86_64/zabbix-release-latest-7.0.el${OS_VERSION}.noarch.rpm";;
		"7.0_debian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/debian/pool/main/z/zabbix-release/zabbix-release_latest_7.0+debian${OS_VERSION}_all.deb";;
		"7.0_raspbian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/raspbian/pool/main/z/zabbix-release/zabbix-release_latest_7.0+debian${OS_VERSION}_all.deb";;
		"7.0_rhel" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/rhel/${OS_VERSION}/x86_64/zabbix-release-latest-7.0.el${OS_VERSION}.noarch.rpm";;
		"7.0_rocky" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/rocky/${OS_VERSION}/x86_64/zabbix-release-latest-7.0.el${OS_VERSION}.noarch.rpm";;
		"7.0_ubuntu" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_7.0+ubuntu${OS_VERSION}.04_all.deb";;

		"6.0_almalinux" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/rhel/${OS_VERSION}/x86_64/zabbix-release-latest-6.0.el${OS_VERSION}.noarch.rpm";;
		"6.0_debian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/debian/pool/main/z/zabbix-release/zabbix-release_latest_6.0+debian${OS_VERSION}_all.deb";;
		"6.0_raspbian" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/raspbian/pool/main/z/zabbix-release/zabbix-release_latest_6.0+debian${OS_VERSION}_all.deb";;
		"6.0_rhel" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/rhel/${OS_VERSION}/x86_64/zabbix-release-latest-6.0.el${OS_VERSION}.noarch.rpm";;
		"6.0_rocky" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/rocky/${OS_VERSION}/x86_64/zabbix-release-latest-6.0.el${OS_VERSION}.noarch.rpm";;
		"6.0_ubuntu" ) local SRC="https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_6.0+ubuntu${OS_VERSION}.04_all.deb";;
	esac

	local FILE="$(basename "$SRC")"

	# We will use this directory as a working directory for source files that need downloaded.
	[ -d /opt/script-collection ] || mkdir -p /opt/script-collection

	if [ ! -e /opt/script-collection/$FILE ]; then
		wget $SRC -O /opt/script-collection/$FILE
		if [ $? -ne 0 ]; then
			echo "Failed to download $SRC" >&2
			exit 1
		fi

		if [ $(os_like_debian) -eq 1 ]; then
			dpkg -i /opt/script-collection/$FILE
			apt update
		elif [ $(os_like_rhel) -eq 1 ]; then
			yum_repo_excludepkg /etc/yum.repos.d/epel.repo "zabbix*"
			rpm -Uvh /opt/script-collection/$FILE
			dnf clean all
		else
			echo "Unable to install $_FILE, unsupported OS [ $OS ] version [ $OSVERSIONMAJ ]" >&2
		fi
	fi
}
##
# Use sed to set a line in a config file
#
# If the target line does not exist, it will simply get appended to the end
#
# Arguments:
#   $1 Line match
#   $2 Line replace
#   $3 filename
#
# Example:
#   setconfigfile_orappend "^Password=.*" "Password=1234" "/etc/myapp/myapp.conf"
#
#
# CHANGELOG:
#   2025.04.10 - Escape '?' characters in the sed search
function setconfigfile_orappend() {
  # Swap '/' with '\/' since sed here uses '/' as the delimiter
  # Additionally, '?' characters in the SED search need escaped
  SED_SEARCH="$(echo "$1" | sed 's:/:\\/:g' | sed 's:?:\\\?:g')"
  SED_REPLACE="$(echo "$2" | sed 's:/:\\/:g')"
  GREP_SEARCH="$1"
  GREP_REPLACE="$2"
  FILENAME="$3"

  if grep -Eq "$GREP_SEARCH" "$FILENAME"; then
    if [ "$OSFAMILY" == "bsd" ]; then
      sed -i '' "s/$SED_SEARCH/$SED_REPLACE/" "$FILENAME"
    else
      sed -i "s/$SED_SEARCH/$SED_REPLACE/" "$FILENAME"
    fi
  else
    echo "$GREP_REPLACE" >> "$FILENAME"
  fi
}
##
# Prompt user for a text response
#
# Arguments:
#   --default="..."   Default text to use if no response is given
#
# Returns:
#   text as entered by user
#
function prompt_text() {
	local DEFAULT=""
	local PROMPT="Enter some text"
	local RESPONSE=""

	while [ $# -ge 1 ]; do
		case $1 in
			--default=*) DEFAULT="${1#*=}";;
			*) PROMPT="$1";;
		esac
		shift
	done

	echo "$PROMPT" >&2
	echo -n '> : ' >&2
	read RESPONSE
	if [ "$RESPONSE" == "" ]; then
		echo "$DEFAULT"
	else
		echo "$RESPONSE"
	fi
}
##
# Print a header message
#
# CHANGELOG:
#   2025.11.09 - Port from _common to bz_eval_tui
#   2024.12.25 - Initial version
#
function print_header() {
	local header="$1"
	echo "================================================================================"
	printf "%*s\n" $(((${#header}+80)/2)) "$header"
    echo ""
}

# Variable setup
ZABBIX_AGENT_CONFIGURATION="/etc/zabbix/zabbix_agent2.conf"
ZABBIX_AGENT_CONFIGURATION_EXTRAS="/etc/zabbix/zabbix_agent2.d"

function usage() {
  cat >&2 <<EOD
Usage: $0 [options]

Options:
    --noninteractive  - Run in non-interactive mode, (will not ask for prompts)
    --version=<string> - Version of Zabbix to install (5.0|6.0|7.0|8.0|latest) DEFAULT=latest
    --server=<string> - Hostname or IP of Zabbix server (optional unless non-interactive)
    --hostname=<string> - Hostname of local device for matching with a Zabbix host entry (optional unless non-interactive)

Please ensure to run this script as root (or at least with sudo)

Generated with info from
https://www.zabbix.com/download?zabbix=7.0&os_distribution=debian&os_version=12&components=agent_2&db=&ws=
EOD
  exit 1
}

# Parse arguments
NONINTERACTIVE=0
VERSION="latest"
ZABBIX_SERVER=""
ZABBIX_AGENT_HOSTNAME=""
while [ "$#" -gt 0 ]; do
	case "$1" in
		--noninteractive) NONINTERACTIVE=1;;
		--version=*|--version)
			[ "$1" == "--version" ] && shift 1 && VERSION="$1" || VERSION="${1#*=}"
			[ "${VERSION:0:1}" == "'" ] && [ "${VERSION:0-1}" == "'" ] && VERSION="${VERSION:1:-1}"
			[ "${VERSION:0:1}" == '"' ] && [ "${VERSION:0-1}" == '"' ] && VERSION="${VERSION:1:-1}"
			;;
		--server=*|--server)
			[ "$1" == "--server" ] && shift 1 && ZABBIX_SERVER="$1" || ZABBIX_SERVER="${1#*=}"
			[ "${ZABBIX_SERVER:0:1}" == "'" ] && [ "${ZABBIX_SERVER:0-1}" == "'" ] && ZABBIX_SERVER="${ZABBIX_SERVER:1:-1}"
			[ "${ZABBIX_SERVER:0:1}" == '"' ] && [ "${ZABBIX_SERVER:0-1}" == '"' ] && ZABBIX_SERVER="${ZABBIX_SERVER:1:-1}"
			;;
		--hostname=*|--hostname)
			[ "$1" == "--hostname" ] && shift 1 && ZABBIX_AGENT_HOSTNAME="$1" || ZABBIX_AGENT_HOSTNAME="${1#*=}"
			[ "${ZABBIX_AGENT_HOSTNAME:0:1}" == "'" ] && [ "${ZABBIX_AGENT_HOSTNAME:0-1}" == "'" ] && ZABBIX_AGENT_HOSTNAME="${ZABBIX_AGENT_HOSTNAME:1:-1}"
			[ "${ZABBIX_AGENT_HOSTNAME:0:1}" == '"' ] && [ "${ZABBIX_AGENT_HOSTNAME:0-1}" == '"' ] && ZABBIX_AGENT_HOSTNAME="${ZABBIX_AGENT_HOSTNAME:1:-1}"
			;;
		-h|--help) usage;;
		*) echo "Unknown argument: $1" >&2; usage;;
	esac
	shift 1
done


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
