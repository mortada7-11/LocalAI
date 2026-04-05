-- ============================================================
--  init.sql — Postgres initialization
--  Enables pgvector and creates the n8n database
-- ============================================================

-- Enable pgvector extension on the main AI database
CREATE EXTENSION IF NOT EXISTS vector;

-- Create a separate database for n8n
CREATE DATABASE n8n_db;

-- Grant the AI user access to n8n_db
\\c n8n_db
GRANT ALL PRIVILEGES ON DATABASE n8n_db TO picometer;