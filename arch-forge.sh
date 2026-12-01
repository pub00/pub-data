#!/bin/bash

# ==============================================================================
# arch-forge - Post-Install Setup Forge for Arch Linux
# Forges your fresh Arch into a battle-ready workstation.
# Audio | GPU | Media | Virtualization | Desktop | Hardware | Tools | Gaming
# ==============================================================================

# --- Colors & UI ---
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color
BOLD='\033[1m'
DIM='\033[2m'

# --- State Tracking ---
STATE_FILE="$HOME/.forge_completed"

is_completed() {
    local opt_id="$1"
    [ -f "$STATE_FILE" ] && grep -q "^$opt_id$" "$STATE_FILE"
}

mark_completed() {
    local opt_id="$1"
    touch "$STATE_FILE" 2>/dev/null
    if [ -f "$STATE_FILE" ] && ! grep -q "^$opt_id$" "$STATE_FILE"; then
        echo "$opt_id" >> "$STATE_FILE" 2>/dev/null
    fi
}

get_status() {
    local opt_id="$1"
    if is_completed "$opt_id"; then
        echo -e " ${GREEN}[✓ INSTALLED]${NC}"
    else
        echo ""
    fi
}

# --- Script Location & Init Variables ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
LAUNCH_DIR="$(pwd)"

# --- Helper Functions ---

msg() {
    echo -e "\n${BLUE}${BOLD}[FORGE]${NC} ${CYAN}$1${NC}"
}

success() {
    echo -e "${GREEN}${BOLD}[SUCCESS]${NC} $1"
}

warn() {
    echo -e "${YELLOW}${BOLD}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}${BOLD}[ERROR]${NC} $1"
    exit 1
}

run_cmd() {
    echo -e "${CYAN}Executing: ${BOLD}$1${NC}"
    eval "$1"
}

brief() {
    echo -e "\n${MAGENTA}${BOLD}>> WHY:${NC} ${DIM}$1${NC}"
}

wait_step() {
    echo -e "\n${YELLOW}>> Press [Enter] to continue to the next step...${NC}"
    read -r
}

check_success() {
    if [ $? -eq 0 ]; then
        success "$1 finished successfully."
    else
        warn "$1 may have failed."
        echo -e "Do you want to [r]etry, [i]gnore, or [a]bort?"
        read -p "(r/i/a): " choice
        case $choice in
            r) return 1 ;;
            i) return 0 ;;
            *) exit 1 ;;
        esac
    fi
}

section_header() {
    echo ""
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "   ${BOLD}$1${NC}"
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo ""
}

# --- Configure global Git settings once after git is available ---
configure_git_once() {
    if ! command -v git &> /dev/null || is_completed "git_config"; then
        return 0
    fi

    msg "Configuring global Git settings (one-time setup)"
    brief "Sets your global Git identity and default branch name once after Git is installed."
    echo ""

    if run_cmd 'git config --global user.name "someone"' && \
       run_cmd 'git config --global user.email "someone@citadel.com"' && \
       run_cmd 'git config --global init.defaultBranch main'; then
        mark_completed "git_config"
        success "Global Git settings configured."
    else
        warn "Failed to configure global Git settings."
    fi
}

# --- Ensure yay, git, and base-devel are installed ---
ensure_yay() {
    if command -v yay &> /dev/null; then
        configure_git_once
        return 0
    fi

    msg "Installing base development tools and yay (AUR helper)"
    brief "base-devel and git are required to build yay from source.
       yay is the AUR helper required to install community packages."
    echo ""

    run_cmd "sudo pacman -S --needed --noconfirm base-devel git"
    check_success "Build tools installation"
    configure_git_once

    msg "Building and installing yay from source..."
    run_cmd "git clone https://aur.archlinux.org/yay.git /tmp/yay-build"
    run_cmd "cd /tmp/yay-build && makepkg -si --noconfirm"
    run_cmd "rm -rf /tmp/yay-build"
    check_success "yay installation"
    wait_step
}

# --- Initialization ---
clear
echo -e "${BLUE}${BOLD}============================================================${NC}"
echo -e "          ${BOLD}arch-forge :: Initial Checks & Setup${NC}"
echo -e "${BLUE}${BOLD}============================================================${NC}\n"

# --- Internet Check ---
if ! ping -c 1 google.com &> /dev/null; then
    error "No internet connection detected. Please connect and try again."
fi

echo -e "Press [Enter] to proceed to the main menu..."
read -r

# ==============================================================================
# MAIN MENU
# ==============================================================================

show_menu() {
    clear
    echo -e "${BLUE}${BOLD}"
    echo "============================================================"
    echo "          arch-forge :: Post-Install Setup Forge            "
    echo "============================================================"
    echo -e "${NC}"

    # ── Custom Tools (FIRST — YAY is needed by other sections) ──
    echo -e "  ${BLUE}${BOLD}🛠  TOOLS & MANAGERS${NC}"
    echo -e "  ${CYAN}1)${NC}  Install Useful Tools (Chrome, Firefox, Obsidian, etc.)$(get_status "tools")"
    echo -e "  ${CYAN}2)${NC}  Install Secure Manager (from pub00/pub-data)$(get_status "secure_manager")"
    echo -e "  ${CYAN}3)${NC}  Install G-Manager (from pub00/pub-data)$(get_status "g_manager")"
    echo -e "  ${CYAN}4)${NC}  Install Git Helper (from pub00/pub-data)$(get_status "git_helper")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── Audio & Sound ──
    echo -e "  ${BLUE}${BOLD}🔊 AUDIO & SOUND${NC}"
    echo -e "  ${CYAN}5)${NC}  Install Audio (PipeWire + PulseAudio)$(get_status "audio")"
    echo -e "  ${CYAN}6)${NC}  Audio Production (Audacity + EasyEffects)$(get_status "audio_production")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── GPU & Display ──
    echo -e "  ${BLUE}${BOLD}🎮 GPU & DISPLAY DRIVERS${NC}"
    echo -e "  ${CYAN}7)${NC}  Install AMD GPU Drivers (Radeon / Vulkan)$(get_status "amd_gpu")"
    echo -e "  ${CYAN}8)${NC}  Install NVIDIA GPU Driver (GTX970M / Legacy)$(get_status "nvidia")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── Media & Production ──
    echo -e "  ${BLUE}${BOLD}🎬 MEDIA & PRODUCTION${NC}"
    echo -e "  ${CYAN}9)${NC}  Install VLC Media Player (Hardware Accelerated)$(get_status "vlc")"
    echo -e "  ${CYAN}10)${NC} Install OBS Studio (Recording & Streaming)$(get_status "obs_studio")"
    echo -e "  ${CYAN}11)${NC} Setup Webcam (v4l-utils + guvcview)$(get_status "webcam")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── Virtualization ──
    echo -e "  ${BLUE}${BOLD}💻 VIRTUALIZATION${NC}"
    echo -e "  ${CYAN}12)${NC} Setup QEMU / KVM (virt-manager)$(get_status "qemu_kvm")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── Desktop & Customization ──
    echo -e "  ${BLUE}${BOLD}🖥  DESKTOP & CUSTOMIZATION${NC}"
    echo -e "  ${CYAN}13)${NC} Apply Arabic System Font (Noto Naskh Arabic)$(get_status "arabic_font")"
    echo -e "  ${CYAN}14)${NC} Download Wallpapers (from GitHub bg/ folder)$(get_status "wallpapers")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── Hardware & Devices ──
    echo -e "  ${BLUE}${BOLD}🔌 HARDWARE & DEVICES${NC}"
    echo -e "  ${CYAN}15)${NC} Setup Bluetooth (bluez + bluetoothctl)$(get_status "bluetooth")"
    echo -e "  ${CYAN}16)${NC} Test Flash Drive (f3)$(get_status "f3_test")"
    echo -e "  ${CYAN}17)${NC} Setup MTP Phone Connection (libmtp + gvfs-mtp)$(get_status "mtp_phone")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── Gaming ──
    echo -e "  ${BLUE}${BOLD}🕹  GAMING${NC}"
    echo -e "  ${CYAN}18)${NC} Install Gaming Tools (Lutris, Wine, MangoHud)$(get_status "gaming")"

    echo -e "  ${MAGENTA}────────────────────────────────────────────${NC}"

    # ── Security & Verification ──
    echo -e "  ${BLUE}${BOLD}🛡  SECURITY & VERIFICATION${NC}"
    echo -e "  ${CYAN}19)${NC} Verify Downloaded Media (Header + Container + ClamAV)"

    echo -e "  ${MAGENTA}════════════════════════════════════════════${NC}"
    echo -e "  ${YELLOW}20)${NC} Quick Reference (Useful Commands)"
    echo -e "  ${RED}21)${NC} Exit"
    echo ""
    read -p "Select an option [1-21]: " opt
}

# ==============================================================================
# SECTION 1: AUDIO (PipeWire - Universal)
# ==============================================================================

install_audio() {
    section_header "SECTION 1: AUDIO SETUP (PipeWire)"

    # --- Step 1: Install PipeWire stack ---
    msg "Step 1: Installing PipeWire, PulseAudio compatibility, and ALSA utilities"
    brief "PipeWire is the modern audio server for Linux.
       pipewire-pulse provides PulseAudio compatibility.
       WirePlumber is the session manager for routing audio streams.
       alsa-utils provides mixer utilities (alsamixer)."
    echo ""
    run_cmd "sudo pacman -S --noconfirm pipewire pipewire-pulse wireplumber alsa-utils"
    check_success "PipeWire installation"
    wait_step

    # --- Step 2: Enable PipeWire services ---
    msg "Step 2: Enabling PipeWire user services"
    brief "Enabling pipewire, pipewire-pulse, and wireplumber for your user session."
    echo ""
    run_cmd "systemctl --user enable --now pipewire pipewire-pulse wireplumber"
    check_success "PipeWire services"
    wait_step

    # --- Step 3: Install pavucontrol ---
    msg "Step 3: Installing Volume Control (pavucontrol)"
    brief "pavucontrol is the graphical volume control mixer."
    echo ""
    run_cmd "sudo pacman -S --noconfirm pavucontrol"
    check_success "pavucontrol installation"
    wait_step

    # --- Step 4: Verify ---
    msg "Step 4: Verifying audio stack"
    echo ""
    run_cmd "pactl info"
    check_success "Audio verification"
    wait_step

    mark_completed "audio"
    success "Audio setup complete! Your system now uses PipeWire."
}

# ==============================================================================
# SECTION 2: AMD GPU DRIVERS (HP EliteBook 845 G9 / Radeon)
# ==============================================================================

