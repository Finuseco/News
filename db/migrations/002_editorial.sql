-- Additive migration for an existing schema.sql + seed.sql installation.
BEGIN;
CREATE TABLE IF NOT EXISTS schema_migrations(version integer PRIMARY KEY, installed_at timestamptz NOT NULL DEFAULT now());
DO $$ BEGIN IF EXISTS(SELECT 1 FROM schema_migrations WHERE version=2) THEN RAISE EXCEPTION 'Migration 002 déjà appliquée'; END IF; END $$;
ALTER TABLE articles ADD COLUMN blocks jsonb NOT NULL DEFAULT '[]', ADD COLUMN canonical_url text, ADD COLUMN seo_noindex boolean NOT NULL DEFAULT false,
 ADD CONSTRAINT article_blocks_array CHECK(jsonb_typeof(blocks)='array'),
 ADD CONSTRAINT article_canonical_https CHECK(canonical_url IS NULL OR canonical_url ~ '^https://[^[:space:]]+$');
ALTER TABLE section_translations ADD COLUMN seo_title text, ADD COLUMN seo_description text, ADD COLUMN canonical_url text, ADD COLUMN seo_noindex boolean NOT NULL DEFAULT false;
ALTER TABLE countries ADD COLUMN seo_title text, ADD COLUMN seo_description text, ADD COLUMN canonical_url text, ADD COLUMN seo_noindex boolean NOT NULL DEFAULT false;
ALTER TABLE continents ADD COLUMN seo_title text, ADD COLUMN seo_description text, ADD COLUMN canonical_url text, ADD COLUMN seo_noindex boolean NOT NULL DEFAULT false;
CREATE TABLE banners(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),name text NOT NULL,title text,body text,image_url text,link_url text,placement text NOT NULL DEFAULT 'homepage',is_active boolean NOT NULL DEFAULT true,starts_at timestamptz,ends_at timestamptz,position integer NOT NULL DEFAULT 0,created_by uuid REFERENCES users(id),created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),CHECK(ends_at IS NULL OR starts_at IS NULL OR ends_at>starts_at));
CREATE INDEX banners_active_placement ON banners(placement,position) WHERE is_active;
CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger AS $$ BEGIN NEW.updated_at:=GREATEST(clock_timestamp(),OLD.updated_at+interval '1 microsecond'); RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER banners_updated BEFORE UPDATE ON banners FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE OR REPLACE FUNCTION article_blocks_for(p_article uuid,p_user uuid DEFAULT NULL) RETURNS TABLE(is_locked boolean,blocks jsonb) AS $$ SELECT NOT user_has_access(p_user,'article',a.id),CASE WHEN user_has_access(p_user,'article',a.id) THEN a.blocks ELSE '[]'::jsonb END FROM articles a WHERE a.id=p_article; $$ LANGUAGE sql STABLE;
CREATE FUNCTION capture_article_revision() RETURNS trigger AS $$ DECLARE version_no integer; BEGIN SELECT COALESCE(MAX(version),0)+1 INTO version_no FROM article_revisions WHERE article_id=OLD.id; INSERT INTO article_revisions(article_id,version,snapshot,edited_by) VALUES(OLD.id,version_no,to_jsonb(OLD),current_actor()); RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER article_revision_capture AFTER UPDATE ON articles FOR EACH ROW WHEN(OLD.* IS DISTINCT FROM NEW.*) EXECUTE FUNCTION capture_article_revision();
ALTER TABLE comments ADD CONSTRAINT comments_id_article UNIQUE(id,article_id),ADD CONSTRAINT comments_same_article FOREIGN KEY(parent_id,article_id) REFERENCES comments(id,article_id) DEFERRABLE INITIALLY IMMEDIATE;
CREATE FUNCTION comment_parent_guard() RETURNS trigger AS $$ BEGIN
 PERFORM pg_advisory_xact_lock(hashtextextended(NEW.article_id::text,0));
 IF TG_OP='UPDATE' AND NEW.article_id<>OLD.article_id THEN RAISE EXCEPTION 'Article du commentaire immuable' USING ERRCODE='23514'; END IF;
 IF NEW.parent_id=NEW.id OR EXISTS(WITH RECURSIVE ancestors AS(SELECT id,parent_id FROM comments WHERE id=NEW.parent_id UNION SELECT c.id,c.parent_id FROM comments c JOIN ancestors a ON c.id=a.parent_id) SELECT 1 FROM ancestors WHERE id=NEW.id) THEN RAISE EXCEPTION 'Cycle de commentaires interdit' USING ERRCODE='23514'; END IF; RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER comments_parent_guard BEFORE INSERT OR UPDATE OF parent_id,article_id ON comments FOR EACH ROW EXECUTE FUNCTION comment_parent_guard();
CREATE OR REPLACE FUNCTION user_roles_guard() RETURNS trigger AS $$ DECLARE actor uuid:=current_actor(); BEGIN
 PERFORM pg_advisory_xact_lock(hashtext('lacruche-user-administration'));
 IF actor IS NOT NULL AND NOT workflow_bypass() AND NOT user_has_role(actor,'admin') THEN RAISE EXCEPTION 'Administrateur requis' USING ERRCODE='42501'; END IF;
 IF TG_OP='DELETE' OR TG_OP='UPDATE' THEN
  IF OLD.role='admin' AND (TG_OP='DELETE' OR NEW.role<>'admin' OR NEW.user_id<>OLD.user_id) AND NOT EXISTS(SELECT 1 FROM user_roles r JOIN users u ON u.id=r.user_id WHERE r.role='admin' AND u.status='active' AND r.user_id<>OLD.user_id) THEN RAISE EXCEPTION 'Dernier administrateur requis' USING ERRCODE='23514'; END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 END IF;
 NEW.granted_by:=COALESCE(NEW.granted_by,actor);
 IF NEW.role='author' THEN INSERT INTO authors(user_id,name,slug) SELECT id,display_name,trim(both '-' FROM lower(regexp_replace(unaccent(display_name),'[^a-zA-Z0-9]+','-','g')))||'-'||substr(id::text,1,8) FROM users WHERE id=NEW.user_id ON CONFLICT(user_id) DO NOTHING; END IF; RETURN NEW; END; $$ LANGUAGE plpgsql;
DROP TRIGGER trg_user_roles_guard ON user_roles;
CREATE TRIGGER trg_user_roles_guard BEFORE INSERT OR UPDATE OR DELETE ON user_roles FOR EACH ROW EXECUTE FUNCTION user_roles_guard();
INSERT INTO schema_migrations(version) VALUES(2);
COMMIT;
