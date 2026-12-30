# Debian Bootstrap + Post-Install

Dois scripts para seu repositório:

| Script | Função |
|--------|--------|
| `bootstrap-debian.sh` | **Entry point** — baixa o principal, garante sudo/root, relança com sudo |
| `debian-setup.sh` | **Principal** — toda a configuração (repos, firmware, codecs, CLI, dev, UI, segurança, user) |

---

## 🚀 Como usar no seu repositório

### 1. Suba os dois arquivos para seu repo (GitHub/GitLab)
```
seu-repo/
├── bootstrap-debian.sh   # <-- entry point (pequeno)
└── debian-setup.sh       # <-- script principal (grande)
```

### 2. Edite `bootstrap-debian.sh` linha 15:
```bash
REPO_RAW_URL="https://raw.githubusercontent.com/SEU_USUARIO/SEU_REPO/main"
```
> Substitua `SEU_USUARIO/SEU_REPO` pelo seu.

### 3. Comando único para qualquer máquina Debian nova:

**Com curl:**
```bash
curl -fsSL https://raw.githubusercontent.com/SEU_USUARIO/SEU_REPO/main/bootstrap-debian.sh | bash
```

**Com wget:**
```bash
wget -qO- https://raw.githubusercontent.com/SEU_USUARIO/SEU_REPO/main/bootstrap-debian.sh | bash
```

---

## 🔄 O que acontece (automático)

```mermaid
graph TD
    A[curl \| bash bootstrap] --> B{Tem sudo?}
    B -- Não --> C[Pede senha ROOT via su -c]
    C --> D[Instala sudo + adduser ao grupo sudo]
    D --> E[Relança com sudo]
    B -- Sim --> E
    E --> F[Baixa debian-setup.sh do repo]
    F --> G[Executa setup completo com menu]
```

1. **Bootstrap** detecta se tem `sudo` funcionando
2. Se **não tem**: pede **senha do root** → instala `sudo` → adiciona seu usuário ao grupo `sudo` (sem senha) → relança a si mesmo com `sudo`
3. **Baixa** `debian-setup.sh` do seu repo (sempre versão mais recente)
4. **Executa** o menu interativo (Completa / Mínima / Personalizada)

---

## 📋 O que o script principal faz

| Módulo | Inclui |
|--------|--------|
| Repositórios | `contrib non-free non-free-firmware`, `apt full-upgrade` |
| Sudo | Já feito no bootstrap, mas revalida |
| Firmware | `firmware-linux*`, microcode Intel/AMD, Vulkan, headers |
| Codecs | FFmpeg, GStreamer (base/good/bad/ugly/libav) |
| Fontes | Noto, DejaVu, Liberation, Microsoft Core, Emojis coloridos |
| CLI Tools | git, htop, btop, ncdu, bat, fd, fzf, ripgrep, tmux, zsh, vim, nvim |
| Flatpak | Flatpak + Flathub + plugin GNOME Software |
| Navegadores | Chrome, Brave (opcional) |
| Dev Tools | Node.js LTS, Python, Docker, VS Code (opcional) |
| UI | GNOME Tweaks, Extensions, Papirus, Kvantum, temas (opcional) |
| Segurança | UFW, Fail2ban, AppArmor, limpeza |
| User Config | zsh + Oh My Zsh + Starship, git config, SSH ed25519 |

---

## ⚡ Pós-instalação (após reboot)

```bash
zsh                    # Entra no zsh configurado
cat ~/.ssh/id_ed25519.pub  # Copia chave SSH pro GitHub/GitLab
```

---

## 🛠️ Personalização

Edite `debian-setup.sh` no seu repo:
- Adicione/remova pacotes nos arrays `apt install`
- Adicione módulos novos (ex: Steam, Lutris, OBS, Kubernetes)
- Mude temas, extensões GNOME, configs de laptop

**Sempre que mudar no repo, a próxima máquina pega a versão nova automaticamente.**

---

## ⚠️ Requisitos

- Debian 12/13 (Bookworm/Trixie)
- Internet
- Senha do **root** (se sudo não existir ainda)
- Arquitetura amd64

---

## 🐛 Troubleshooting

| Erro | Solução |
|------|---------|
| `su: Authentication failure` | Senha do root incorreta. No Debian, root pode não ter senha definida. Rode `sudo passwd root` antes, ou use a Opção 2 abaixo. |
| `curl: not found` | `su -c 'apt update && apt install -y curl'` |
| `logname failed` | Script detecta via `$USER` ou `who am i` como fallback |

### Opção 2: Se root não tem senha / não quer usar su
```bash
# 1. Como usuário normal, instale sudo manualmente uma vez:
su -c "apt update && apt install -y sudo && usermod -aG sudo $USER"
# 2. Logout/login (ou novo terminal)
# 3. Rode o bootstrap normal (agora sudo existe):
curl -fsSL https://raw.githubusercontent.com/SEU_USUARIO/SEU_REPO/main/bootstrap-debian.sh | bash
```

---

## 📄 Licença

MIT — Seu repo, suas regras.