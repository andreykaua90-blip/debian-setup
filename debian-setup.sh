#!/bin/bash
# ============================================
# Debian Post-Install Setup Script
# Baseado em práticas recomendadas (debian.club style)
# Execute como: sudo ./debian-setup.sh
# ============================================

set -euo pipefail

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Detecta usuário real (não root)
REAL_USER="${SUDO_USER:-$(logname)}"
USER_HOME="/home/${REAL_USER}"

# Garante PATH do root (necessário quando roda via 'su -c')
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[AVISO]${NC} $*"; }
log_error() { echo -e "${RED}[ERRO]${NC} $*"; }

# Verifica se é root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "Execute como root: sudo ./debian-setup.sh"
        log_error "Ou: su -c './debian-setup.sh'"
        exit 1
    fi
}

# Confirmação interativa
confirm() {
    local prompt="$1"
    read -rp "$(echo -e "${YELLOW}[?]${NC} $prompt [s/N]: ")" reply
    [[ "$reply" =~ ^[Ss]$ ]]
}

# ============================================
# MÓDULOS DE CONFIGURAÇÃO
# ============================================

# 1. Atualizar sistema e repositórios
setup_repos_and_update() {
    log_info "Configurando repositórios e atualizando sistema..."
    
    # Backup do sources.list original
    cp /etc/apt/sources.list /etc/apt/sources.list.backup
    
    # Adiciona non-free e contrib (Debian 12+)
    sed -i 's/main$/main contrib non-free non-free-firmware/' /etc/apt/sources.list
    
    apt update && apt full-upgrade -y
    log_ok "Sistema atualizado"
}

# 2. Instalar sudo e configurar usuário
setup_sudo() {
    log_info "Configurando sudo para $REAL_USER..."
    
    apt install -y sudo
    usermod -aG sudo "$REAL_USER"
    
    # Configura sudo sem senha (opcional - comente se não quiser)
    if confirm "Permitir sudo sem senha para $REAL_USER?"; then
        echo "$REAL_USER ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/99-$REAL_USER
        chmod 440 /etc/sudoers.d/99-$REAL_USER
        log_ok "Sudo sem senha configurado"
    else
        log_ok "Usuário adicionado ao grupo sudo (precisa de senha)"
    fi
}

# 3. Firmware e drivers
setup_firmware() {
    log_info "Instalando firmware e drivers..."
    
    apt install -y \
        linux-headers-$(uname -r) \
        firmware-linux \
        firmware-linux-free \
        firmware-linux-nonfree \
        intel-microcode \
        amd64-microcode \
        mesa-vulkan-drivers \
        vulkan-tools
    
    log_ok "Firmware e drivers instalados"
}

# 4. Codecs multimídia
setup_codecs() {
    log_info "Instalando codecs multimídia..."
    
    apt install -y \
        ffmpeg \
        libavcodec-extra \
        gstreamer1.0-plugins-base \
        gstreamer1.0-plugins-good \
        gstreamer1.0-plugins-bad \
        gstreamer1.0-plugins-ugly \
        gstreamer1.0-libav
    
    log_ok "Codecs instalados"
}

# 5. Fontes (inclui Microsoft fonts)
setup_fonts() {
    log_info "Instalando fontes..."
    
    apt install -y \
        fonts-dejavu-core \
        fonts-liberation2 \
        fonts-noto-core \
        fonts-noto-color-emoji \
        fonts-crosextra-caladea \
        fonts-crosextra-carlito
    
    # Microsoft fonts (aceita EULA automaticamente)
    echo "ttf-mscorefonts-installer msttcorefonts/accepted-mscorefonts-eula select true" | debconf-set-selections
    apt install -y ttf-mscorefonts-installer
    
    fc-cache -fv
    log_ok "Fontes instaladas"
}

# 6. Ferramentas essenciais CLI
setup_cli_tools() {
    log_info "Instalando ferramentas de linha de comando..."
    
    apt install -y \
        curl wget git unzip p7zip-full \
        htop btop ncdu tree jq \
        bat fd-find ripgrep fzf \
        vim neovim nano \
        tmux zsh \
        rsync cron anacron \
        ufw fail2ban \
        man-db manpages-pt-br
    
    # Alias para bat/fdfind (Debian usa nomes diferentes)
    ln -sf /usr/bin/batcat /usr/local/bin/bat 2>/dev/null || true
    ln -sf /usr/bin/fdfind /usr/local/bin/fd 2>/dev/null || true
    
    log_ok "Ferramentas CLI instaladas"
}