install_amd_gpu() {
    section_header "SECTION 2: AMD GPU DRIVERS (Radeon / Vulkan)"

    msg "Step 1: Enabling [multilib] repository"
    brief "multilib provides 32-bit graphics libraries (lib32-mesa, lib32-vulkan-radeon)
       required for games and 32-bit apps."
    echo ""

    if grep -q "^\[multilib\]" /etc/pacman.conf; then
        success "[multilib] is already enabled."
    else
        warn "Uncommenting [multilib] in /etc/pacman.conf..."
        run_cmd "sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf"
        check_success "Enable multilib"
    fi
    wait_step

    msg "Step 2: Syncing package databases"
    run_cmd "sudo pacman -Syu --noconfirm"
    check_success "System update"
    wait_step

    msg "Step 3: Installing AMD open-source drivers and Vulkan"
    brief "xf86-video-amdgpu = X.org AMDGPU driver.
       mesa & lib32-mesa = OpenGL drivers (64 & 32 bit).
       vulkan-radeon & lib32-vulkan-radeon = Vulkan drivers for AMD RADV."
    echo ""
    run_cmd "sudo pacman -S --noconfirm xf86-video-amdgpu mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon"
    check_success "AMD GPU driver installation"
    wait_step

    mark_completed "amd_gpu"
    success "AMD GPU driver setup complete!"
}

# ==============================================================================
# SECTION 3: NVIDIA DRIVER (MSI GTX970M / Legacy NVIDIA)
# ==============================================================================

install_nvidia() {
    section_header "SECTION 3: NVIDIA DRIVER INSTALLATION (MSI / GTX970M)"

    ensure_yay

    msg "Step 1: Enabling [multilib] repository"
    if grep -q "^\[multilib\]" /etc/pacman.conf; then
        success "[multilib] is already enabled."
    else
        warn "Uncommenting [multilib] in /etc/pacman.conf..."
        run_cmd "sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf"
        check_success "Enable multilib"
    fi
    wait_step

    msg "Step 2: Full system update"
    run_cmd "sudo pacman -Syu --noconfirm"
    check_success "System update"
    wait_step

    msg "Step 3: Installing Linux kernel headers"
    run_cmd "sudo pacman -S --noconfirm linux-headers"
    check_success "linux-headers"
    wait_step

    msg "Step 4: Installing NVIDIA 580xx driver (DKMS) from AUR"
    warn "This will compile NVIDIA DKMS modules from source."
    wait_step
    run_cmd "yay -S nvidia-580xx-dkms nvidia-580xx-utils nvidia-580xx-settings lib32-nvidia-580xx-utils nvidia-prime"
    check_success "NVIDIA 580xx driver"
    wait_step

    msg "Step 5: Verifying DKMS module status"
    run_cmd "dkms status"
    echo ""
    run_cmd "lspci -k | grep -A 2 -E '(VGA|3D|Display)'"
    check_success "DKMS verification"
    wait_step

    mark_completed "nvidia"
    success "NVIDIA driver setup complete!"
}



# ==============================================================================
# SECTION 5: USEFUL TOOLS
# ==============================================================================

install_tools() {
    section_header "SECTION 5: USEFUL TOOLS"

    ensure_yay

    # Helper function to smartly install a package if it's not already installed
    smart_install() {
        local pkg="$1"
        local manager="$2" # "pacman" or "yay"
        local custom_cmd="$3" # Optional: Custom command to install

        # Check if the package is already installed
        if pacman -Qq "$pkg" &> /dev/null; then
            echo -e " ${GREEN}[✓]${NC} $pkg is already installed. Skipping."
        else
            echo -e " ${CYAN}[+]${NC} Installing $pkg..."
            if [ -n "$custom_cmd" ]; then
                run_cmd "$custom_cmd"
            elif [ "$manager" = "pacman" ]; then
                run_cmd "sudo pacman -S --noconfirm $pkg"
            elif [ "$manager" = "yay" ]; then
                # Some yay packages might prompt, so --noconfirm is used to automate
                run_cmd "yay -S --noconfirm $pkg"
            else
                warn "Unknown package manager: $manager for $pkg"
                return 1
            fi
            check_success "$pkg"
        fi
    }

    msg "Checking and installing Useful Tools..."

    # --- Official Repositories (pacman) ---
    smart_install "less" "pacman"
    smart_install "unzip" "pacman"
    smart_install "xarchiver" "pacman"
    smart_install "7zip" "pacman"
    smart_install "libheif" "pacman"
    smart_install "firefox" "pacman"
    smart_install "inkscape" "pacman"
    smart_install "htop" "pacman"
    smart_install "btop" "pacman"
    smart_install "fastfetch" "pacman"
    smart_install "dmidecode" "pacman"
    smart_install "obsidian" "pacman"

    # --- AUR Packages (yay) ---
    smart_install "google-chrome" "yay"
    smart_install "bibata-cursor-theme" "yay"
    smart_install "antigravity" "yay"

    # Example of adding a custom tool in the future:
    # smart_install "my-custom-tool" "custom" "curl -sS https://example.com/install.sh | bash"

    wait_step

    mark_completed "tools"
    success "All useful tools are installed!"
}



# ==============================================================================
# SECTION 7: SECURE MANAGER (FROM PUB00/PUB-DATA)
# ==============================================================================

install_secure_manager() {
    section_header "SECTION 7: SECURE MANAGER INSTALLATION"

    msg "Step 1: Preparing secure_manager directory in /usr/local/lib"
    run_cmd "sudo mkdir -p /usr/local/lib/secure_manager"
    check_success "Directory creation"
    wait_step

    msg "Step 2: Downloading Secure Manager files from GitHub (pub00/pub-data)"
    local REPO_BASE="https://raw.githubusercontent.com/pub00/pub-data/main/secure_manager"

    local FILES=(
        "README.md"
        "secure_manager.sh"
        "icons/decrypted.png"
        "icons/encrypted.png"
        "lib/backup.sh"
        "lib/config.sh"
        "lib/guard.sh"
        "lib/ui.sh"
        "lib/utils.sh"
        "lib/vault.sh"
    )

    for f in "${FILES[@]}"; do
        run_cmd "sudo curl -fsSL --create-dirs -o \"/usr/local/lib/secure_manager/$f\" \"$REPO_BASE/$f\""
    done
    check_success "Download files"
    wait_step

    msg "Step 3: Making script executable and creating symlink"
    run_cmd "sudo chmod -R u+rwX,go+rX /usr/local/lib/secure_manager"
    run_cmd "sudo chmod +x /usr/local/lib/secure_manager/secure_manager.sh"
    run_cmd "sudo ln -sf /usr/local/lib/secure_manager/secure_manager.sh /usr/local/bin/secmgr"
    check_success "Permissions and symlink"
    wait_step

    mark_completed "secure_manager"
    success "Secure Manager installed successfully! You can run it with: secmgr"
}

# ==============================================================================
# SECTION 8: G-MANAGER INSTALLATION (FROM PUB00/PUB-DATA)
# ==============================================================================

install_g_manager() {
    section_header "SECTION 8: G-MANAGER INSTALLATION"

    msg "Step 1: Preparing G-manager directory in /usr/local/lib"
    run_cmd "sudo mkdir -p /usr/local/lib/G-manager"
    check_success "Directory creation"
    wait_step

    msg "Step 2: Downloading G-manager files from GitHub (pub00/pub-data)"
    local REPO_BASE="https://raw.githubusercontent.com/pub00/pub-data/main/G-manager"

    local FILES=(
        "README.md"
        "TROUBLESHOOTING.md"
        "g_manager.sh"
        "lib/config.sh"
        "lib/core.sh"
        "lib/ui.sh"
    )

    for f in "${FILES[@]}"; do
        run_cmd "sudo curl -fsSL --create-dirs -o \"/usr/local/lib/G-manager/$f\" \"$REPO_BASE/$f\""
    done
    check_success "Download files"
    wait_step

    msg "Step 3: Making script executable and creating symlink"
    run_cmd "sudo chmod -R u+rwX,go+rX /usr/local/lib/G-manager"
    run_cmd "sudo chmod +x /usr/local/lib/G-manager/g_manager.sh"
    run_cmd "sudo ln -sf /usr/local/lib/G-manager/g_manager.sh /usr/local/bin/a3ctl"
    check_success "Permissions and symlink"
    wait_step

    mark_completed "g_manager"
    success "G-manager installed successfully! You can run it with: a3ctl"
}

# ==============================================================================
# SECTION 9: GIT HELPER INSTALLATION (FROM PUB00/PUB-DATA)
# ==============================================================================

install_git_helper() {
    section_header "SECTION 9: GIT HELPER INSTALLATION"

    msg "Step 1: Preparing git_helper directory in /usr/local/lib"
    run_cmd "sudo mkdir -p /usr/local/lib/git_helper"
    check_success "Directory creation"
    wait_step

    msg "Step 2: Downloading Git Helper files from GitHub (pub00/pub-data)"
    local REPO_BASE="https://raw.githubusercontent.com/pub00/pub-data/main/git_helper"

    local FILES=(
        "git_helper.sh"
        "lib/config.sh"
        "lib/core.sh"
        "lib/ui.sh"
    )

    for f in "${FILES[@]}"; do
        run_cmd "sudo curl -fsSL --create-dirs -o \"/usr/local/lib/git_helper/$f\" \"$REPO_BASE/$f\""
    done
    check_success "Download files"
    wait_step

    msg "Step 3: Making script executable and creating symlink"
    run_cmd "sudo chmod -R u+rwX,go+rX /usr/local/lib/git_helper"
    run_cmd "sudo chmod +x /usr/local/lib/git_helper/git_helper.sh"
    run_cmd "sudo ln -sf /usr/local/lib/git_helper/git_helper.sh /usr/local/bin/gith"
    check_success "Permissions and symlink"
    wait_step

    mark_completed "git_helper"
    success "Git Helper installed successfully! You can run it with: gith"
}

# ==============================================================================
# ==============================================================================
# SECTION 10: DOWNLOAD WALLPAPERS (FROM GITHUB)
# ==============================================================================

