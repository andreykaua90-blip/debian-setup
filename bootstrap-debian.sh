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
    # 1. Já tem sudo funcionando (sem senha)?
    if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
        log_ok "sudo já configurado e funcionando (sem senha)"
        return 0
    fi

    # 2. Tem sudo mas precisa de senha?
    if command -v sudo >/dev/null 2>&1 && sudo -v 2>/dev/null; then
        log_ok "sudo disponível (vai pedir senha quando necessário)"
        return 0
    fi

    # 3. Não tem sudo - tenta via root (su)
    log_warn "sudo não disponível. Tentando obter root..."

    # Verifica se root tem senha (conta desbloqueada)
    if su -c "true" 2>/dev/null; then
        log_info "Root acessível. Configurando sudo..."
        su -c "
            export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
            apt update -qq && apt install -y -qq sudo >/dev/null
            usermod -aG sudo '$REAL_USER'
            echo '$REAL_USER ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/99-bootstrap
            chmod 440 /etc/sudoers.d/99-bootstrap
        "
        log_ok "sudo instalado e '$REAL_USER' adicionado ao grupo sudo (sem senha)"
        log_info "Relançando com sudo..."
        exec sudo -E bash "$0" "$@"
    fi

    # 4. Root travado (padrão Debian) - tenta pkexec (PolicyKit GUI)
    if command -v pkexec >/dev/null 2>&1; then
        log_info "Tentando via pkexec (PolicyKit)..."
        if pkexec bash -c "
            export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
            apt update -qq && apt install -y -qq sudo >/dev/null
            usermod -aG sudo '$REAL_USER'
            echo '$REAL_USER ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/99-bootstrap
            chmod 440 /etc/sudoers.d/99-bootstrap
        " 2>/dev/null; then
            log_ok "sudo instalado via pkexec"
            log_info "Relançando com sudo..."
            exec sudo -E bash "$0" "$@"
        fi
    fi

    # 5. Falhou tudo - instruções manuais claras
    echo
    log_error "Não foi possível obter root automaticamente."
    echo
    echo -e "${YELLOW}==========================================${NC}"
    echo -e "${YELLOW}  AÇÃO NECESSÁRIA (copie e cole):${NC}"
    echo -e "${YELLOW}==========================================${NC}"
    echo
    echo -e "${BLUE}# Abra OUTRO terminal (Ctrl+Alt+T) e rode:${NC}"
    echo
    echo -e "  ${GREEN}su -c \"apt update && apt install -y sudo && usermod -aG sudo $REAL_USER\"${NC}"
    echo
    echo -e "${BLUE}# Se 'su' falhar (root sem senha), use o GRUB:${NC}"
    echo -e "  1. Reinicie, no GRUB edite a linha do kernel (tecla 'e')"
    echo -e "  2. Adicione: ${GREEN}init=/bin/bash${NC}"
    echo -e "  3. Ctrl+X para bootar"
    echo -e "  4. ${GREEN}mount -o remount,rw /${NC}"
    echo -e "  5. ${GREEN}passwd root${NC}  (defina senha)"
    echo -e "  6. ${GREEN}reboot${NC}"
    echo -e "  7. Depois rode este script de novo"
    echo
    echo -e "${BLUE}# Após configurar sudo, rode novamente:${NC}"
    echo -e "  ${GREEN}curl -fsSL $REPO_RAW_URL/bootstrap-debian.sh | bash${NC}"
    echo
    exit 1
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