# 7. Flatpak + Flathub
setup_flatpak() {
    log_info "Configurando Flatpak e Flathub..."
    
    apt install -y flatpak gnome-software-plugin-flatpak
    flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    
    log_ok "Flatpak configurado"
}

# 8. Navegadores (opcional)
setup_browsers() {
    if ! confirm "Instalar navegadores adicionais (Chrome, Brave, Vivaldi)?"; then
        return
    fi
    
    log_info "Instalando navegadores..."
    
    # Google Chrome
    wget -qO- https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor > /etc/apt/trusted.gpg.d/google.gpg
    echo "deb [arch=amd64] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list
    
    # Brave
    curl -fsSLo /etc/apt/trusted.gpg.d/brave-browser-archive-keyring.gpg https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
    echo "deb [arch=amd64 signed-by=/etc/apt/trusted.gpg.d/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" > /etc/apt/sources.list.d/brave-browser.list
    
    apt update
    apt install -y google-chrome-stable brave-browser
    
    log_ok "Navegadores instalados"
}

# 9. Desenvolvimento (opcional)
setup_dev() {
    if ! confirm "Instalar ferramentas de desenvolvimento (Node, Python, Docker, VS Code)?"; then
        return
    fi
    
    log_info "Instalando ferramentas de desenvolvimento..."
    
    # Node.js (via NodeSource)
    curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -
    
    # Docker
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" > /etc/apt/sources.list.d/docker.list
    
    # VS Code
    wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > /etc/apt/trusted.gpg.d/microsoft.gpg
    echo "deb [arch=amd64 signed-by=/etc/apt/trusted.gpg.d/microsoft.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list
    
    apt update
    apt install -y \
        nodejs \
        python3 python3-pip python3-venv \
        docker-ce docker-ce-cli containerd.io docker-compose-plugin \
        code
    
    # Adiciona usuário ao grupo docker
    usermod -aG docker "$REAL_USER"
    
    log_ok "Ferramentas de desenvolvimento instaladas"
}

# 10. Interface gráfica (temas, ícones, tweaks)
setup_ui() {
    log_info "Configurando interface gráfica..."
    
    apt install -y \
        gnome-tweaks \
        gnome-shell-extensions \
        chrome-gnome-shell \
        papirus-icon-theme \
        adwaita-qt \
        kvantum
    
    # Tema GTK adicional (opcional)
    if confirm "Instalar temas adicionais (Catppuccin, Dracula)?"; then
        flatpak install -y flathub org.gtk.Gtk3theme.Catppuccin-Macchiato
        flatpak install -y flathub org.gtk.Gtk3theme.Dracula
    fi
    
    log_ok "Interface configurada"
}

# 11. Segurança e firewall
setup_security() {
    log_info "Configurando segurança..."
    
    # UFW
    ufw default deny incoming
    ufw default allow outgoing
    ufw allow ssh
    ufw --force enable
    
    # Fail2ban
    systemctl enable --now fail2ban
    
    # AppArmor
    systemctl enable --now apparmor
    
    # Remove pacotes desnecessários
    apt autoremove -y --purge
    apt autoclean
    
    log_ok "Segurança configurada"
}

# 12. Configurações do usuário (dotfiles, shell, git)
setup_user_config() {
    log_info "Configurando ambiente do usuário $REAL_USER..."
    
    sudo -u "$REAL_USER" bash << EOF
set -euo pipefail

# Zsh como shell padrão
if command -v zsh >/dev/null; then
    chsh -s \$(which zsh)
fi

# Oh My Zsh (se não existir)
if [[ ! -d "\$HOME/.oh-my-zsh" ]]; then
    RUNZSH=no CHSH=no sh -c "\$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

# Starship prompt
if ! command -v starship >/dev/null; then
    curl -sS https://starship.rs/install.sh | sh -s -- -y
fi

# Git config (se não configurado)
if [[ -z "\$(git config --global user.name 2>/dev/null)" ]]; then
    read -rp "Git user.name: " gname
    read -rp "Git user.email: " gemail
    git config --global user.name "\$gname"
    git config --global user.email "\$gemail"
    git config --global init.defaultBranch main
    git config --global pull.rebase false
fi

# SSH key (se não existir)
if [[ ! -f "\$HOME/.ssh/id_ed25519" ]]; then
    read -rp "Gerar chave SSH ed25519? [s/N]: " sshreply
    if [[ "\$sshreply" =~ ^[Ss]$ ]]; then
        read -rp "Email para chave SSH: " sshemail
        ssh-keygen -t ed25519 -C "\$sshemail" -f "\$HOME/.ssh/id_ed25519" -N ""
        echo "Chave pública (adicione ao GitHub/GitLab):"
        cat "\$HOME/.ssh/id_ed25519.pub"
    fi
fi
EOF
    
    log_ok "Configurações do usuário aplicadas"
}

