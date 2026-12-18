-- Smart Split — Phase 4 Initial Cloud Schema, Indexes, RLS, Storage & Realtime
-- Security rules enforced:
--   * Every table in public has RLS enabled and explicit GRANT/REVOKE rules.
--   * Every policy uses TO authenticated and scalar (SELECT auth.uid()).
--   * Zero deprecated auth.role() and zero user_metadata authorization checks.
--   * Every UPDATE policy specifies both USING and WITH CHECK + matching SELECT.
--   * Privileged helper functions live strictly in the unexposed `private` schema
--     with SET search_path = '' and explicit auth.uid() checks.
--   * Every foreign key and delta-sync predicate column has a B-tree index.

-- ---------------------------------------------------------------------------
-- 1. Private non-exposed schema for RLS helpers & privileged internal logic
-- ---------------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA private TO authenticated;

-- ---------------------------------------------------------------------------
-- 2. Domain Tables (mirroring Drift SQLite SSOT, integer BIGINT minor units)
-- ---------------------------------------------------------------------------
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
  display_name TEXT NOT NULL DEFAULT 'Smart Split User',
  avatar_color_hex TEXT NOT NULL DEFAULT '#059669',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.groups (
  id UUID PRIMARY KEY,
  name TEXT NOT NULL,
  currency_code TEXT NOT NULL CHECK (currency_code IN ('EGP', 'USD', 'SAR', 'AED', 'EUR')),
  invite_code TEXT NOT NULL UNIQUE,
  created_by_user_id UUID REFERENCES auth.users (id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE public.group_members (
  id UUID PRIMARY KEY,
  group_id UUID NOT NULL REFERENCES public.groups (id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users (id) ON DELETE SET NULL,
  display_name TEXT NOT NULL,
  avatar_color_hex TEXT NOT NULL DEFAULT '#059669',
  is_current_user BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE public.expenses (
  id UUID PRIMARY KEY,
  group_id UUID NOT NULL REFERENCES public.groups (id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  merchant_name TEXT,
  category TEXT NOT NULL CHECK (category IN ('food', 'accommodation', 'transport', 'activities', 'utilities', 'other')),
  paid_by_member_id UUID NOT NULL REFERENCES public.group_members (id) ON DELETE RESTRICT,
  total_minor_units BIGINT NOT NULL CHECK (total_minor_units >= 0),
  subtotal_minor_units BIGINT NOT NULL CHECK (subtotal_minor_units >= 0),
  tax_minor_units BIGINT NOT NULL DEFAULT 0 CHECK (tax_minor_units >= 0),
  service_minor_units BIGINT NOT NULL DEFAULT 0 CHECK (service_minor_units >= 0),
  discount_minor_units BIGINT NOT NULL DEFAULT 0 CHECK (discount_minor_units >= 0),
  currency_code TEXT NOT NULL CHECK (currency_code IN ('EGP', 'USD', 'SAR', 'AED', 'EUR')),
  split_type TEXT NOT NULL CHECK (split_type IN ('equal', 'exact', 'percentage', 'itemized')),
  receipt_image_path TEXT,
  incurred_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE public.expense_items (
  id UUID PRIMARY KEY,
  expense_id UUID NOT NULL REFERENCES public.expenses (id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
  unit_price_minor_units BIGINT NOT NULL CHECK (unit_price_minor_units >= 0),
  total_price_minor_units BIGINT NOT NULL CHECK (total_price_minor_units >= 0),
  assigned_member_ids_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE public.expense_splits (
  id UUID PRIMARY KEY,
  expense_id UUID NOT NULL REFERENCES public.expenses (id) ON DELETE CASCADE,
  member_id UUID NOT NULL REFERENCES public.group_members (id) ON DELETE RESTRICT,
  owed_minor_units BIGINT NOT NULL CHECK (owed_minor_units >= 0),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE public.settlements (
  id UUID PRIMARY KEY,
  group_id UUID NOT NULL REFERENCES public.groups (id) ON DELETE CASCADE,
  from_member_id UUID NOT NULL REFERENCES public.group_members (id) ON DELETE RESTRICT,
  to_member_id UUID NOT NULL REFERENCES public.group_members (id) ON DELETE RESTRICT,
  amount_minor_units BIGINT NOT NULL CHECK (amount_minor_units > 0),
  currency_code TEXT NOT NULL CHECK (currency_code IN ('EGP', 'USD', 'SAR', 'AED', 'EUR')),
  settled_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  CHECK (from_member_id <> to_member_id)
);

-- Explicit Data API privileges: block anon, allow authenticated (RLS-gated)
REVOKE ALL ON TABLE
  public.profiles,
  public.groups,
  public.group_members,
  public.expenses,
  public.expense_items,
  public.expense_splits,
  public.settlements
FROM anon;

GRANT SELECT, INSERT, UPDATE ON TABLE
  public.profiles,
  public.groups,
  public.group_members,
  public.expenses,
  public.expense_items,
  public.expense_splits,
  public.settlements
TO authenticated;

-- ---------------------------------------------------------------------------
-- 3. B-Tree Indexes (every FK + delta-sync cursor + RLS predicate column)
-- ---------------------------------------------------------------------------
CREATE INDEX idx_groups_created_by_user_id ON public.groups (created_by_user_id);
CREATE INDEX idx_groups_updated_at ON public.groups (updated_at);

CREATE INDEX idx_group_members_group_id ON public.group_members (group_id);
CREATE INDEX idx_group_members_user_id ON public.group_members (user_id);
CREATE INDEX idx_group_members_group_user_active
  ON public.group_members (group_id, user_id)
  WHERE deleted_at IS NULL;
CREATE INDEX idx_group_members_updated_at ON public.group_members (group_id, updated_at);

CREATE INDEX idx_expenses_group_updated ON public.expenses (group_id, updated_at);
CREATE INDEX idx_expenses_paid_by_member_id ON public.expenses (paid_by_member_id);

CREATE INDEX idx_expense_items_expense_id ON public.expense_items (expense_id);

CREATE INDEX idx_expense_splits_expense_id ON public.expense_splits (expense_id);
CREATE INDEX idx_expense_splits_member_id ON public.expense_splits (member_id);

CREATE INDEX idx_settlements_group_updated ON public.settlements (group_id, updated_at);
CREATE INDEX idx_settlements_from_member_id ON public.settlements (from_member_id);
CREATE INDEX idx_settlements_to_member_id ON public.settlements (to_member_id);

-- ---------------------------------------------------------------------------
-- 4. Private Helper Functions & Triggers
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION private.is_group_member(p_group_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.group_members gm
    WHERE gm.group_id = p_group_id
      AND gm.user_id = (SELECT auth.uid())
      AND gm.deleted_at IS NULL
  );
$$;

REVOKE ALL ON FUNCTION private.is_group_member(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.is_group_member(UUID) TO authenticated;

CREATE OR REPLACE FUNCTION private.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name)
  VALUES (
    NEW.id,
    COALESCE(NULLIF(TRIM(split_part(NEW.email, '@', 1)), ''), 'Smart Split User')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.handle_new_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION private.handle_new_user();

CREATE OR REPLACE FUNCTION private.join_group_by_invite_code_internal(
  p_invite_code TEXT,
  p_display_name TEXT DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid UUID := (SELECT auth.uid());
  v_group_id UUID;
  v_existing_member_id UUID;
  v_display_name TEXT;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required to join a group' USING ERRCODE = '42501';
  END IF;

  SELECT g.id
    INTO v_group_id
    FROM public.groups g
   WHERE UPPER(TRIM(g.invite_code)) = UPPER(TRIM(p_invite_code))
     AND g.deleted_at IS NULL
   LIMIT 1;

  IF v_group_id IS NULL THEN
    RAISE EXCEPTION 'Group not found for invite code' USING ERRCODE = 'P0002';
  END IF;

  SELECT gm.id
    INTO v_existing_member_id
    FROM public.group_members gm
   WHERE gm.group_id = v_group_id
     AND gm.user_id = v_uid
   LIMIT 1;

  IF v_existing_member_id IS NOT NULL THEN
    UPDATE public.group_members
       SET deleted_at = NULL,
           updated_at = now()
     WHERE id = v_existing_member_id;
    RETURN v_group_id;
  END IF;

  SELECT COALESCE(NULLIF(TRIM(p_display_name), ''), p.display_name, 'Member')
    INTO v_display_name
    FROM public.profiles p
   WHERE p.id = v_uid;

  IF v_display_name IS NULL THEN
    v_display_name := COALESCE(NULLIF(TRIM(p_display_name), ''), 'Member');
  END IF;

  INSERT INTO public.group_members (
    id,
    group_id,
    user_id,
    display_name,
    avatar_color_hex,
    is_current_user,
    created_at,
    updated_at
  )
  VALUES (
    gen_random_uuid(),
    v_group_id,
    v_uid,
    v_display_name,
    '#0D9488',
    false,
    now(),
    now()
  );

  RETURN v_group_id;
END;
$$;

REVOKE ALL ON FUNCTION private.join_group_by_invite_code_internal(TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.join_group_by_invite_code_internal(TEXT, TEXT) TO authenticated;

-- Thin SECURITY INVOKER RPC exposed to authenticated clients
CREATE OR REPLACE FUNCTION public.join_group_by_invite_code(
  p_invite_code TEXT,
  p_display_name TEXT DEFAULT NULL
)
RETURNS UUID
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT private.join_group_by_invite_code_internal(p_invite_code, p_display_name);
$$;

REVOKE ALL ON FUNCTION public.join_group_by_invite_code(TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.join_group_by_invite_code(TEXT, TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- 5. Row-Level Security (RLS) on every public table
-- ---------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expense_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expense_splits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settlements ENABLE ROW LEVEL SECURITY;

-- profiles
CREATE POLICY "Users can select own profile"
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

CREATE POLICY "Users can insert own profile"
ON public.profiles FOR INSERT
TO authenticated
WITH CHECK (id = (SELECT auth.uid()));

CREATE POLICY "Users can update own profile"
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

-- groups
CREATE POLICY "Members or creators can select groups"
ON public.groups FOR SELECT
TO authenticated
USING (
  created_by_user_id = (SELECT auth.uid())
  OR (SELECT private.is_group_member(id))
);

CREATE POLICY "Creators can insert groups"
ON public.groups FOR INSERT
TO authenticated
WITH CHECK (created_by_user_id = (SELECT auth.uid()));

CREATE POLICY "Members or creators can update groups"
ON public.groups FOR UPDATE
TO authenticated
USING (
  created_by_user_id = (SELECT auth.uid())
  OR (SELECT private.is_group_member(id))
)
WITH CHECK (
  created_by_user_id = (SELECT auth.uid())
  OR (SELECT private.is_group_member(id))
);

-- group_members
CREATE POLICY "Members or self can select group_members"
ON public.group_members FOR SELECT
TO authenticated
USING (
  user_id = (SELECT auth.uid())
  OR (SELECT private.is_group_member(group_id))
);

CREATE POLICY "Creators or members can insert group_members"
ON public.group_members FOR INSERT
TO authenticated
WITH CHECK (
  user_id = (SELECT auth.uid())
  OR (SELECT private.is_group_member(group_id))
  OR EXISTS (
    SELECT 1
    FROM public.groups g
    WHERE g.id = group_members.group_id
      AND g.created_by_user_id = (SELECT auth.uid())
  )
);

CREATE POLICY "Creators or members can update group_members"
ON public.group_members FOR UPDATE
TO authenticated
USING (
  user_id = (SELECT auth.uid())
  OR (SELECT private.is_group_member(group_id))
  OR EXISTS (
    SELECT 1
    FROM public.groups g
    WHERE g.id = group_members.group_id
      AND g.created_by_user_id = (SELECT auth.uid())
  )
)
WITH CHECK (
  user_id = (SELECT auth.uid())
  OR (SELECT private.is_group_member(group_id))
  OR EXISTS (
    SELECT 1
    FROM public.groups g
    WHERE g.id = group_members.group_id
      AND g.created_by_user_id = (SELECT auth.uid())
  )
);

-- expenses
CREATE POLICY "Group members can select expenses"
ON public.expenses FOR SELECT
TO authenticated
USING ((SELECT private.is_group_member(group_id)));

CREATE POLICY "Group members can insert expenses"
ON public.expenses FOR INSERT
TO authenticated
WITH CHECK ((SELECT private.is_group_member(group_id)));

CREATE POLICY "Group members can update expenses"
ON public.expenses FOR UPDATE
TO authenticated
USING ((SELECT private.is_group_member(group_id)))
WITH CHECK ((SELECT private.is_group_member(group_id)));

-- expense_items
CREATE POLICY "Group members can select expense_items"
ON public.expense_items FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_items.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
);

CREATE POLICY "Group members can insert expense_items"
ON public.expense_items FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_items.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
);

CREATE POLICY "Group members can update expense_items"
ON public.expense_items FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_items.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_items.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
);

-- expense_splits
CREATE POLICY "Group members can select expense_splits"
ON public.expense_splits FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_splits.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
);

CREATE POLICY "Group members can insert expense_splits"
ON public.expense_splits FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_splits.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
);

CREATE POLICY "Group members can update expense_splits"
ON public.expense_splits FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_splits.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.expenses e
    WHERE e.id = expense_splits.expense_id
      AND (SELECT private.is_group_member(e.group_id))
  )
);

-- settlements
CREATE POLICY "Group members can select settlements"
ON public.settlements FOR SELECT
TO authenticated
USING ((SELECT private.is_group_member(group_id)));

CREATE POLICY "Group members can insert settlements"
ON public.settlements FOR INSERT
TO authenticated
WITH CHECK ((SELECT private.is_group_member(group_id)));

CREATE POLICY "Group members can update settlements"
ON public.settlements FOR UPDATE
TO authenticated
USING ((SELECT private.is_group_member(group_id)))
WITH CHECK ((SELECT private.is_group_member(group_id)));

-- ---------------------------------------------------------------------------
-- 6. Storage Bucket `receipts` (private, 5MB limit, group-scoped RLS)
-- ---------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'receipts',
  'receipts',
  false,
  5242880,
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "Group members can select receipt objects"
ON storage.objects FOR SELECT
TO authenticated
USING (
  bucket_id = 'receipts'
  AND (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  AND (SELECT private.is_group_member(((storage.foldername(name))[1])::uuid))
);

CREATE POLICY "Group members can insert receipt objects"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'receipts'
  AND (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  AND (SELECT private.is_group_member(((storage.foldername(name))[1])::uuid))
);

CREATE POLICY "Group members can update receipt objects"
ON storage.objects FOR UPDATE
TO authenticated
USING (
  bucket_id = 'receipts'
  AND (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  AND (SELECT private.is_group_member(((storage.foldername(name))[1])::uuid))
)
WITH CHECK (
  bucket_id = 'receipts'
  AND (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  AND (SELECT private.is_group_member(((storage.foldername(name))[1])::uuid))
);

CREATE POLICY "Group members can delete receipt objects"
ON storage.objects FOR DELETE
TO authenticated
USING (
  bucket_id = 'receipts'
  AND (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  AND (SELECT private.is_group_member(((storage.foldername(name))[1])::uuid))
);

-- ---------------------------------------------------------------------------
-- 7. Realtime Publication (idempotent)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'groups'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.groups;
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'group_members'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.group_members;
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'expenses'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.expenses;
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'settlements'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.settlements;
    END IF;
  END IF;
END;
$$;
