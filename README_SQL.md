# 📚 Guia de Arquivos SQL - Backend

## 🗂️ Estrutura de Diretórios

```
backend/
├── SQL_DOCUMENTATION.md          # 📋 Documentação completa dos SQLs
├── SQL_SETUP_ORDER.md            # 📝 Instruções de execução
├── supabase-setup.sql            # ⭐ Setup principal (NECESSÁRIO)
├── supabase-migration-*.sql      # 🔄 Migrations (NECESSÁRIOS)
└── backups/                       # 📦 Arquivos históricos
    ├── supabase-migration-auditoria-interna.sql
    └── fix-user-role.sql
```

## 🚀 Como Usar

### Para Novo Setup Completo

1. Abra o console do Supabase em `https://app.supabase.com`
2. Vá para "SQL Editor"
3. Execute os arquivos nesta ordem:

```sql
-- 1. Setup base (PRIMEIRO)
-- Cole o conteúdo de: supabase-setup.sql

-- 2. Migrations incrementais (Na ordem de SQL_SETUP_ORDER.md)
-- Cole os demais arquivos de migração
```

### Para Verificar Tabelas Criadas

```sql
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public'
ORDER BY table_name;
```

### Para Restaurar de Backup

Se um arquivo foi movido para `backups/`, você pode restaurá-lo:

```sql
-- Abra o arquivo em backups/ e execute no Supabase
```

## ✅ Checklist de Setup

- [ ] Executar `supabase-setup.sql`
- [ ] Executar `supabase-migration-learning-progress.sql`
- [ ] Executar `supabase-migration-video-watch.sql`
- [ ] Executar `supabase-migration-shared-state.sql`
- [ ] Executar `supabase-migration-home-settings.sql`
- [ ] Executar `supabase-migration-home-media.sql`
- [ ] Executar `supabase-migration-home-audiences.sql`
- [ ] Executar `supabase-migration-module-assessments.sql`
- [ ] Executar `supabase-migration-module-assessment-feedback.sql`
- [ ] Executar `supabase-migration-module-assessment-required.sql`
- [ ] Executar `supabase-migration-indicators-report.sql`

## 📋 Descrição Rápida de Cada Arquivo

| Arquivo | Função | Prioridade |
|---------|--------|-----------|
| `supabase-setup.sql` | Cria tabelas principais (profiles, sectors, course_modules, etc) | ⭐⭐⭐ CRÍTICA |
| `supabase-migration-learning-progress.sql` | Sistema de progresso de aprendizagem | ⭐⭐⭐ CRÍTICA |
| `supabase-migration-video-watch.sql` | Rastreamento de vídeos assistidos | ⭐⭐ IMPORTANTE |
| `supabase-migration-shared-state.sql` | Estado compartilhado entre usuários | ⭐⭐ IMPORTANTE |
| `supabase-migration-home-settings.sql` | Configurações da página inicial | ⭐ RECOMENDADA |
| `supabase-migration-home-media.sql` | Suporte a mídia na página inicial | ⭐ RECOMENDADA |
| `supabase-migration-home-audiences.sql` | Públicos-alvo na página inicial | ⭐ RECOMENDADA |
| `supabase-migration-module-assessments.sql` | Sistema de avaliações de módulos | ⭐⭐⭐ CRÍTICA |
| `supabase-migration-module-assessment-feedback.sql` | Feedback nas avaliações | ⭐⭐ IMPORTANTE |
| `supabase-migration-module-assessment-required.sql` | Avaliações obrigatórias | ⭐⭐ IMPORTANTE |
| `supabase-migration-indicators-report.sql` | Relatórios de indicadores | ⭐ OPCIONAL |

## 🔍 Verificação Pós-Setup

Após executar todos os SQLs, verifique:

```sql
-- Contar tabelas criadas
SELECT COUNT(*) as total_tables
FROM information_schema.tables 
WHERE table_schema = 'public';

-- Listar todas as tabelas
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public'
ORDER BY table_name;

-- Verificar funções RPC criadas
SELECT routine_name 
FROM information_schema.routines 
WHERE routine_schema = 'public'
ORDER BY routine_name;
```

## ⚠️ Notas Importantes

1. **Ordem Importa**: Execute os arquivos na ordem recomendada
2. **Idempotência**: Todos usam `CREATE TABLE IF NOT EXISTS`, então é seguro re-executar
3. **Dependências**: Algumas tabelas dependem de outras (ex: `course_materials` precisa de `course_modules`)
4. **Backups**: Arquivos históricos estão em `backups/` para referência

## 🆘 Troubleshooting

**Erro: "Table already exists"**
- Normal se re-executando. Os scripts usam `IF NOT EXISTS`

**Erro: "Foreign key constraint failed"**
- Executou fora de ordem. Verifique a sequência em `SQL_SETUP_ORDER.md`

**Função não encontrada (ex: `list_module_assessments`)**
- Esqueceu de executar `supabase-migration-module-assessments.sql`

---

📝 **Última atualização**: 2026-12-04
✨ **Mantido por**: Sistema de Administração
