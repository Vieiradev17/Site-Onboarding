"""
╔════════════════════════════════════════════════════════════════╗
║           DOCUMENTAÇÃO DO FRONTEND - VILLELATECH TRAINING       ║
╚════════════════════════════════════════════════════════════════╝

Essa é uma aplicação web single-page (SPA) com roteamento client-side,
construída com HTML/CSS/JavaScript vanilla (sem frameworks).
Integração com Supabase para autenticação e gerenciamento de dados.

═══════════════════════════════════════════════════════════════════
📁 ESTRUTURA DE ARQUIVOS
═══════════════════════════════════════════════════════════════════

✅ ARQUIVOS ATIVOS (NECESSÁRIOS):
  
  1. index.html
     - Página HTML principal
     - Contém toda a estrutura DOM
     - Dados iniciais em script type="application/json"
     - Carregamento de scripts externos e internos

  2. styles.css
     - Todos os estilos da aplicação
     - Variáveis CSS para tema (claro/escuro)
     - Componentes reutilizáveis
     - Responsividade mobile-first

  3. app.js (~ 5000+ linhas)
     - Lógica principal da aplicação
     - Gerenciamento de roteamento
     - Eventos e handlers
     - Integração com Supabase
     - Painel administrativo
     - Busca e filtros

  4. supabase-client.js
     - Inicialização do cliente Supabase
     - Configuração de autenticação
     - Monitoramento de requisições

  5. home-builder.js
     - Construção dinâmica da página inicial
     - Gerenciamento de configurações de home
     - Editor de conteúdo visual

  6. learning-progress.js
     - Rastreamento de progresso de aprendizado
     - Sincronização com servidor
     - Monitoramento de reprodução de vídeos
     - Suporte para YouTube e Vimeo

  7. server.js
     - Servidor Node.js local (desenvolvimento)
     - CORS habilitado
     - Suporte a roteamento de SPA

═══════════════════════════════════════════════════════════════════
🗑️ ARQUIVOS REMOVIDOS (DESNECESSÁRIOS):
═══════════════════════════════════════════════════════════════════

  ✗ cleanup-supabase.html - Script de limpeza (histórico)
  ✗ cleanup-text-materials.js - Script de limpeza (histórico)
  ✗ cleanup-v2.html - Script de limpeza (histórico)
  ✗ cleanup.html - Script de limpeza (histórico)
  ✗ explore-database.html - Ferramenta de exploração (debug)
  ✗ inspect-storage.html - Ferramenta de inspeção (debug)
  ✗ manage-resources-text.html - Gerenciador de recursos (descontinuado)
  ✗ manage-text-materials.html - Gerenciador de materiais (descontinuado)
  ✗ test-admin.html - Testes do painel admin (debug)

═══════════════════════════════════════════════════════════════════
📱 PRINCIPAIS FUNCIONALIDADES
═══════════════════════════════════════════════════════════════════

🔐 AUTENTICAÇÃO
  - Login com e-mail e senha (Supabase Auth)
  - Opção de "lembrar dispositivo"
  - Gerenciamento de sessão
  - Logout e troca de usuário

🏠 PÁGINA INICIAL (HOME)
  - Boas-vindas personalizadas
  - Checklist de primeiros passos
  - Ajuda rápida
  - Atalhos para seções principais
  - Personalizável por setor/usuário

📚 TRILHAS DE APRENDIZADO
  - Listagem de trilhas disponíveis
  - Visualização de módulos
  - Progresso de conclusão
  - Filtros por categoria

📖 MATERIAIS
  - Biblioteca de materiais
  - Vídeos (YouTube/Vimeo)
  - Busca e filtros
  - Histórico de visualização

📋 ORIENTAÇÕES
  - Conteúdo de onboarding
  - Dicas e guias

👨‍💼 PAINEL ADMIN
  - Gerenciamento de setores
  - Gerenciamento de usuários
  - Gerenciamento de cursos
  - Gerenciamento de avaliações
  - Editores de conteúdo

📊 INDICADORES
  - Dashboard de aprendizado
  - Estatísticas de progresso

═══════════════════════════════════════════════════════════════════
🎨 ESTRUTURA DE ESTILOS (CSS)
═══════════════════════════════════════════════════════════════════

VARIÁVEIS CSS (Temas):
  - Cores principais (primária, secundária, sucesso, etc)
  - Espaçamento (tokens de margin/padding)
  - Tipografia (fontes e tamanhos)
  - Sombras e bordas
  - Breakpoints responsivos

COMPONENTES REUTILIZÁVEIS:
  - Cards (.card, .platform-card)
  - Botões (.button, .button-secondary)
  - Formulários (inputs, labels, selects)
  - Modais e dialogs
  - Notificações (toast, notifications)
  - Tabelas

LAYOUTS:
  - Sidebar navigation
  - Main content area
  - Grid systems
  - Flexbox utilities

═══════════════════════════════════════════════════════════════════
⚙️ FLUXO DE INICIALIZAÇÃO
═══════════════════════════════════════════════════════════════════

1. HTML carregado
   ↓
2. Supabase Client inicializado (supabase-client.js)
   ↓
3. Home Builder carregado (home-builder.js)
   ↓
4. Learning Progress inicializado (learning-progress.js)
   ↓
5. App principal executa (app.js)
   - Verifica autenticação
   - Se não autenticado → Mostra login
   - Se autenticado → Carrega dados e mostra app
   ↓
6. Roteamento client-side ativado
   - Listeners de hash mudança (#/...)
   - Renderização de página baseada em rota

═══════════════════════════════════════════════════════════════════
🔗 FLUXO DE DADOS
═══════════════════════════════════════════════════════════════════

AUTENTICAÇÃO:
  supabase-client.js → Supabase Auth API → localStorage (token)

DADOS DE USUÁRIO:
  app.js → Supabase (profiles, assignments, learning_progress) → Cache

PROGRESSO DE APRENDIZADO:
  learning-progress.js → localStorage (buffer) → Supabase RPC → app.js

CONFIGURAÇÕES:
  home-builder.js ↔ Supabase (home_settings) ↔ app.js

═══════════════════════════════════════════════════════════════════
📝 CONVENÇÕES DE CÓDIGO
═══════════════════════════════════════════════════════════════════

COMENTÁRIOS:
  /* SEÇÃO: Descrição da seção */
  // Comentário explicativo de linha

NAMING:
  - Variáveis: camelCase
  - Constantes: SCREAMING_SNAKE_CASE (ou camelCase se globais)
  - Classes/Componentes: PascalCase
  - IDs HTML: kebab-case
  - Atributos data: data-kebab-case

EVENT LISTENERS:
  - Custom events com prefixo "training:"
  - Padrão: window.dispatchEvent(new CustomEvent("training:event-name"))

SELETORES DOM:
  Preferência por ID > classe > atributo data

ASYNC:
  - Usar async/await
  - Promises com .then().catch()
  - Sempre tratar erros

═══════════════════════════════════════════════════════════════════
🚀 DESENVOLVIMENTO
═══════════════════════════════════════════════════════════════════

INICIAR SERVIDOR:
  cd frontend
  node server.js
  
  Acesse: http://localhost:3000

CREDENCIAIS DE TESTE:
  - Login no Supabase necessário
  - Usuários criados no banco de dados

CONSOLE DO NAVEGADOR:
  - Avisos: const logs de operações
  - Erros: mensagens de falha em requisições

═══════════════════════════════════════════════════════════════════
📌 NOTA IMPORTANTE
═══════════════════════════════════════════════════════════════════

Todos os arquivos agora possuem comentários estruturados para
facilitar manutenção futura. Cada bloco de código é precedido
de um comentário explicativo.

Ao alterar algo:
  1. Leia os comentários para entender o contexto
  2. Respeite a estrutura existente
  3. Adicione comentários para novas seções
  4. Teste em http://localhost:3000 antes de fazer commit

═══════════════════════════════════════════════════════════════════
"""
