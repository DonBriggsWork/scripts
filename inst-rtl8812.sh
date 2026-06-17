#!/bin/bash
# Generation Date: 2026-05-20

##
# @file inst-rtl8812au.sh
# @brief Installs the RTL8812AU driver for ALFA AWUS036ACH on Xubuntu 26.04.
# @details Automates dependencies, pulls the aircrack-ng repository, 
#          and sets up the module via DKMS for automatic kernel updates.
##

# $EUID is a system environment variable representing the Effective User ID.
# A value of 0 indicates the script is running with root/sudo privileges.
if [ "$EUID" -ne 0 ]; then
    echo "[!] Root privileges required. Rerunning with sudo..."
    exec sudo "$0" "$@"
fi

# $SUDO_USER contains the username of the account that invoked sudo.
# This ensures user-space operations are isolated from root ownership.
REAL_USER="${SUDO_USER:-$USER}"
WORK_DIR="/tmp/rtl8812au_build"

##
# @function verify_step
# @brief Checks the exit status of the previous command.
# @param $1 The exit code ($?) of the completed process.
# @param $2 Text string identifying the operation being evaluated.
##
verify_step() {
    if [ "$1" -eq 0 ]; then
        echo "[PASS] $2"
    else
        echo "[FAIL] $2"
        read -p "An error occurred. Do you want to continue? (y/N): " ans
        if [[ ! "$ans" =~ ^[yY](e[sS])?$ ]]; then
            echo "Execution aborted."
            exit 1
        fi
    fi
}

echo "=== Initializing RTL8812AU Driver Installation ==="

# Step 1: Sync package lists
apt update
verify_step "$?" "Package list synchronization"

# Step 2: Install toolchain and dkms (Native APT utilities only)
apt install -y build-essential dkms git linux-headers-$(uname -r) iw
verify_step "$?" "Dependencies installation"

# Step 3: Clear existing build directories to avoid collisions
if [ -d "$WORK_DIR" ]; then
    rm -rf "$WORK_DIR"
fi

# Step 4: Clone the aircrack-ng repository using normal user privileges
sudo -u "$REAL_USER" git clone https://github.com/aircrack-ng/rtl8812au.git "$WORK_DIR"
verify_step "$?" "Repository cloning"

# Step 5: Execute build and DKMS registration
cd "$WORK_DIR" || exit 1
make dkms_install
verify_step "$?" "DKMS module compilation and installation"

# Step 6: Clean up temporary files
rm -rf "$WORK_DIR"

echo "[SUCCESS] Installation complete. Re-plug your ALFA AWUS036ACH adapter."