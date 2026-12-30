# Equipe de IA com modelos grátis

1. Instale o Node.js e rode: npm install -g opencode-ai
2. Crie uma chave em https://build.nvidia.com (pode pedir verificação por telefone).
3. Copie AGENTS.md e a pasta .opencode (é oculta) para a raiz do seu projeto.
4. Abra o terminal no projeto e rode: opencode
5. Digite /connect, escolha NVIDIA e cole a chave.
6. Digite /models para ver os IDs disponíveis.
7. Em cada arquivo de .opencode/agents, apague o "# " da linha model e cole o ID.
   Sem isso, todos usam o modelo que você escolher em /models.
8. Reinicie o opencode e selecione o agente "chefe" (tecla Tab).

Sugestão (confira se ainda aparecem como grátis):
- chefe: Kimi K3.1 Pro
- planejador: GLM 5.3 Flash
- revisor: Nemotron 3 Ultra
- reserva: MiniMax M3.1 Flash

Erro 429 = limite de uso: espere um minuto ou troque de modelo.
O uso grátis da NVIDIA é para testes e aprendizado, não para produção.
