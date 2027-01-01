-- Schéma du pipeline marchés publics (base "vecteurs"). __DIM__ est remplacé par install.ps1.
CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS config (
  cle    TEXT PRIMARY KEY,
  valeur JSONB NOT NULL,
  maj_le TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS appels_offres (
  id             SERIAL PRIMARY KEY,
  reference      TEXT UNIQUE NOT NULL,
  titre          TEXT,
  autorite       TEXT,
  source_url     TEXT,
  date_limite    DATE,
  montant_estime NUMERIC,
  criteres       JSONB,
  resume         TEXT,
  decision       TEXT,
  score          NUMERIC,
  motifs         JSONB,
  statut         TEXT NOT NULL DEFAULT 'nouveau',
  cree_le        TIMESTAMPTZ NOT NULL DEFAULT now(),
  maj_le         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS chunks (
  id        SERIAL PRIMARY KEY,
  appel_id  INT NOT NULL REFERENCES appels_offres(id) ON DELETE CASCADE,
  position  INT,
  contenu   TEXT NOT NULL,
  embedding vector(__DIM__)
);

CREATE INDEX IF NOT EXISTS chunks_embedding_idx ON chunks USING hnsw (embedding vector_cosine_ops);
CREATE INDEX IF NOT EXISTS chunks_appel_idx ON chunks (appel_id);

CREATE OR REPLACE VIEW v_opportunites AS
SELECT id, reference, titre, autorite, date_limite, montant_estime, decision, score,
       statut, resume, source_url, cree_le
FROM appels_offres
ORDER BY CASE decision WHEN 'GO' THEN 0 WHEN 'A_VOIR' THEN 1 ELSE 2 END,
         date_limite NULLS LAST, cree_le DESC;
