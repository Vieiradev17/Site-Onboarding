# 📊 Documentação SQL - VillelaTech Training Academy

## Visão Geral
Este documento descreve todos os arquivos SQL ativos do backend, sua finalidade, dependências e status.

---

## 📋 Arquivos SQL Ativos

### 1. **supabase-setup.sql** (Fundação Principal)
- **Tamanho**: 22.25 KB
- **Prioridade**: 🔴 CRÍTICA - Executar PRIMEIRO
- **Descrição**: Cria toda a estrutura base do banco de dados
- **Tabelas Principais**:
  - `profiles` - Dados dos usuários
  - `sectors` - Setores/departamentos
  - `assignments` - Atribuições de usuários
  - `course_modules` - Módulos dos cursos
  - `course_materials` - Materiais dos cursos
  - `course_evaluations` - Avaliações de cursos
  - `evaluation_questions` - Questões das avaliações
  - `learning_paths` - Trilhas de aprendizado
  - `learning_path_modules` - Módulos das trilhas

**Dependências**: Nenhuma (base do sistema)

**Status**: ✅ Ativo e Necessário

---

### 2. **supabase-migration-shared-state.sql**
- **Tamanho**: 10.83 KB
- **Prioridade**: 🟠 ALTA - Executar SEGUNDO
- **Descrição**: Cria tabelas de estado compartilhado e configurações
- **Tabelas Principais**:
  - `user_state` - Estado do usuário na plataforma
  - `home_settings` - Configurações de home/página inicial
  - `help_contents` - Conteúdos de ajuda/FAQ
  - `help_contacts` - Contatos de suporte
  - `course_overrides` - Sobrescrita de configurações de cursos

**Dependências**: `supabase-setup.sql`

**Status**: ✅ Ativo e Necessário

---

### 3. **supabase-migration-learning-progress.sql**
- **Tamanho**: 6.44 KB
- **Prioridade**: 🟠 ALTA - Executar TERCEIRO
- **Descrição**: Rastreia progresso de aprendizado dos usuários
- **Tabelas Principais**:
  - `learning_progress` - Progresso por módulo/trilha
  - `module_completion` - Conclusão de módulos

**Dependências**: `supabase-setup.sql`

**Status**: ✅ Ativo e Necessário

---

### 4. **supabase-migration-module-assessments.sql**
- **Tamanho**: 8.21 KB
- **Prioridade**: 🟠 ALTA - Executar QUARTO
- **Descrição**: Sistema completo de avaliações de módulos
- **Tabelas Principais**:
  - `module_assessments` - Avaliações de módulos
  - `module_assessment_passes` - Registros de aprovação
- **Funções RPC**:
  - `list_module_assessments()` - Lista avaliações do usuário

**Dependências**: `supabase-setup.sql`

**Status**: ✅ Ativo e Necessário

---

### 5. **supabase-migration-module-assessment-required.sql**
- **Tamanho**: 1.85 KB
- **Prioridade**: 🟡 MÉDIA
- **Descrição**: Define quais módulos requerem avaliação
- **Tabelas Principais**:
  - `module_assessment_required` - Configuração de módulos com avaliação obrigatória

**Dependências**: `supabase-migration-module-assessments.sql`

**Status**: ✅ Ativo e Necessário

---

### 6. **supabase-migration-module-assessment-feedback.sql**
- **Tamanho**: 2.47 KB
- **Prioridade**: 🟡 MÉDIA
- **Descrição**: Sistema de feedback para avaliações
- **Tabelas Principais**:
  - `module_assessment_feedback` - Feedback para questões

**Dependências**: `supabase-migration-module-assessments.sql`

**Status**: ✅ Ativo e Necessário

---

### 7. **supabase-migration-video-watch.sql**
- **Tamanho**: 1.72 KB
- **Prioridade**: 🟡 MÉDIA
- **Descrição**: Rastreia visualização de vídeos
- **Tabelas Principais**:
  - `video_watch_history` - Histórico de vídeos assistidos

**Dependências**: `supabase-setup.sql`

**Status**: ✅ Ativo e Necessário

---

### 8. **supabase-migration-learning-progress.sql** (Atualização)
- **Tamanho**: 1.62 KB
- **Prioridade**: 🟡 MÉDIA
- **Descrição**: Atualização da tabela de progresso para vídeos
- **Alterações**: Adiciona coluna de progresso de vídeo a `learning_progress`

**Dependências**: `supabase-migration-learning-progress.sql`

**Status**: ✅ Ativo e Necessário

---

