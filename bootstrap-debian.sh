#!/bin/bash
# ============================================
# Debian Bootstrap + Post-Install
# Uso: curl -fsSL https://seu-repo/bootstrap-debian.sh | bash
#      ou: wget -qO- https://seu-repo/bootstrap-debian.sh | bash
# ============================================

set -euo pipefail

# --- CONFIGURAÇÃO DO REPOSITÓRIO ---
REPO_RAW_URL="https://raw.githubusercontent.com/andreykaua90-blip/debian-setup/main"
SCRIPT_NAME="debian-setup.sh"
# ------------------------------------

export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[AVISO]${NC} $*"; }
log_error() { echo -e "${RED}[ERRO]${NC} $*"; }

# Detecta usuário real (quem chamou curl/wget)
REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || echo $USER)}"
[[ "$REAL_USER" == "root" ]] && REAL_USER=$(logname 2>/dev/null || who am i | awk '{print $1}')

# ============================================
# BOOTSTRAP: garante sudo + usuário no grupo sudo
# ============================================
bootstrap_sudo() {
    if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
        log_ok "sudo já configurado e funcionando"
        return 0
    fi

    log_warn "sudo não disponível ou sem permissão. Preciso de root para configurar."

    # Tenta com su -c (pede senha do root)
    log_info "Digite a senha do ROOT para instalar sudo e adicionar '$REAL_USER' ao grupo sudo:"
    
    su -c "
        export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
        apt update -qq && apt install -y -qq sudo >/dev/null
        usermod -aG sudo '$REAL_USER'
        echo '$REAL_USER ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/99-bootstrap
        chmod 440 /etc/sudoers.d/99-bootstrap
    " || {
        log_error "Falha ao configurar sudo via root. Verifique a senha."
        exit 1
    }

    log_ok "sudo instalado e '$REAL_USER' adicionado ao grupo sudo (sem senha)"

    # Relança o script com sudo
    log_info "Relançando com sudo..."
    exec sudo -E bash "$0" "$@"
}

# ============================================
# BAIXA O SCRIPT PRINCIPAL DO REPO
# ============================================
fetch_main_script() {
    local target="/tmp/${SCRIPT_NAME}"
    log_info "Baixando script principal do repositório..."
    
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "${REPO_RAW_URL}/${SCRIPT_NAME}" -o "$target"
    elif command -v wget >/dev/null 2>&1; then
        wget -q "${REPO_RAW_URL}/${SCRIPT_NAME}" -O "$target"
    else
        log_error "Nem curl nem wget encontrados. Instale um deles primeiro."
        exit 1
    fi

    chmod +x "$target"
    echo "$target"
}

# ============================================
# ENTRY POINT
# ============================================
main() {
    log_info "Debian Bootstrap - Usuário: $REAL_USER"

    # 1. Garante sudo (bootstrap)
    bootstrap_sudo

    # 2. Baixa script principal do repo
    MAIN_SCRIPT=$(fetch_main_script)

    # 3. Executa script principal
    log_info "Iniciando configuração completa..."
    exec sudo -E bash "$MAIN_SCRIPT" "$@"
}

main "$@"