download_wallpapers() {
    section_header "SECTION 10: DOWNLOAD WALLPAPERS"

    local BG_DIR="$HOME/bg"
    local REPO_URL="https://github.com/pub00/pub-data.git"
    local TMP_DIR="/tmp/pub-data-bg-setup"

    msg "Step 1: Downloading repository to temporary directory"
    brief "Cloning repository to fetch the complete bg/ folder"
    run_cmd "rm -rf $TMP_DIR"
    run_cmd "git clone --depth 1 $REPO_URL $TMP_DIR"
    check_success "Repository download"
    wait_step

    msg "Step 2: Preparing destination directory ($BG_DIR)"
    run_cmd "mkdir -p $BG_DIR"
    check_success "Directory creation"
    wait_step

    msg "Step 3: Copying files and filtering out non-images"
    brief "Moving files to $BG_DIR and dynamically removing anything that isn't a valid image."
    
    if [ -d "$TMP_DIR/bg" ]; then
        # Copy everything from the bg folder to the destination
        run_cmd "cp -a $TMP_DIR/bg/* $BG_DIR/ 2>/dev/null || true"
        
        echo -e "${CYAN}Verifying files...${NC}"
        # Iterate over all files in the destination directory
        local found_images=false
        for f in "$BG_DIR"/*; do
            # Skip if it's not a regular file or if glob matches nothing
            [ ! -f "$f" ] && continue
            
            # Check mime-type using the 'file' command
            if ! file --mime-type "$f" | grep -q "image/"; then
                warn "Removed non-image file: $(basename "$f")"
                rm -f "$f"
            else
                found_images=true
            fi
        done
        
        if [ "$found_images" = false ]; then
            warn "No valid images found in the downloaded files."
        fi
        check_success "File verification and filtering"
    else
        error "Could not find 'bg' directory in the repository!"
    fi
    wait_step

    msg "Step 4: Cleaning up temporary files"
    run_cmd "rm -rf $TMP_DIR"
    
    mark_completed "wallpapers"
    success "Wallpapers downloaded and verified successfully in ~/bg/!"
}

# ==============================================================================
# SECTION 11: APPLY ARABIC SYSTEM FONT
# ==============================================================================

apply_arabic_font() {
    section_header "SECTION 11: APPLY ARABIC SYSTEM FONT"

    msg "Step 1: Checking if 'Noto Naskh Arabic' is installed"
    if ! fc-list | grep -iq "Noto Naskh Arabic"; then
        error "Font 'Noto Naskh Arabic' is not installed! Install it with: sudo pacman -S noto-fonts noto-fonts-extra"
        return 1
    fi
    success "Font found."
    wait_step

    msg "Step 2: Creating fontconfig configuration"
    local FONTCONF_DIR="$HOME/.config/fontconfig"
    local FONTCONF_FILE="$FONTCONF_DIR/fonts.conf"

    run_cmd "mkdir -p $FONTCONF_DIR"
    
    echo -e "${CYAN}Creating $FONTCONF_FILE...${NC}"
    cat << 'EOF' > "$FONTCONF_FILE"
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>

  <!-- 
    المنطق هنا يعتمد على توجيه النظام عندما يطلب المتصفح أو الواجهة 
    خطاً عاماً (مثل sans-serif). نحن نجبر النظام على وضع خطنا 
    في أعلى قائمة الأولويات (prefer).
  -->

  <!-- الخط الافتراضي للواجهات والتصفح (Sans-serif) -->
  <alias>
    <family>sans-serif</family>
    <prefer>
      <!--  <family>Noto Kufi Arabic</family>  -->
      <!-- إذا أردت التجربة لاحقاً، استبدل السطر أعلاه بـ: -->
     <family>Noto Naskh Arabic</family>
    </prefer>
  </alias>

  <!-- الخط الافتراضي للنصوص الكلاسيكية (Serif) -->
  <alias>
    <family>serif</family>
    <prefer>
     <!--  <family>Noto Kufi Arabic</family>  -->
      <!-- ونفس الشيء هنا إذا أردت التبديل -->
      <family>Noto Naskh Arabic</family>
    </prefer>
  </alias>

</fontconfig>
EOF
    check_success "fonts.conf creation"
    wait_step

    msg "Step 3: Rebuilding font cache"
    run_cmd "fc-cache -f -v"
    check_success "Font cache rebuild"
    wait_step

    msg "Step 4: Verifying default Arabic font"
    run_cmd "fc-match :lang=ar"
    echo ""
    
    mark_completed "arabic_font"
    success "Arabic system font successfully set to Noto Naskh Arabic!"
}

# ==============================================================================
# SECTION 12: WEBCAM SETUP (v4l-utils + guvcview)
# ==============================================================================

setup_webcam() {
    section_header "SECTION 12: WEBCAM SETUP"

    # --- Step 1: Install camera utilities ---
    msg "Step 1: Installing Video4Linux utilities (v4l-utils)"
    brief "v4l-utils provides v4l2-ctl for diagnosing and controlling
       webcam devices under Linux (Video4Linux2 framework)."
    echo ""
    run_cmd "sudo pacman -S --noconfirm v4l-utils"
    check_success "v4l-utils installation"
    wait_step

    # --- Step 2: Detect camera devices ---
    msg "Step 2: Detecting webcam devices"
    brief "Listing all Video4Linux devices to identify your camera.
       A single camera may register multiple /dev/video* nodes
       (main stream, metadata, IR sensor, etc.)."
    echo ""
    if ls /dev/video* &>/dev/null; then
        success "Video devices found:"
        run_cmd "ls /dev/video*"
        echo ""
        run_cmd "v4l2-ctl --list-devices"
    else
        warn "No video devices found (/dev/video*). Camera may not be connected or recognized."
    fi
    wait_step

    # --- Step 3: Show primary camera formats ---
    msg "Step 3: Identifying primary camera stream"
    brief "Checking /dev/video0 for supported formats and resolutions.
       The device that lists MJPEG/YUYV formats with real resolutions
       is the actual video stream."
    echo ""
    if [ -e /dev/video0 ]; then
        run_cmd "v4l2-ctl --list-formats-ext -d /dev/video0"
    else
        warn "/dev/video0 not found. Skipping format check."
    fi
    wait_step

    # --- Step 4: Install guvcview ---
    msg "Step 4: Installing guvcview (GTK+ UVC Viewer)"
    brief "guvcview is a lightweight webcam viewer and capture tool.
       Lets you preview the camera feed, adjust settings, and take photos/videos."
    echo ""
    run_cmd "sudo pacman -S --noconfirm guvcview"
    check_success "guvcview installation"
    wait_step

    # --- Step 5: Privacy tips ---
    msg "Step 5: Camera Privacy & Monitoring Tips"
    echo ""
    echo -e "  ${BOLD}Check who is using the camera right now:${NC}"
    echo -e "  ${CYAN}  sudo fuser -v /dev/video0${NC}"
    echo ""
    echo -e "  ${BOLD}Quick test - open camera preview:${NC}"
    echo -e "  ${CYAN}  guvcview${NC}"
    echo ""
    echo -e "  ${BOLD}Disable camera temporarily (until reboot):${NC}"
    echo -e "  ${CYAN}  sudo modprobe -r uvcvideo${NC}"
    echo ""
    echo -e "  ${BOLD}Re-enable camera:${NC}"
    echo -e "  ${CYAN}  sudo modprobe uvcvideo${NC}"
    echo ""
    wait_step

    mark_completed "webcam"
    success "Webcam setup complete! Run 'guvcview' to preview your camera."
}

# ==============================================================================
# SECTION 13: VLC MEDIA PLAYER (HARDWARE ACCELERATED)
# ==============================================================================

install_vlc() {
    section_header "SECTION 13: VLC MEDIA PLAYER (HARDWARE ACCELERATED)"

    # --- Step 1: Detect GPU vendor ---
    msg "Step 1: Detecting GPU type for hardware acceleration"
    brief "Identifying whether your GPU is AMD or Intel to install
       the correct VA-API driver for hardware video decoding."
    echo ""

    local GPU_VENDOR="unknown"
    if lspci | grep -iE 'VGA|Display' | grep -iq 'AMD\|Radeon'; then
        GPU_VENDOR="amd"
        success "Detected AMD GPU"
    elif lspci | grep -iE 'VGA|Display' | grep -iq 'Intel'; then
        GPU_VENDOR="intel"
        success "Detected Intel GPU"
    else
        warn "Could not auto-detect GPU vendor. Will install base packages only."
    fi
    wait_step

    # --- Step 2: Install VA-API driver based on GPU ---
    msg "Step 2: Installing VA-API driver for hardware video decoding"
    echo ""

    case $GPU_VENDOR in
        amd)
            brief "AMD GPUs use Mesa's built-in VA-API support.
       libva-utils provides 'vainfo' to verify VA-API functionality.
       radeontop lets you monitor GPU activity (including VCN/video engine)."
            echo ""
            run_cmd "sudo pacman -S --noconfirm libva-utils radeontop"
            check_success "AMD VA-API utilities"
            ;;
        intel)
            brief "Intel GPUs need dedicated VA-API drivers:
       libva-intel-driver = older Intel GPUs (up to Coffee Lake).
       intel-media-driver = newer Intel GPUs (Broadwell+).
       libvdpau = VDPAU compatibility layer."
            echo ""
            run_cmd "sudo pacman -S --noconfirm libva-utils libva-intel-driver intel-media-driver libvdpau"
            check_success "Intel VA-API drivers"
            ;;
        *)
            brief "Installing libva-utils only. You may need to manually install
       the correct VA-API driver for your GPU."
            echo ""
            run_cmd "sudo pacman -S --noconfirm libva-utils"
            check_success "VA-API base utilities"
            ;;
    esac
    wait_step

    # --- Step 3: Verify VA-API ---
    msg "Step 3: Verifying VA-API support"
    brief "Running 'vainfo' to confirm hardware video decoding is active.
       You should see supported profiles like H.264, HEVC, VP9, AV1."
    echo ""
    run_cmd "vainfo"
    check_success "VA-API verification"
    wait_step

    # --- Step 4: Install VLC ---
    msg "Step 4: Installing VLC media player"
    brief "VLC is a free, open-source multimedia player that supports
       virtually every audio and video format."
    echo ""
    run_cmd "sudo pacman -S --noconfirm vlc"
    check_success "VLC installation"
    wait_step

    # --- Step 5: Install FFmpeg plugin for VA-API in VLC ---
    msg "Step 5: Installing VLC FFmpeg plugin (VA-API hardware decoding)"
    brief "vlc-plugin-ffmpeg contains the VA-API output plugins:
       libvaapi_drm_plugin.so and libvaapi_plugin.so
       Without this, VLC cannot use GPU hardware decoding."
    echo ""
    run_cmd "sudo pacman -S --noconfirm vlc-plugin-ffmpeg"
    check_success "VLC FFmpeg plugin"
    wait_step

    # --- Step 6: Configuration guide ---
    msg "Step 6: VLC Hardware Decoding Configuration"
    echo ""
    echo -e "  ${BOLD}To enable hardware decoding in VLC:${NC}"
    echo -e "  ${CYAN}  1. Open VLC${NC}"
    echo -e "  ${CYAN}  2. Tools → Preferences → Input / Codecs${NC}"
    echo -e "  ${CYAN}  3. Set 'Hardware-accelerated decoding' to:${NC}"
    echo -e "     ${GREEN}${BOLD}VA-API video decoder${NC}"
    echo -e "  ${CYAN}  4. Save → Close VLC completely → Reopen${NC}"
    echo ""
    echo -e "  ${BOLD}Verify it's working:${NC}"
    echo -e "  ${CYAN}  vlc -vvv video.mkv 2>&1 | grep -iE 'vaapi|hardware|decoder'${NC}"
    echo ""
    if [ "$GPU_VENDOR" = "amd" ]; then
        echo -e "  ${BOLD}Monitor AMD GPU activity during playback:${NC}"
        echo -e "  ${CYAN}  radeontop${NC}"
        echo -e "  ${DIM}  (Look for activity in Video/VCN while playing)${NC}"
        echo ""
    fi
    wait_step

    mark_completed "vlc"
    success "VLC installed with hardware acceleration! Enjoy your media."
}

# ==============================================================================
# SECTION 14: BLUETOOTH SETUP (Full Stack)
# ==============================================================================

install_bluetooth() {
    section_header "SECTION 14: BLUETOOTH SETUP (Full Stack)"

    brief "This installs the complete Bluetooth stack for Arch Linux:
       bluez          = Linux Bluetooth protocol stack (core)
       bluez-utils    = CLI tools (bluetoothctl)
       bluez-obex     = OBEX protocol for file transfer (separated since 2024)
       xdg-user-dirs  = ensures ~/Downloads, ~/Documents etc. exist for transfers
       Note: KDE Plasma manages Bluetooth natively via BlueDevil in System Settings."
    echo ""
    wait_step

    # --- Step 1: Check current state ---
    msg "Step 1: Checking currently installed Bluetooth packages"
    echo ""
    if pacman -Qs bluez &>/dev/null; then
        success "Some Bluetooth packages are already installed:"
        run_cmd "pacman -Qs bluez"
    else
        warn "No Bluetooth packages detected."
    fi
    if pacman -Qq xdg-user-dirs &>/dev/null 2>&1; then
        success "xdg-user-dirs is already installed."
    fi
    wait_step

    # --- Step 2: Install core Bluetooth stack ---
    msg "Step 2: Installing core Bluetooth stack (bluez + bluez-utils)"
    brief "bluez = the official Linux Bluetooth protocol stack.
       bluez-utils = provides bluetoothctl and other CLI tools."
    echo ""
    if pacman -Qq bluez &>/dev/null 2>&1 && pacman -Qq bluez-utils &>/dev/null 2>&1; then
        success "bluez & bluez-utils are already installed. Skipping."
    else
        run_cmd "sudo pacman -S --needed --noconfirm bluez bluez-utils"
        check_success "bluez + bluez-utils installation"
    fi
    wait_step

    # --- Step 3: Install OBEX for file transfer ---
    msg "Step 3: Installing OBEX file transfer support (bluez-obex)"
    brief "Since 2024, Arch separated OBEX from the main bluez package.
       Without bluez-obex, you CANNOT send/receive files via Bluetooth.
       This is required for phone-to-PC file transfers."
    echo ""
    if pacman -Qq bluez-obex &>/dev/null 2>&1; then
        success "bluez-obex is already installed. Skipping."
    else
        run_cmd "sudo pacman -S --needed --noconfirm bluez-obex"
        check_success "bluez-obex installation"
    fi
    wait_step

    # --- Step 4: Install xdg-user-dirs ---
    msg "Step 4: Ensuring standard user directories exist (xdg-user-dirs)"
    brief "xdg-user-dirs creates standard directories like ~/Downloads,
       ~/Documents, ~/Pictures etc. These are needed so Bluetooth
       file transfers have a proper destination folder."
    echo ""
    if pacman -Qq xdg-user-dirs &>/dev/null 2>&1; then
        success "xdg-user-dirs is already installed."
    else
        run_cmd "sudo pacman -S --needed --noconfirm xdg-user-dirs"
        check_success "xdg-user-dirs installation"
    fi
    run_cmd "xdg-user-dirs-update"
    success "User directories are ready."
    wait_step

    # --- Step 5: Enable bluetooth.service (system) ---
    msg "Step 5: Enabling bluetooth.service (system-wide)"
    brief "This enables the systemd bluetooth service so it starts
       automatically on every boot, and starts it immediately now."
    echo ""
    run_cmd "sudo systemctl enable --now bluetooth"
    check_success "bluetooth.service"
    wait_step

    # --- Step 6: Enable obex.service (user) ---
    msg "Step 6: Enabling obex.service (user session — for file transfers)"
    brief "obex.service runs under your user session and handles
       incoming/outgoing file transfers via Bluetooth OBEX protocol.
       Without this, sending files from phone to PC will fail silently."
    echo ""
    run_cmd "systemctl --user enable --now obex.service"
    check_success "obex.service"
    wait_step

    # --- Step 7: Verify all services ---
    msg "Step 7: Verifying all Bluetooth services"
    echo ""
    echo -e "  ${BOLD}bluetooth.service (system):${NC}"
    run_cmd "systemctl status bluetooth --no-pager -l"
    echo ""
    echo -e "  ${BOLD}obex.service (user):${NC}"
    run_cmd "systemctl --user status obex.service --no-pager -l"
    wait_step

    mark_completed "bluetooth"
    success "Bluetooth full stack installed and all services are running!"

    # --- Step 8: Command Reference ---
    msg "Step 8: Bluetooth Quick Reference"
    echo ""
    echo -e "  ${BOLD}Interactive mode:${NC}"
    echo -e "  ${CYAN}  bluetoothctl${NC}"
    echo ""
    echo -e "  ${BOLD}Power ON / OFF:${NC}"
    echo -e "  ${CYAN}  bluetoothctl power on${NC}"
    echo -e "  ${CYAN}  bluetoothctl power off${NC}"
    echo ""
    echo -e "  ${BOLD}Status:${NC}"
    echo -e "  ${CYAN}  bluetoothctl show${NC}            ${DIM}# Powered: yes/no${NC}"
    echo ""
    echo -e "  ${BOLD}Scan, Pair & Connect:${NC}"
    echo -e "  ${CYAN}  bluetoothctl scan on${NC}         ${DIM}# start scanning${NC}"
    echo -e "  ${CYAN}  bluetoothctl scan off${NC}        ${DIM}# stop scanning${NC}"
    echo -e "  ${CYAN}  bluetoothctl pair XX:XX:..${NC}"
    echo -e "  ${CYAN}  bluetoothctl trust XX:XX:..${NC}"
    echo -e "  ${CYAN}  bluetoothctl connect XX:XX:..${NC}"
    echo ""
    echo -e "  ${BOLD}Manage devices:${NC}"
    echo -e "  ${CYAN}  bluetoothctl devices${NC}         ${DIM}# list known devices${NC}"
    echo -e "  ${CYAN}  bluetoothctl info XX:XX:..${NC}   ${DIM}# Paired/Trusted/Connected${NC}"
    echo -e "  ${CYAN}  bluetoothctl disconnect XX:XX:..${NC}"
    echo -e "  ${CYAN}  bluetoothctl remove XX:XX:..${NC}  ${DIM}# unpair device${NC}"
    echo ""
    echo -e "  ${BOLD}File transfer (OBEX):${NC}"
    echo -e "  ${CYAN}  bluetooth-sendto${NC}             ${DIM}# GUI send file dialog${NC}"
    echo ""
    echo -e "  ${BOLD}Services:${NC}"
    echo -e "  ${CYAN}  systemctl status bluetooth${NC}                  ${DIM}# core service${NC}"
    echo -e "  ${CYAN}  systemctl --user status obex.service${NC}        ${DIM}# file transfer${NC}"
    echo -e "  ${CYAN}  sudo systemctl restart bluetooth${NC}"
    echo -e "  ${CYAN}  systemctl --user restart obex.service${NC}"
    echo ""
    echo -e "  ${YELLOW}TIP:${NC} ${DIM}Manage Bluetooth devices directly from KDE System Settings & Taskbar.${NC}"
    echo ""
    wait_step

    success "Bluetooth setup complete! Manage devices from KDE Taskbar / Settings or via 'bluetoothctl'."
}

# ==============================================================================
# SECTION 15: TEST FLASH DRIVE (f3)
# ==============================================================================

test_flash_drive() {
    section_header "SECTION 15: TEST FLASH DRIVE (f3)"

    ensure_yay

    msg "Step 1: Installing f3 (Fight Flash Fraud)"
    if pacman -Qq f3 &>/dev/null 2>&1; then
        success "f3 is already installed."
    else
        run_cmd "yay -S --noconfirm f3"
        check_success "f3 installation"
    fi
    wait_step

    msg "Step 2: How to use f3 tools"
    echo ""
    echo -e "  ${BOLD}To test a flash drive, follow these steps:${NC}"
    echo -e "  ${RED}WARNING: f3probe completely destroys data! Make sure the drive is empty or backed up!${NC}"
    echo ""
    echo -e "  ${CYAN}1. Destructive probing (tests speed and capacity, DESTROYS DATA):${NC}"
    echo -e "     ${BOLD}sudo f3probe --destructive /dev/sdX${NC}"
    echo -e "     ${DIM}(Replace /dev/sdX with your actual block device, e.g., /dev/sdb)${NC}"
    echo ""
    echo -e "  ${CYAN}2. Write test data to the drive (requires mounted drive):${NC}"
    echo -e "     ${BOLD}f3write /path/to/mountpoint${NC}"
    echo -e "     ${DIM}(This will fill the drive with .h2w files to test actual capacity)${NC}"
    echo ""
    echo -e "  ${CYAN}3. Read and verify the test data:${NC}"
    echo -e "     ${BOLD}f3read /path/to/mountpoint${NC}"
    echo -e "     ${DIM}(This will verify the written files. If there are corrupted files, the drive is fake or failing)${NC}"
    echo ""
    wait_step

    mark_completed "f3_test"
}

# ==============================================================================
# SECTION 15.5: SETUP MTP PHONE CONNECTION (libmtp + gvfs-mtp)
# ==============================================================================

setup_mtp_phone() {
    section_header "SETUP MTP PHONE CONNECTION"

    brief "This sets up MTP (Media Transfer Protocol) support for connecting
       Android phones (Samsung, etc.) to Arch Linux via USB cable.
       Without these packages, your phone will only charge — no file access.

       libmtp    = Core MTP library — enables the system to detect MTP devices.
                   After installing, 'mtp-detect' will prompt your phone
                   to ask if you want to share data.
       gvfs-mtp  = GVFS backend for MTP — enables file managers (Dolphin, etc.)
                   and 'gio' commands to browse phone storage.

       After installation you can:
         • mtp-detect           → detect connected MTP devices
         • gio mount -li        → list all mounted resources (MTP, drives, etc.)
         • gio mount "mtp://..." → mount phone storage
         • dolphin /run/user/$(id -u)/gvfs → browse phone files

       Note: In Dolphin, connected phones appear
       directly in the sidebar (under Devices)
       so manual mounting is usually not needed."
    echo ""
    wait_step

    # --- Step 1: System update ---
    msg "Step 1: Updating the system"
    run_cmd "sudo pacman -Syu --noconfirm"
    check_success "System update"
    wait_step

    # --- Step 2: Install libmtp ---
    msg "Step 2: Installing libmtp (MTP device support)"
    brief "libmtp provides the core MTP library and tools like mtp-detect.
       Once installed, connecting your phone via USB will trigger a
       'Share data?' prompt on the phone instead of just charging."
    echo ""
    if pacman -Qq libmtp &>/dev/null 2>&1; then
        success "libmtp is already installed. Skipping."
    else
        run_cmd "sudo pacman -S --noconfirm libmtp"
        check_success "libmtp installation"
    fi
    wait_step

    # --- Step 3: Install gvfs-mtp ---
    msg "Step 3: Installing gvfs-mtp (GIO/GVFS MTP backend)"
    brief "gvfs-mtp enables file managers and gio commands to access MTP devices.
       Without it, 'gio mount -li' will not show any MTP sources,
       and Thunar cannot browse your phone's storage."
    echo ""
    if pacman -Qq gvfs-mtp &>/dev/null 2>&1; then
        success "gvfs-mtp is already installed. Skipping."
    else
        run_cmd "sudo pacman -S --noconfirm gvfs-mtp"
        check_success "gvfs-mtp installation"
    fi
    wait_step

    mark_completed "mtp_phone"
    success "MTP Phone Connection setup complete!"
    echo ""
    echo -e "  ${BOLD}Useful commands:${NC}"
    echo -e "  ${CYAN}  mtp-detect${NC}                         → Detect connected MTP devices"
    echo -e "  ${CYAN}  gio mount -li${NC}                      → List all mounted resources"
    echo -e "  ${CYAN}  gio mount \"mtp://...\"${NC}              → Mount phone storage"
    echo -e "  ${CYAN}  dolphin /run/user/\$(id -u)/gvfs${NC}    → Browse phone files"
    echo ""
    echo -e "  ${YELLOW}TIP:${NC} In Dolphin, your phone automatically appears"
    echo -e "       directly in the sidebar under 'Devices'!"
    echo ""
    wait_step
}

# ==============================================================================
# SECTION 16: INSTALL GAMING TOOLS (Lutris, Wine, MangoHud)
# ==============================================================================

install_gaming_tools() {
    section_header "SECTION 16: INSTALL GAMING TOOLS"

    msg "Step 1: Installing Lutris, Wine, Winetricks, MangoHud"
    run_cmd "sudo pacman -S --noconfirm lutris wine winetricks mangohud"
    check_success "Gaming tools installation"
    wait_step

    msg "Step 2: Configuration Information"
    echo ""
    echo -e "  ${BOLD}To enable FPS counter MangoHud in your games (SYSTEM OPTIONS in configure of the game):${NC}"
    echo -e "  ${CYAN}1. Open game configuration in Lutris/Steam${NC}"
    echo -e "  ${CYAN}2. Go to System Options${NC}"
    echo -e "  ${CYAN}3. Add the following Environment Variable:${NC}"
    echo -e "     ${GREEN}MANGOHUD_CONFIG = fps_limit=60,no_display${NC}"
    echo -e "  ${CYAN}4. Make sure 'FPS counter (MangoHud)' is enabled/toggled ON.${NC}"
    echo ""
    wait_step

    mark_completed "gaming"
}

# ==============================================================================
# SECTION 17: QEMU / KVM VIRTUALIZATION SETUP
# ==============================================================================

install_qemu_kvm() {
    section_header "SECTION 17: QEMU / KVM VIRTUALIZATION SETUP"

    # --- Step 1: System update ---
    msg "Step 1: Updating the system"
    brief "Ensuring all packages are up-to-date before installing virtualization tools."
    echo ""
    run_cmd "sudo pacman -Syu --noconfirm"
    check_success "System update"
    wait_step

    # --- Step 2: Install virtualization packages ---
    msg "Step 2: Installing QEMU, libvirt, and virt-manager"
    brief "qemu-desktop     = Main QEMU virtualization package.
       libvirt          = Virtualization management daemon.
       virt-manager     = GUI manager for virtual machines.
       dnsmasq          = Provides DHCP/NAT networking for VMs.
       iptables-nft     = Firewall backend required by libvirt networking.
       dmidecode        = Lets guests read hardware/system information."
    echo ""
    run_cmd "sudo pacman -S --noconfirm qemu-desktop libvirt virt-manager dnsmasq iptables-nft dmidecode"
    check_success "Virtualization packages installation"
    wait_step

    # --- Step 3: Add user to libvirt group ---
    msg "Step 3: Adding your user to the libvirt group"
    brief "Allows your user account to manage virtual machines
       without using root every time."
    echo ""
    run_cmd "sudo usermod -aG libvirt $USER"
    check_success "User added to libvirt group"
    wait_step

    # --- Step 4: Enable and start libvirtd ---
    msg "Step 4: Enabling and starting libvirtd service"
    brief "Starts the virtualization daemon now and automatically on boot."
    echo ""
    run_cmd "sudo systemctl enable --now libvirtd.service"
    check_success "libvirtd service"
    wait_step

    # --- Step 5: REBOOT WARNING ---
    msg "Step 5: IMPORTANT — Reboot Required!"
    echo ""
    echo -e "  ${RED}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "  ${RED}${BOLD}║  ⚠  YOU MUST REBOOT BEFORE CONTINUING TO STEP 6!       ║${NC}"
    echo -e "  ${RED}${BOLD}║                                                          ║${NC}"
    echo -e "  ${RED}${BOLD}║  Your user is NOT yet part of the libvirt group.         ║${NC}"
    echo -e "  ${RED}${BOLD}║  Without rebooting, 'virsh net-start default' will FAIL  ║${NC}"
    echo -e "  ${RED}${BOLD}║  with: 'Unable to create bridge virbr0'                 ║${NC}"
    echo -e "  ${RED}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  ${YELLOW}After rebooting, run arch-forge again and select this option.${NC}"
    echo -e "  ${YELLOW}It will detect the reboot and continue from Step 6 automatically.${NC}"
    echo ""

    # Check if user is already in the libvirt group (post-reboot)
    if id -nG "$USER" | grep -qw "libvirt"; then
        success "User is already in the libvirt group. Continuing..."
    else
        warn "Reboot now, then re-run this option to finish setup."
        echo ""
        read -p "Do you want to reboot now? (y/n): " reboot_choice
        if [[ "$reboot_choice" =~ ^[Yy]$ ]]; then
            reboot
        fi
        return 0
    fi
    wait_step

    # --- Step 6: Start the default virtual network ---
    msg "Step 6: Starting the default virtual network"
    brief "Creates the default NAT network for virtual machines.
       VMs will get internet access through your host machine."
    echo ""
    run_cmd "sudo virsh net-start default"
    check_success "Default network start"
    wait_step

    # --- Step 7: Enable autostart for the network ---
    msg "Step 7: Enabling autostart for the default network"
    brief "Automatically starts the default VM network after every reboot."
    echo ""
    run_cmd "sudo virsh net-autostart default"
    check_success "Network autostart"
    wait_step

    mark_completed "qemu_kvm"
    success "QEMU/KVM virtualization is fully configured!"
    echo ""
    echo -e "  ${BOLD}Launch Virtual Machine Manager:${NC}"
    echo -e "  ${CYAN}  virt-manager${NC}"
    echo ""
    echo -e "  ${BOLD}List running VMs:${NC}"
    echo -e "  ${CYAN}  virsh list --all${NC}"
    echo ""
    echo -e "  ${BOLD}Check network status:${NC}"
    echo -e "  ${CYAN}  virsh net-list --all${NC}"
    echo ""
    wait_step
}

# ==============================================================================
# SECTION 18: OBS STUDIO (Screen Recording & Streaming)
# ==============================================================================

install_obs_studio() {
    section_header "SECTION 18: OBS STUDIO INSTALLATION"

    # --- Step 1: System update ---
    msg "Step 1: Updating the system"
    run_cmd "sudo pacman -Syu --noconfirm"
    check_success "System update"
    wait_step

    # --- Step 2: Install OBS Studio ---
    msg "Step 2: Installing OBS Studio"
    brief "OBS Studio is a free and open-source software for video recording
       and live streaming. Supports screen capture, webcam, and audio mixing."
    echo ""
    run_cmd "sudo pacman -S --noconfirm obs-studio"
    check_success "OBS Studio installation"
    wait_step

    mark_completed "obs_studio"
    success "OBS Studio installed successfully!"
    echo ""
    echo -e "  ${BOLD}Launch OBS Studio:${NC}"
    echo -e "  ${CYAN}  obs${NC}"
    echo ""
    wait_step
}

# ==============================================================================
# SECTION 19: AUDIO PRODUCTION (Audacity + EasyEffects)
# ==============================================================================

install_audio_production() {
    section_header "SECTION 19: AUDIO PRODUCTION TOOLS"

    # --- Step 1: System update ---
    msg "Step 1: Updating the system"
    run_cmd "sudo pacman -Syu --noconfirm"
    check_success "System update"
    wait_step

    # --- Step 2: Install Audacity ---
    msg "Step 2: Installing Audacity"
    brief "Audacity is a free, open-source audio editor and recorder.
       Supports multi-track editing, effects, noise reduction, and more."
    echo ""
    run_cmd "sudo pacman -S --noconfirm audacity"
    check_success "Audacity installation"
    wait_step

    # --- Step 3: Install EasyEffects ---
    msg "Step 3: Installing EasyEffects"
    brief "EasyEffects is a PipeWire-based audio effects tool.
       Provides equalizer, compressor, noise gate, echo canceller,
       and many other real-time audio effects for your microphone and speakers."
    echo ""
    run_cmd "sudo pacman -S --noconfirm easyeffects"
    check_success "EasyEffects installation"
    wait_step

    # --- Step 4: Install LSP Plugins ---
    msg "Step 4: Installing LSP Plugins"
    brief "LSP Plugins provide a rich set of audio processing plugins,
       including parametric equalizer, compressor, limiter, and more."
    echo ""
    run_cmd "sudo pacman -S --noconfirm lsp-plugins"
    check_success "LSP Plugins installation"
    wait_step

    # --- Step 5: Install DeepFilterNet ---
    msg "Step 5: Installing DeepFilterNet"
    brief "DeepFilterNet is a deep learning-based noise suppression filter.
       Provides real-time deep noise removal for microphone input."
    echo ""
    run_cmd "yay -S --noconfirm deepfilternet-plus-bin"
    check_success "DeepFilterNet installation"
    wait_step

    mark_completed "audio_production"
    success "Audio production tools installed!"
    echo ""
    echo -e "  ${BOLD}Launch Audacity:${NC}"
    echo -e "  ${CYAN}  audacity${NC}"
    echo ""
    echo -e "  ${BOLD}Launch EasyEffects:${NC}"
    echo -e "  ${CYAN}  easyeffects${NC}"
    echo ""
    wait_step
}

# ==============================================================================
# SECTION 20: VERIFY DOWNLOADED MEDIA (Header + Container + ClamAV)
# ==============================================================================

_media_ext_matches_magic() {
    local ext="$1"
    local desc="$2"
    local mime="$3"
    local desc_lc="${desc,,}"
    local mime_lc="${mime,,}"

    # Reject clearly dangerous or non-media payloads regardless of extension
    if [[ "$mime_lc" =~ ^application/(x-executable|x-pie-executable|x-dosexec|x-sharedlib|x-mach-binary|x-shellscript|javascript|pdf|zip|x-rar|x-7z-compressed|x-tar|gzip|x-bzip2|x-xz) ]] || \
       [[ "$mime_lc" == text/* ]] || \
       [[ "$desc_lc" =~ (elf\ |pe32|ms-dos|mach-o|shell\ script|executable|html\ document|pdf\ document) ]]; then
        echo "DANGER"
        return 1
    fi

    case "$ext" in
        mkv)
            [[ "$desc_lc" =~ matroska ]] || [[ "$mime_lc" == "video/x-matroska" ]]
            ;;
        webm)
            [[ "$desc_lc" =~ (webm|matroska) ]] || [[ "$mime_lc" == "video/webm" ]]
            ;;
        mp4|m4v)
            [[ "$desc_lc" =~ (iso\ media.*mp4|mp4|mpeg-4) ]] || [[ "$mime_lc" =~ ^video/(mp4|x-m4v)$ ]]
            ;;
        m4a)
            [[ "$desc_lc" =~ (iso\ media.*(mp4|apple|m4a)|mpeg-4) ]] || [[ "$mime_lc" =~ ^(audio|video)/(mp4|x-m4a)$ ]]
            ;;
        mov)
            [[ "$desc_lc" =~ (quicktime|iso\ media.*apple) ]] || [[ "$mime_lc" == "video/quicktime" ]]
            ;;
        3gp|3g2)
            [[ "$desc_lc" =~ (3gpp|iso\ media) ]] || [[ "$mime_lc" =~ ^video/3gpp ]]
            ;;
        avi)
            [[ "$desc_lc" =~ (riff.*avi|(^|[^a-z])avi([^a-z]|$)) ]] || [[ "$mime_lc" =~ ^video/(x-msvideo|avi)$ ]]
            ;;
        flv)
            [[ "$desc_lc" =~ flash\ video ]] || [[ "$mime_lc" == "video/x-flv" ]]
            ;;
        wmv|asf)
            [[ "$desc_lc" =~ microsoft\ asf ]] || [[ "$mime_lc" =~ ^video/x-ms-(asf|wmv)$ ]]
            ;;
        ts|mts|m2ts)
            [[ "$desc_lc" =~ transport\ stream ]] || [[ "$mime_lc" == "video/mp2t" ]]
            ;;
        mpg|mpeg|vob)
            [[ "$desc_lc" =~ mpeg\ (sequence|system|video) ]] || [[ "$mime_lc" == "video/mpeg" ]]
            ;;
        ogv)
            [[ "$desc_lc" =~ ogg ]] || [[ "$mime_lc" =~ ^(video|application)/ogg$ ]]
            ;;
        ogg|oga|opus)
            [[ "$desc_lc" =~ (ogg|opus) ]] || [[ "$mime_lc" =~ ^(audio|video|application)/ogg$ ]]
            ;;
        mp3)
            [[ "$desc_lc" =~ (layer\ iii|id3|mp3) ]] || [[ "$mime_lc" == "audio/mpeg" ]]
            ;;
        flac)
            [[ "$desc_lc" =~ flac ]] || [[ "$mime_lc" =~ ^audio/(x-)?flac$ ]]
            ;;
        wav)
            [[ "$desc_lc" =~ (riff.*wave|wave\ audio) ]] || [[ "$mime_lc" =~ ^audio/(x-)?wav$ ]]
            ;;
        aac)
            [[ "$desc_lc" =~ aac ]] || [[ "$mime_lc" =~ ^audio/(x-hx-)?aac ]]
            ;;
        wma)
            [[ "$desc_lc" =~ microsoft\ asf ]] || [[ "$mime_lc" =~ ^audio/x-ms-wma$ ]]
            ;;
        *)
            if [[ "$mime_lc" =~ ^(video|audio)/ ]]; then
                echo "GENERIC"
                return 0
            fi
            return 1
            ;;
    esac
}

_media_ext_matches_format() {
    local ext="$1"
    local fmt="${2,,}"

    case "$ext" in
        mkv)               [[ "$fmt" =~ matroska ]] ;;
        webm)              [[ "$fmt" =~ (webm|matroska) ]] ;;
        mp4|m4v|m4a|mov|3gp|3g2)
                           [[ "$fmt" =~ (mp4|mov|m4a|3gp) ]] ;;
        avi)               [[ "$fmt" =~ avi ]] ;;
        flv)               [[ "$fmt" =~ flv ]] ;;
        wmv|asf|wma)       [[ "$fmt" =~ asf ]] ;;
        ts|mts|m2ts)       [[ "$fmt" =~ mpegts ]] ;;
        mpg|mpeg|vob)      [[ "$fmt" =~ mpeg ]] ;;
        ogv|ogg|oga|opus)  [[ "$fmt" =~ ogg ]] ;;
        mp3)               [[ "$fmt" =~ mp3 ]] ;;
        flac)              [[ "$fmt" =~ flac ]] ;;
        wav)               [[ "$fmt" =~ wav ]] ;;
        aac)               [[ "$fmt" =~ aac ]] ;;
        *)                 ! [[ "$fmt" =~ ^(image2|tty|bin|data)$ ]] ;;
    esac
}

_media_check_header() {
    local target_file="$1"
    local ext="$2"

    msg "Check 1/3: Check Header (Magic Signature vs .$ext)"
    brief "Uses 'file' to inspect raw magic bytes and verify they match .$ext (catches disguised executables, scripts, or renamed containers)."
    echo ""

    if ! command -v file &> /dev/null; then
        warn "'file' utility not found. Installing..."
        run_cmd "sudo pacman -S --needed --noconfirm file" || return 1
    fi

    local file_desc file_mime match_note
    file_desc="$(file -b -- "$target_file")"
    file_mime="$(file -b --mime-type -- "$target_file")"

    echo -e "  ${CYAN}Command  :${NC} file \"$target_file\""
    echo -e "  ${CYAN}Signature:${NC} $file_desc"
    echo -e "  ${CYAN}MIME Type:${NC} $file_mime"
    echo ""

    local rc
    match_note="$(_media_ext_matches_magic "$ext" "$file_desc" "$file_mime")"
    rc=$?

    if [ "$match_note" = "DANGER" ]; then
        echo -e "  ${RED}${BOLD}[DANGER] Spoofed file detected!${NC}"
        echo -e "  ${RED}Extension claims '.$ext', but header is: $file_desc ($file_mime)${NC}"
        return 1
    elif [ $rc -ne 0 ]; then
        echo -e "  ${RED}${BOLD}[FAIL] Header mismatch!${NC}"
        echo -e "  ${RED}File extension '.$ext' does not match detected type: $file_desc ($file_mime)${NC}"
        return 1
    elif [ "$match_note" = "GENERIC" ]; then
        warn "Extension '.$ext' is not in the built-in table, but MIME type is media ($file_mime)."
        success "Header check passed (generic media MIME)."
        return 0
    else
        success "Header matches '.$ext' ($file_desc)."
        return 0
    fi
}

_media_check_container() {
    local target_file="$1"
    local ext="$2"

    msg "Check 2/3: Actual Container Structure (ffprobe)"
    brief "Parses the real container structure (EBML/atoms, tracks, codecs, duration, and embedded attachments) instead of trusting header bytes alone."
    echo ""

    if ! command -v ffprobe &> /dev/null; then
        warn "'ffprobe' (from ffmpeg) not found. Installing..."
        run_cmd "sudo pacman -S --needed --noconfirm ffmpeg" || return 1
    fi

    echo -e "  ${CYAN}Command:${NC} ffprobe -v error -show_format -show_streams \"$target_file\""
    echo ""

    local probe_out probe_rc
    probe_out="$(ffprobe -v error -show_format -show_streams -- "$target_file" 2>&1)"
    probe_rc=$?

    if [ $probe_rc -ne 0 ] || ! echo "$probe_out" | grep -q '^\[FORMAT\]'; then
        echo -e "  ${RED}${BOLD}[FAIL] Container parsing failed!${NC}"
        if [ -n "$probe_out" ]; then
            echo -e "  ${RED}ffprobe output:${NC}"
            echo "$probe_out" | sed 's/^/    /'
        fi
        return 1
    fi

    # Parse container & stream details safely
    local parse_report
    parse_report="$(echo "$probe_out" | awk '
        BEGIN {
            section = ""
            fmt_name = ""; fmt_long = ""; nb_streams = 0; duration = "N/A"; bit_rate = "N/A"
            v_cnt = 0; a_cnt = 0; s_cnt = 0; d_cnt = 0; att_cnt = 0; warn_cnt = 0
        }
        function reset_stream() {
            s_idx = ""; s_type = ""; s_codec = ""; s_w = ""; s_h = ""; s_fps = ""
            s_ch = ""; s_sr = ""; s_fname = ""; s_mime = ""
        }
        function flush_stream() {
            if (s_type == "video") {
                v_cnt++
                printf "STREAM|video|#%s codec=%s %sx%s fps=%s\n", s_idx, s_codec, s_w, s_h, s_fps
            } else if (s_type == "audio") {
                a_cnt++
                printf "STREAM|audio|#%s codec=%s ch=%s rate=%sHz\n", s_idx, s_codec, s_ch, s_sr
            } else if (s_type == "subtitle") {
                s_cnt++
                printf "STREAM|subtitle|#%s codec=%s\n", s_idx, s_codec
            } else if (s_type == "attachment") {
                att_cnt++
                printf "STREAM|attachment|#%s codec=%s file=%s mime=%s\n", s_idx, s_codec, s_fname, s_mime
                if (tolower(s_fname) !~ /\.(ttf|otf|woff|woff2|ttc|jpg|jpeg|png|webp)$/ && tolower(s_mime) !~ /^(font\/|application\/(x-font|font-)|image\/(jpeg|png|webp))/) {
                    warn_cnt++
                    printf "WARN|Suspicious attachment stream #%s (file=%s, mime=%s, codec=%s)\n", s_idx, s_fname, s_mime, s_codec
                }
            } else {
                d_cnt++
                warn_cnt++
                printf "WARN|Unexpected %s stream #%s (codec=%s)\n", (s_type == "" ? "unknown" : s_type), s_idx, s_codec
            }
        }
        /^\[FORMAT\]$/    { section = "FORMAT"; next }
        /^\[\/FORMAT\]$/  { section = ""; next }
        /^\[STREAM\]$/    { section = "STREAM"; reset_stream(); next }
        /^\[\/STREAM\]$/  { if (section == "STREAM") flush_stream(); section = ""; next }
        {
            eq = index($0, "=")
            if (eq == 0) next
            k = substr($0, 1, eq - 1)
            v = substr($0, eq + 1)

            if (k ~ /^TAG:/ && tolower(v) ~ /(https?:\/\/|<script|powershell|cmd\.exe|\/bin\/sh|bash -c)/) {
                warn_cnt++
                printf "WARN|Suspicious metadata %s=%s\n", k, v
            }

            if (section == "FORMAT") {
                if (k == "format_name") fmt_name = v
                else if (k == "format_long_name") fmt_long = v
                else if (k == "nb_streams") nb_streams = v + 0
                else if (k == "duration") duration = v
                else if (k == "bit_rate") bit_rate = v
            } else if (section == "STREAM") {
                if (k == "index") s_idx = v
                else if (k == "codec_type") s_type = v
                else if (k == "codec_name") s_codec = v
                else if (k == "width") s_w = v
                else if (k == "height") s_h = v
                else if (k == "r_frame_rate") s_fps = v
                else if (k == "channels") s_ch = v
                else if (k == "sample_rate") s_sr = v
                else if (tolower(k) == "tag:filename") s_fname = v
                else if (tolower(k) == "tag:mimetype") s_mime = v
            }
        }
        END {
            printf "FORMAT|%s|%s|%d|%s|%s|%d|%d|%d\n", fmt_name, fmt_long, nb_streams, duration, bit_rate, v_cnt, a_cnt, warn_cnt
        }
    ')"

    local fmt_line fmt_name fmt_long nb_streams duration bit_rate v_cnt a_cnt warn_cnt
    fmt_line="$(echo "$parse_report" | grep '^FORMAT|' | head -n1)"
    IFS='|' read -r _ fmt_name fmt_long nb_streams duration bit_rate v_cnt a_cnt warn_cnt <<< "$fmt_line"

    echo -e "  ${CYAN}Container :${NC} $fmt_name ($fmt_long)"
    echo -e "  ${CYAN}Streams   :${NC} $nb_streams total (${v_cnt:-0} video, ${a_cnt:-0} audio)"
    echo -e "  ${CYAN}Duration  :${NC} ${duration}s   ${CYAN}Bitrate:${NC} $bit_rate"
    echo ""

    while IFS='|' read -r kind stype sinfo; do
        [ "$kind" = "STREAM" ] && echo -e "    ${DIM}• [$stype] $sinfo${NC}"
    done <<< "$parse_report"
    echo ""

    if ! _media_ext_matches_format "$ext" "$fmt_name"; then
        echo -e "  ${RED}${BOLD}[FAIL] Container format mismatch!${NC}"
        echo -e "  ${RED}Extension '.$ext' does not match parsed container '$fmt_name'.${NC}"
        return 1
    fi

    if [ "${nb_streams:-0}" -lt 1 ] || [ $(( ${v_cnt:-0} + ${a_cnt:-0} )) -lt 1 ]; then
        echo -e "  ${RED}${BOLD}[FAIL] No playable video or audio streams found inside container!${NC}"
        return 1
    fi

    if [ "${warn_cnt:-0}" -gt 0 ]; then
        while IFS='|' read -r kind wmsg; do
            [ "$kind" = "WARN" ] && warn "$wmsg"
        done <<< "$parse_report"
        echo ""
        echo -e "  ${YELLOW}${BOLD}Full ffprobe output:${NC}"
        echo "$probe_out" | sed 's/^/    /'
        echo ""
        CONTAINER_HAS_WARNINGS=1
    else
        success "Container structure is valid and matches '.$ext' with clean streams."
    fi

    if command -v mediainfo &> /dev/null; then
        echo ""
        echo -e "  ${CYAN}mediainfo summary:${NC}"
        mediainfo --Inform="General;Format=%Format%, Size=%FileSize/String%, Duration=%Duration/String%" -- "$target_file" | sed 's/^/    /'
    fi

    return 0
}

_media_check_clamav() {
    local target_dir="$1"
    local target_file="$2"

    msg "Check 3/3: Scan for Malware Signatures (ClamAV)"
    brief "Installs ClamAV if missing, updates virus definitions with freshclam if needed, and scans the target folder with clamscan."
    echo ""

    local clam_freshly_installed=0
    if ! command -v clamscan &> /dev/null || ! pacman -Qq clamav &> /dev/null 2>&1; then
        warn "ClamAV is not installed. Installing clamav..."
        run_cmd "sudo pacman -S --needed --noconfirm clamav"
        if [ $? -ne 0 ] || ! command -v clamscan &> /dev/null; then
            warn "Failed to install ClamAV."
            return 2
        fi
        clam_freshly_installed=1
    else
        success "ClamAV is already installed."
    fi

    local has_db=0
    if compgen -G "/var/lib/clamav/*.cvd" > /dev/null || compgen -G "/var/lib/clamav/*.cld" > /dev/null; then
        has_db=1
    fi

    if [ "$clam_freshly_installed" -eq 1 ] || [ "$has_db" -eq 0 ]; then
        msg "Updating ClamAV signature database (sudo freshclam)..."
        run_cmd "sudo freshclam"
        local fc_rc=$?
        if [ $fc_rc -ne 0 ]; then
            if compgen -G "/var/lib/clamav/*.cvd" > /dev/null || compgen -G "/var/lib/clamav/*.cld" > /dev/null; then
                warn "freshclam returned an error (possibly clamav-freshclam daemon holds the lock), continuing with existing database."
            else
                warn "No ClamAV signature database found in /var/lib/clamav. Cannot run clamscan."
                return 2
            fi
        fi
    else
        echo -e "  ${DIM}Signature database present in /var/lib/clamav.${NC}"
        read -r -p "Update ClamAV signatures with 'sudo freshclam' before scanning? [y/N]: " upd_choice
        if [[ "${upd_choice,,}" == "y" ]]; then
            run_cmd "sudo freshclam" || warn "freshclam failed; continuing with existing database."
        fi
    fi

    echo ""
    echo -e "  ${CYAN}Scanning folder:${NC} $target_dir"
    echo -e "  ${CYAN}Command        :${NC} clamscan -r --infected \"$target_dir\""
    echo ""

    local scan_out scan_rc
    scan_out="$(clamscan -r --infected -- "$target_dir" 2>&1)"
    scan_rc=$?
    echo "$scan_out" | sed 's/^/    /'
    echo ""

    case $scan_rc in
        0)
            success "ClamAV scan clean — no malware signatures found in '$target_dir'."
            return 0
            ;;
        1)
            echo -e "  ${RED}${BOLD}[INFECTED] Malware signature(s) detected by ClamAV!${NC}"
            echo -e "  ${RED}Do NOT open '$target_file' or other files in '$target_dir'.${NC}"
            return 1
            ;;
        *)
            warn "ClamAV exited with error code $scan_rc."
            return 2
            ;;
    esac
}

verify_downloaded_media() {
    section_header "SECTION 20: VERIFY DOWNLOADED MEDIA"

    # Restore original launch directory in case earlier menu actions changed cwd
    if [ -n "$LAUNCH_DIR" ] && [ -d "$LAUNCH_DIR" ]; then
        cd "$LAUNCH_DIR" || true
    fi

    brief "Runs a 3-stage security check on a downloaded media file:
       1) Check Header (file signature vs extension)
       2) Actual Container Structure (ffprobe format, streams, attachments)
       3) Malware Signature Scan (ClamAV recursive folder scan)"
    echo ""
    echo -e "  ${CYAN}Working directory:${NC} $(pwd)"
    echo ""

    # List media-looking files in current directory for convenience
    local listed_any=0
    echo -e "  ${BOLD}Files in current folder:${NC}"
    while IFS= read -r entry; do
        listed_any=1
        echo -e "    ${DIM}• $entry${NC}"
    done < <(find . -maxdepth 1 -type f -printf '%f\n' 2>/dev/null | sort | head -n 25)
    if [ $listed_any -eq 0 ]; then
        echo -e "    ${DIM}(no regular files in this folder)${NC}"
    fi
    echo ""

    local input_file
    read -r -e -p "Enter video filename (with extension) or path: " input_file

    # Trim whitespace and matching surrounding quotes
    input_file="${input_file#"${input_file%%[![:space:]]*}"}"
    input_file="${input_file%"${input_file##*[![:space:]]}"}"
    if [[ "$input_file" == \'*\' ]] || [[ "$input_file" == \"*\" ]]; then
        input_file="${input_file:1:${#input_file}-2}"
    fi

    if [ -z "$input_file" ]; then
        warn "No filename provided. Returning to menu."
        return 1
    fi

    if [ ! -e "$input_file" ]; then
        warn "File not found: $input_file"
        return 1
    fi

    if [ ! -f "$input_file" ]; then
        warn "Not a regular file: $input_file"
        return 1
    fi

    if [ ! -s "$input_file" ]; then
        warn "File is empty (0 bytes): $input_file"
        return 1
    fi

    local target_file="$input_file"
    if [ -L "$target_file" ]; then
        local resolved
        resolved="$(readlink -f -- "$target_file")"
        warn "Target is a symlink pointing to: $resolved"
    fi

    local filename target_dir ext ext_lc
    filename="$(basename -- "$target_file")"
    target_dir="$(dirname -- "$target_file")"

    if [[ "$filename" != *.* ]] || [ -z "${filename%.*}" ]; then
        warn "Filename '$filename' has no extension to verify against."
        return 1
    fi

    ext="${filename##*.}"
    ext_lc="${ext,,}"

    if [ -x "$target_file" ]; then
        warn "Security notice: '$filename' has executable (+x) permissions!"
        read -r -p "Strip executable permission (chmod a-x)? [Y/n]: " strip_x
        if [[ "${strip_x,,}" != "n" ]]; then
            chmod a-x -- "$target_file" && success "Removed executable bit from '$filename'."
        fi
    fi

    local file_size file_sha256
    file_size="$(du -h -- "$target_file" | awk '{print $1}')"
    file_sha256="$(sha256sum -- "$target_file" | awk '{print $1}')"

    echo ""
    echo -e "  ${CYAN}Target File:${NC} $target_file ($file_size)"
    echo -e "  ${CYAN}Extension  :${NC} .$ext_lc"
    echo -e "  ${CYAN}SHA-256    :${NC} $file_sha256"
    echo ""

    local status_header="FAIL" status_container="SKIPPED" status_clamav="SKIPPED"
    CONTAINER_HAS_WARNINGS=0

    # --- Test 1: Check Header ---
    if _media_check_header "$target_file" "$ext_lc"; then
        status_header="PASS"
    else
        echo ""
        read -r -p "Check 1 failed. Still run ClamAV scan on '$target_dir' to inspect for malware? [y/N]: " force_clam
        if [[ "${force_clam,,}" == "y" ]]; then
            _media_check_clamav "$target_dir" "$target_file"
            case $? in
                0) status_clamav="CLEAN" ;;
                1) status_clamav="INFECTED" ;;
                *) status_clamav="ERROR" ;;
            esac
        fi
        echo ""
        echo -e "  ${RED}${BOLD}VERDICT: DO NOT OPEN — Header check failed!${NC}"
        echo -e "  ${DIM}[1] Header: $status_header | [2] Container: $status_container | [3] ClamAV: $status_clamav${NC}"
        wait_step
        return 1
    fi
    wait_step

    # --- Test 2: Actual Container Structure ---
    if _media_check_container "$target_file" "$ext_lc"; then
        if [ "$CONTAINER_HAS_WARNINGS" -eq 1 ]; then
            status_container="WARN"
        else
            status_container="PASS"
        fi
    else
        echo ""
        read -r -p "Check 2 failed. Still run ClamAV scan on '$target_dir' to inspect for malware? [y/N]: " force_clam2
        if [[ "${force_clam2,,}" == "y" ]]; then
            _media_check_clamav "$target_dir" "$target_file"
            case $? in
                0) status_clamav="CLEAN" ;;
                1) status_clamav="INFECTED" ;;
                *) status_clamav="ERROR" ;;
            esac
        fi
        echo ""
        echo -e "  ${RED}${BOLD}VERDICT: DO NOT OPEN — Container check failed!${NC}"
        echo -e "  ${DIM}[1] Header: $status_header | [2] Container: $status_container | [3] ClamAV: $status_clamav${NC}"
        wait_step
        return 1
    fi
    wait_step

    # --- Test 3: ClamAV Malware Scan ---
    _media_check_clamav "$target_dir" "$target_file"
    case $? in
        0) status_clamav="CLEAN" ;;
        1) status_clamav="INFECTED" ;;
        *) status_clamav="ERROR" ;;
    esac

    echo ""
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "   ${BOLD}MEDIA SECURITY REPORT CARD${NC}"
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "  ${CYAN}File   :${NC} $target_file ($file_size)"
    echo -e "  ${CYAN}SHA-256:${NC} $file_sha256"
    echo -e "  ${CYAN}[1/3] Header Signature   :${NC} $status_header"
    echo -e "  ${CYAN}[2/3] Container Structure:${NC} $status_container"
    echo -e "  ${CYAN}[3/3] ClamAV Malware Scan:${NC} $status_clamav"
    echo ""

    if [ "$status_clamav" = "INFECTED" ]; then
        echo -e "  ${RED}${BOLD}FINAL VERDICT: INFECTED — DO NOT OPEN! Quarantine or delete immediately.${NC}"
    elif [ "$status_container" = "WARN" ] || [ "$status_clamav" = "ERROR" ]; then
        echo -e "  ${YELLOW}${BOLD}FINAL VERDICT: REVIEW WARNINGS BEFORE OPENING.${NC}"
    else
        echo -e "  ${GREEN}${BOLD}FINAL VERDICT: ALL 3 CHECKS PASSED — Media file looks clean.${NC}"
    fi
    echo ""
    wait_step
}

# ==============================================================================
# SECTION 21: QUICK REFERENCE (Useful Commands)
# ==============================================================================

show_quick_reference() {
    section_header "QUICK REFERENCE :: Useful Commands"

    # ── Bluetooth ──
    echo -e "  ${BLUE}${BOLD}┌────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${BLUE}${BOLD}│${NC}  ${BOLD}🔵 BLUETOOTH${NC}                                          ${BLUE}${BOLD}│${NC}"
    echo -e "  ${BLUE}${BOLD}└────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${CYAN}bluetoothctl power on${NC}              ${DIM}# turn on${NC}"
    echo -e "  ${CYAN}bluetoothctl power off${NC}             ${DIM}# turn off${NC}"
    echo -e "  ${CYAN}bluetoothctl show${NC}                  ${DIM}# controller status${NC}"
    echo -e "  ${CYAN}bluetoothctl scan on${NC}               ${DIM}# discover devices${NC}"
    echo -e "  ${CYAN}bluetoothctl scan off${NC}              ${DIM}# stop scanning${NC}"
    echo -e "  ${CYAN}bluetoothctl devices${NC}               ${DIM}# list known devices${NC}"
    echo -e "  ${CYAN}bluetoothctl pair XX:XX:..${NC}         ${DIM}# pair${NC}"
    echo -e "  ${CYAN}bluetoothctl trust XX:XX:..${NC}        ${DIM}# trust${NC}"
    echo -e "  ${CYAN}bluetoothctl connect XX:XX:..${NC}      ${DIM}# connect${NC}"
    echo -e "  ${CYAN}bluetoothctl disconnect XX:XX:..${NC}   ${DIM}# disconnect${NC}"
    echo -e "  ${CYAN}bluetoothctl info XX:XX:..${NC}         ${DIM}# device details${NC}"
    echo -e "  ${CYAN}bluetoothctl remove XX:XX:..${NC}       ${DIM}# unpair/forget${NC}"
    echo -e "  ${MAGENTA}  ── File Transfer (OBEX) ──${NC}"
    echo -e "  ${CYAN}bluetooth-sendto${NC}                   ${DIM}# GUI send file dialog${NC}"
    echo -e "  ${MAGENTA}  ── Services ──${NC}"
    echo -e "  ${CYAN}systemctl status bluetooth${NC}         ${DIM}# core BT service${NC}"
    echo -e "  ${CYAN}systemctl --user status obex${NC}       ${DIM}# file transfer service${NC}"
    echo -e "  ${CYAN}systemctl --user restart obex${NC}      ${DIM}# restart OBEX${NC}"
    echo ""

    # ── Audio ──
    echo -e "  ${BLUE}${BOLD}┌────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${BLUE}${BOLD}│${NC}  ${BOLD}🔊 AUDIO (PipeWire)${NC}                                   ${BLUE}${BOLD}│${NC}"
    echo -e "  ${BLUE}${BOLD}└────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${CYAN}pactl info${NC}                         ${DIM}# audio server info${NC}"
    echo -e "  ${CYAN}pactl list sinks short${NC}             ${DIM}# list output devices${NC}"
    echo -e "  ${CYAN}pactl list sources short${NC}           ${DIM}# list input devices (mic)${NC}"
    echo -e "  ${CYAN}pactl set-sink-volume @DEFAULT_SINK@ 80%${NC}  ${DIM}# set volume${NC}"
    echo -e "  ${CYAN}pactl set-sink-mute @DEFAULT_SINK@ toggle${NC} ${DIM}# mute/unmute${NC}"
    echo -e "  ${CYAN}pavucontrol${NC}                        ${DIM}# GUI volume mixer${NC}"
    echo -e "  ${CYAN}alsamixer${NC}                          ${DIM}# TUI mixer${NC}"
    echo ""

    # ── GPU ──
    echo -e "  ${BLUE}${BOLD}┌────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${BLUE}${BOLD}│${NC}  ${BOLD}🎮 GPU & DISPLAY${NC}                                      ${BLUE}${BOLD}│${NC}"
    echo -e "  ${BLUE}${BOLD}└────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${CYAN}lspci -k | grep -A2 VGA${NC}            ${DIM}# GPU info & driver${NC}"
    echo -e "  ${CYAN}glxinfo | grep 'OpenGL renderer'${NC}   ${DIM}# active renderer${NC}"
    echo -e "  ${CYAN}vainfo${NC}                             ${DIM}# VA-API (hw video decode)${NC}"
    echo -e "  ${CYAN}radeontop${NC}                          ${DIM}# AMD GPU monitor${NC}"
    echo -e "  ${CYAN}nvidia-smi${NC}                         ${DIM}# NVIDIA GPU monitor${NC}"
    echo -e "  ${CYAN}xrandr${NC}                             ${DIM}# display/resolution info${NC}"
    echo ""

    # ── Webcam ──
    echo -e "  ${BLUE}${BOLD}┌────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${BLUE}${BOLD}│${NC}  ${BOLD}📷 WEBCAM${NC}                                             ${BLUE}${BOLD}│${NC}"
    echo -e "  ${BLUE}${BOLD}└────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${CYAN}v4l2-ctl --list-devices${NC}            ${DIM}# list camera devices${NC}"
    echo -e "  ${CYAN}guvcview${NC}                           ${DIM}# open camera preview${NC}"
    echo -e "  ${CYAN}sudo fuser -v /dev/video0${NC}          ${DIM}# who is using camera?${NC}"
    echo -e "  ${CYAN}sudo modprobe -r uvcvideo${NC}          ${DIM}# disable camera${NC}"
    echo -e "  ${CYAN}sudo modprobe uvcvideo${NC}             ${DIM}# re-enable camera${NC}"
    echo ""

    # ── Media Security ──
    echo -e "  ${BLUE}${BOLD}┌────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${BLUE}${BOLD}│${NC}  ${BOLD}🛡  MEDIA SECURITY${NC}                                    ${BLUE}${BOLD}│${NC}"
    echo -e "  ${BLUE}${BOLD}└────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${CYAN}file video.mkv${NC}                     ${DIM}# check magic header${NC}"
    echo -e "  ${CYAN}ffprobe -v error -show_format -show_streams video.mkv${NC}"
    echo -e "  ${CYAN}sudo freshclam${NC}                     ${DIM}# update ClamAV DB${NC}"
    echo -e "  ${CYAN}clamscan -r --infected .${NC}           ${DIM}# scan folder for malware${NC}"
    echo ""

    # ── System ──
    echo -e "  ${BLUE}${BOLD}┌────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${BLUE}${BOLD}│${NC}  ${BOLD}🖥  SYSTEM${NC}                                             ${BLUE}${BOLD}│${NC}"
    echo -e "  ${BLUE}${BOLD}└────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${CYAN}sudo pacman -Syu${NC}                   ${DIM}# full system update${NC}"
    echo -e "  ${CYAN}pacman -Qs <package>${NC}              ${DIM}# search installed pkgs${NC}"
    echo -e "  ${CYAN}pacman -Qi <package>${NC}              ${DIM}# package info${NC}"
    echo -e "  ${CYAN}systemctl status <service>${NC}        ${DIM}# check service status${NC}"
    echo -e "  ${CYAN}systemctl restart <service>${NC}       ${DIM}# restart a service${NC}"
    echo -e "  ${CYAN}journalctl -xe${NC}                    ${DIM}# recent system logs${NC}"
    echo -e "  ${CYAN}htop${NC}                               ${DIM}# process monitor${NC}"
    echo -e "  ${CYAN}fc-list | grep <font>${NC}             ${DIM}# check installed fonts${NC}"
    echo -e "  ${CYAN}plasmashell --replace &${NC}           ${DIM}# restart Plasma shell${NC}"
    echo ""
    wait_step
}

# ==============================================================================
# MAIN LOOP
# ==============================================================================

while true; do
    show_menu
    case $opt in
        # 🛠 Tools & Managers (FIRST — installs YAY needed by others)
        1) install_tools ;;
        2) install_secure_manager ;;
        3) install_g_manager ;;
        4) install_git_helper ;;
        # 🔊 Audio & Sound
        5) install_audio ;;
        6) install_audio_production ;;
        # 🎮 GPU & Display
        7) install_amd_gpu ;;
        8) install_nvidia ;;
        # 🎬 Media & Production
        9) install_vlc ;;
        10) install_obs_studio ;;
        11) setup_webcam ;;
        # 💻 Virtualization
        12) install_qemu_kvm ;;
        # 🖥 Desktop & Customization
        13) apply_arabic_font ;;
        14) download_wallpapers ;;
        # 🔌 Hardware & Devices
        15) install_bluetooth ;;
        16) test_flash_drive ;;
        17) setup_mtp_phone ;;
        # 🕹 Gaming
        18) install_gaming_tools ;;
        # 🛡 Security & Verification
        19) verify_downloaded_media ;;
        # ───
        20) show_quick_reference ;;
        21) echo -e "\n${CYAN}Thanks for using arch-forge. Happy hacking!${NC}"; exit 0 ;;
        *) warn "Invalid option." ;;
    esac
    echo ""
    read -p "Press Enter to return to the menu..."
done