### 9. **supabase-migration-home-audiences.sql**
- **Tamanho**: 1.53 KB
- **Prioridade**: 🟡 MÉDIA
- **Descrição**: Configurações de públicos para home
- **Tabelas Principais**:
  - `home_audiences` - Públicos para personalização da home

**Dependências**: `supabase-setup.sql`

**Status**: ✅ Ativo e Necessário

---

### 10. **supabase-migration-home-media.sql**
- **Tamanho**: 2.31 KB
- **Prioridade**: 🟡 MÉDIA
- **Descrição**: Mídia e conteúdo visual da home
- **Tabelas Principais**:
  - `home_media` - Mídias da página inicial

**Dependências**: `supabase-setup.sql`

**Status**: ✅ Ativo e Necessário

---

### 11. **supabase-migration-indicators-report.sql**
- **Tamanho**: 3.15 KB
- **Prioridade**: 🟡 MÉDIA
- **Descrição**: Dashboard e relatórios de indicadores
- **Tabelas Principais**:
  - `learning_indicators` - Indicadores de aprendizado
- **Funções RPC**:
  - `get_training_indicators()` - Calcula indicadores de treinamento

**Dependências**: `supabase-setup.sql`

**Status**: ✅ Ativo e Necessário

---

## 🔗 Ordem de Execução Recomendada

```
1. supabase-setup.sql                                    (Base - 22.25 KB)
   ↓
2. supabase-migration-shared-state.sql                   (10.83 KB)
   ↓
3. supabase-migration-learning-progress.sql              (6.44 KB)
   ↓
4. supabase-migration-module-assessments.sql             (8.21 KB)
   ├─ supabase-migration-module-assessment-required.sql  (1.85 KB)
   └─ supabase-migration-module-assessment-feedback.sql  (2.47 KB)
   ↓
5. supabase-migration-video-watch.sql                    (1.72 KB)
   ↓
6. supabase-migration-learning-progress.sql (atualização) (1.62 KB)
   ↓
7. supabase-migration-home-audiences.sql                 (1.53 KB)
   ↓
8. supabase-migration-home-media.sql                     (2.31 KB)
   ↓
9. supabase-migration-indicators-report.sql              (3.15 KB)
```

**Total**: 61.68 KB de código SQL ativo

---

## 📁 Estrutura do Diretório

```
backend/
├── supabase-setup.sql                          (Base principal)
├── supabase-migration-shared-state.sql         (Estado compartilhado)
├── supabase-migration-learning-progress.sql    (Progresso)
├── supabase-migration-module-assessments.sql   (Avaliações)
├── supabase-migration-module-assessment-required.sql
├── supabase-migration-module-assessment-feedback.sql
├── supabase-migration-video-watch.sql          (Vídeos)
├── supabase-migration-home-audiences.sql       (Home)
├── supabase-migration-home-media.sql           (Home)
├── supabase-migration-indicators-report.sql    (Indicadores)
├── backups/                                    (Arquivos históricos)
├── supabase/                                   (Funções e triggers)
├── SQL_DOCUMENTATION.md                        (Este arquivo)
├── README_SQL.md                               (Guia de setup)
└── SQL_SETUP_ORDER.md                          (Ordem detalhada)
```

---

## ✅ Verificação de Integridade

Depois de executar todos os arquivos, verifique:

```sql
-- Contar tabelas criadas
SELECT COUNT(*) as total_tables FROM information_schema.tables 
WHERE table_schema = 'public';

-- Listar todas as tabelas
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY table_name;

-- Verificar funções RPC
SELECT routine_name FROM information_schema.routines 
WHERE routine_schema = 'public' 
AND routine_type = 'FUNCTION';
```

---

## 🗑️ Arquivos Arquivados (backups/)

Os seguintes arquivos foram movidos para `/backups/` por serem históricos ou redundantes:

1. **supabase-migration-home-settings.sql** - Redundante (duplica `shared-state.sql`)
2. **supabase-migration-auditoria-interna.sql** - Histórico/já aplicado
3. **fix-user-role.sql** - Histórico/já aplicado

---

## 📝 Notas Importantes

- ✅ **Idempotente**: Todos os arquivos usam `CREATE TABLE IF NOT EXISTS`, podendo ser re-executados
- 🔒 **RLS Policies**: Tabelas sensíveis têm políticas de Row-Level Security
- 🔄 **Dependências**: Respeite a ordem de execução para evitar erros
- 📊 **Tamanho**: 61.68 KB total de código SQL ativo
- 🧹 **Limpeza**: 3 arquivos históricos em `backups/`

---

**Última Atualização**: 2024
**Status**: Organizado e Otimizado ✅