# 13. Limpeza final
final_cleanup() {
    log_info "Limpando..."
    
    apt autoremove -y --purge
    apt autoclean
    rm -f /var/cache/apt/archives/*.deb
    
    # Atualiza initramfs para firmware
    update-initramfs -u
    
    log_ok "Limpeza concluída"
}

# ============================================
# MENU PRINCIPAL
# ============================================

show_menu() {
    echo
    echo "============================================"
    echo "  DEBIAN POST-INSTALL SETUP"
    echo "============================================"
    echo "Usuário detectado: $REAL_USER"
    echo
    echo "Escolha uma opção:"
    echo "  1) Instalação COMPLETA (recomendado)"
    echo "  2) Instalação MÍNIMA (essencial apenas)"
    echo "  3) Personalizada (escolher módulos)"
    echo "  4) Sair"
    echo
    read -rp "Opção [1-4]: " choice
    
    case $choice in
        1) run_full ;;
        2) run_minimal ;;
        3) run_custom ;;
        4) exit 0 ;;
        *) log_error "Opção inválida"; show_menu ;;
    esac
}

run_full() {
    log_info "Iniciando instalação COMPLETA..."
    setup_repos_and_update
    setup_sudo
    setup_firmware
    setup_codecs
    setup_fonts
    setup_cli_tools
    setup_flatpak
    setup_browsers
    setup_dev
    setup_ui
    setup_security
    setup_user_config
    final_cleanup
    show_final_message
}

run_minimal() {
    log_info "Iniciando instalação MÍNIMA..."
    setup_repos_and_update
    setup_sudo
    setup_firmware
    setup_codecs
    setup_fonts
    setup_cli_tools
    setup_flatpak
    setup_security
    final_cleanup
    show_final_message
}

run_custom() {
    log_info "Modo personalizado - selecione os módulos:"
    
    confirm "1. Repositórios e atualização?" && setup_repos_and_update
    confirm "2. Sudo e usuário?" && setup_sudo
    confirm "3. Firmware e drivers?" && setup_firmware
    confirm "4. Codecs multimídia?" && setup_codecs
    confirm "5. Fontes?" && setup_fonts
    confirm "6. Ferramentas CLI?" && setup_cli_tools
    confirm "7. Flatpak + Flathub?" && setup_flatpak
    confirm "8. Navegadores extras?" && setup_browsers
    confirm "9. Ferramentas de desenvolvimento?" && setup_dev
    confirm "10. Interface gráfica (temas/tweaks)?" && setup_ui
    confirm "11. Segurança (firewall/fail2ban)?" && setup_security
    confirm "12. Configurações do usuário (zsh/git/ssh)?" && setup_user_config
    
    final_cleanup
    show_final_message
}

show_final_message() {
    echo
    echo "============================================"
    echo -e "${GREEN}  INSTALAÇÃO CONCLUÍDA!${NC}"
    echo "============================================"
    echo
    echo "Próximos passos recomendados:"
    echo "  1. REINICIE o sistema: sudo reboot"
    echo "  2. Após reboot, abra o terminal e rode:"
    echo "     zsh          # Se instalou Oh My Zsh"
    echo "     starship     # Prompt moderno"
    echo "  3. Configure GNOME Extensions em: https://extensions.gnome.org"
    echo "  4. Adicione sua chave SSH ao GitHub/GitLab"
    echo
    echo "Logs em: /var/log/apt/history.log"
    echo
}

# ============================================
# ENTRY POINT
# ============================================

main() {
    check_root
    show_menu
}

main "$@"