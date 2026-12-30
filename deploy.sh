#!/bin/bash
# deploy.sh - Push rápido para o GitHub
# Uso: ./deploy.sh "mensagem do commit"

set -euo pipefail

MSG="${1:-Atualização $(date '+%Y-%m-%d %H:%M')}"

echo "📦 Adicionando arquivos..."
git add .

echo "📝 Commit: $MSG"
git commit -m "$MSG" || echo "Nada para commitar"

echo "🚀 Enviando para GitHub..."
git push -u origin main

echo "✅ Feito! Repo: https://github.com/andreykaua90-blip/debian-setup"