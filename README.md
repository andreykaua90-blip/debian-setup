# Debian Bootstrap + Post-Install

Configuração automatizada de pós-instalação do Debian 12/13 (Bookworm/Trixie).  
Dois scripts: um entry point que resolve sudo/root, e o principal com menu interativo.

---

## 🚀 Uso rápido

```bash
# Com curl
curl -fsSL https://raw.githubusercontent.com/andreykaua90-blip/debian-setup/main/bootstrap-debian.sh | bash

# Com wget
wget -qO- https://raw.githubusercontent.com/andreykaua90-blip/debian-setup/main/bootstrap-debian.sh | bash
```

> **Funciona em Debian limpo** — o bootstrap detecta se tem `sudo`, se não tem pede senha do **root**, instala sudo, adiciona seu usuário ao grupo `sudo` (sem senha), e relança o script principal.

---

## 📁 Estrutura

```
debian-setup/
├── bootstrap-debian.sh   # Entry point (pequeno, ~60 linhas)
├── debian-setup.sh       # Principal (menu completo)
├── deploy.sh             # Push rápido: ./deploy.sh "msg"
└── README.md
```

---

## ⚙️ O que o script principal faz

| Módulo | Inclui |
|--------|--------|
| **Repositórios** | `contrib non-free non-free-firmware`, `apt full-upgrade` |
| **Sudo** | Instala, adiciona usuário, opcional `NOPASSWD` |
| **Firmware** | `firmware-linux*`, microcode Intel/AMD, Vulkan, headers |
| **Codecs** | FFmpeg, GStreamer (base/good/bad/ugly/libav) |
| **Fontes** | Noto, DejaVu, Liberation, Microsoft Core, Emojis coloridos |
| **CLI Tools** | git, htop, btop, ncdu, bat, fd, fzf, ripgrep, tmux, zsh, vim, nvim |
| **Flatpak** | Flatpak + Flathub + plugin GNOME Software |
| **Navegadores** | Chrome, Brave (opcional) |
| **Dev Tools** | Node.js LTS, Python, Docker, VS Code (opcional) |
| **UI** | GNOME Tweaks, Extensions, Papirus, Kvantum, temas (opcional) |
| **Segurança** | UFW, Fail2ban, AppArmor, limpeza |
| **User Config** | zsh + Oh My Zsh + Starship, git config, SSH ed25519 |

---

## 🎯 Modos de execução

```
============================================
  DEBIAN POST-INSTALL SETUP
============================================
Usuário detectado: andrey

Escolha uma opção:
  1) Instalação COMPLETA (recomendado)
  2) Instalação MÍNIMA (essencial apenas)
  3) Personalizada (escolher módulos)
  4) Sair
```

- **Completa**: tudo acima
- **Mínima**: repos, sudo, firmware, codecs, fontes, CLI, Flatpak, segurança
- **Personalizada**: você marca cada módulo (s/N)

---

## 🔧 Pós-instalação

```bash
# 1. REINICIE (kernel, firmware, grupos)
sudo reboot

# 2. Entre no zsh configurado
zsh

# 3. Adicione chave SSH ao GitHub/GitLab
cat ~/.ssh/id_ed25519.pub
```

---

## 🛠️ Personalização

Edite `debian-setup.sh` no seu fork:
- Adicione/remova pacotes nos arrays `apt install`
- Adicione módulos: Steam, Lutris, OBS, Kubernetes, dotfiles, etc.
- Mude temas, extensões GNOME, configs de laptop

**Sempre que mudar no repo, a próxima máquina pega a versão nova automaticamente.**

---

## ⚠️ Requisitos

- Debian 12 (Bookworm) ou 13 (Trixie)
- Conexão com internet
- Senha do **root** (se sudo não existir ainda)
- Arquitetura amd64 (x86_64)

---

## 🐛 Troubleshooting

| Erro | Solução |
|------|---------|
| `su: Authentication failure` | Senha do root incorreta. No Debian, root pode não ter senha. Rode `sudo passwd root` antes, ou use a Opção 2 abaixo. |
| `curl: not found` | `su -c 'apt update && apt install -y curl'` |
| `logname failed` | Script detecta via `$USER` ou `who am i` como fallback |

**Opção 2: Se root não tem senha / não quer usar su**
```bash
# 1. Instale sudo manualmente uma vez:
su -c "apt update && apt install -y sudo && usermod -aG sudo $USER"
# 2. Logout/login (ou novo terminal)
# 3. Rode o bootstrap normal (agora sudo existe):
curl -fsSL https://raw.githubusercontent.com/andreykaua90-blip/debian-setup/main/bootstrap-debian.sh | bash
```

---

## 📄 Licença

MIT — Seu repo, suas regras.