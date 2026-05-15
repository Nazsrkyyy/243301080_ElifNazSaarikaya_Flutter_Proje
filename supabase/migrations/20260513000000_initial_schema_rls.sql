-- =============================================================================
-- Akıllı Asansör Periyodik Bakım Sistemi — Supabase DDL + RLS
-- Sürüm: 3.1 (Supabase panel SQL ile hizalı + idempotent Realtime + RPC GRANT)
-- TS EN 13015 formları: maintenance_reports.ts_en_13015_form (jsonb)
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA extensions;

-- =============================================================================
-- 1. TABLOLAR
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.users (
  id uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'technician'
    CHECK (role IN ('admin', 'supervisor', 'technician', 'viewer')),
  full_name text,
  phone_number text,
  gamification_points integer NOT NULL DEFAULT 0 CHECK (gamification_points >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_users_role ON public.users (role);

CREATE TABLE IF NOT EXISTS public.elevators (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  uavt_code text UNIQUE,
  nfc_uid text UNIQUE,
  status text NOT NULL DEFAULT 'operational'
    CHECK (status IN ('operational', 'maintenance', 'out_of_service', 'inspection')),
  building_name text,
  floor_count integer CHECK (floor_count IS NULL OR floor_count > 0),
  cabin_occupancy_percentage numeric(5,2) NOT NULL DEFAULT 0
    CHECK (cabin_occupancy_percentage >= 0 AND cabin_occupancy_percentage <= 100),
  cabin_occupancy_updated_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_elevators_status ON public.elevators (status);
CREATE INDEX IF NOT EXISTS idx_elevators_nfc ON public.elevators (nfc_uid) WHERE nfc_uid IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.work_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  elevator_id uuid NOT NULL REFERENCES public.elevators (id) ON DELETE CASCADE,
  assigned_technician_id uuid REFERENCES public.users (id) ON DELETE SET NULL,
  title text NOT NULL,
  description text,
  priority text NOT NULL DEFAULT 'normal'
    CHECK (priority IN ('low', 'normal', 'high', 'critical')),
  status text NOT NULL DEFAULT 'open'
    CHECK (status IN ('open', 'in_progress', 'completed', 'cancelled')),
  scheduled_at timestamptz,
  completed_at timestamptz,
  created_by uuid REFERENCES public.users (id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_work_orders_elevator ON public.work_orders (elevator_id);
CREATE INDEX IF NOT EXISTS idx_work_orders_technician ON public.work_orders (assigned_technician_id);
CREATE INDEX IF NOT EXISTS idx_work_orders_status ON public.work_orders (status);

CREATE TABLE IF NOT EXISTS public.maintenance_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  work_order_id uuid NOT NULL REFERENCES public.work_orders (id) ON DELETE CASCADE,
  elevator_id uuid NOT NULL REFERENCES public.elevators (id) ON DELETE CASCADE,
  technician_id uuid NOT NULL REFERENCES public.users (id) ON DELETE RESTRICT,
  ts_en_13015_form jsonb NOT NULL DEFAULT '{}'::jsonb,
  biometric_signature_provider text,
  biometric_signature_reference text,
  biometric_signature_hash text,
  biometric_signed_at timestamptz,
  notes text,
  submitted_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_maintenance_reports_work_order ON public.maintenance_reports (work_order_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_reports_elevator ON public.maintenance_reports (elevator_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_reports_technician ON public.maintenance_reports (technician_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_reports_form_gin ON public.maintenance_reports USING gin (ts_en_13015_form);

CREATE TABLE IF NOT EXISTS public.iot_telemetry_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  elevator_id uuid NOT NULL REFERENCES public.elevators (id) ON DELETE CASCADE,
  vibration_level numeric(12,4),
  motor_current numeric(12,4),
  temperature numeric(8,3),
  humidity numeric(8,3),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_iot_telemetry_elevator_time ON public.iot_telemetry_logs (elevator_id, recorded_at DESC);

CREATE TABLE IF NOT EXISTS public.predictive_alerts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  elevator_id uuid NOT NULL REFERENCES public.elevators (id) ON DELETE CASCADE,
  predicted_component text NOT NULL,
  failure_probability_percentage numeric(5,2) NOT NULL
    CHECK (failure_probability_percentage >= 0 AND failure_probability_percentage <= 100),
  estimated_failure_days integer CHECK (estimated_failure_days IS NULL OR estimated_failure_days >= 0),
  model_version text,
  acknowledged boolean NOT NULL DEFAULT false,
  acknowledged_by uuid REFERENCES public.users (id) ON DELETE SET NULL,
  acknowledged_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_predictive_alerts_elevator ON public.predictive_alerts (elevator_id);
CREATE INDEX IF NOT EXISTS idx_predictive_alerts_ack ON public.predictive_alerts (acknowledged) WHERE NOT acknowledged;

-- =============================================================================
-- 2. FONKSİYONLAR VE TRİGGER’LAR
-- =============================================================================

CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT u.role FROM public.users u WHERE u.id = auth.uid() LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.enforce_user_privileged_columns()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  actor_role text;
BEGIN
  IF coalesce((auth.jwt()->>'role'), '') = 'service_role' THEN
    RETURN NEW;
  END IF;
  SELECT u.role INTO actor_role FROM public.users u WHERE u.id = auth.uid();
  IF actor_role = 'admin' THEN
    RETURN NEW;
  END IF;
  IF NEW.role IS DISTINCT FROM OLD.role OR NEW.gamification_points IS DISTINCT FROM OLD.gamification_points THEN
    RAISE EXCEPTION 'only administrators may change role or gamification_points';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tr_users_privileged_guard ON public.users;
CREATE TRIGGER tr_users_privileged_guard
  BEFORE UPDATE ON public.users
  FOR EACH ROW EXECUTE FUNCTION public.enforce_user_privileged_columns();

DROP TRIGGER IF EXISTS tr_users_updated ON public.users;
CREATE TRIGGER tr_users_updated
  BEFORE UPDATE ON public.users
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS tr_elevators_updated ON public.elevators;
CREATE TRIGGER tr_elevators_updated
  BEFORE UPDATE ON public.elevators
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS tr_work_orders_updated ON public.work_orders;
CREATE TRIGGER tr_work_orders_updated
  BEFORE UPDATE ON public.work_orders
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS tr_maintenance_reports_updated ON public.maintenance_reports;
CREATE TRIGGER tr_maintenance_reports_updated
  BEFORE UPDATE ON public.maintenance_reports
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS tr_predictive_alerts_updated ON public.predictive_alerts;
CREATE TRIGGER tr_predictive_alerts_updated
  BEFORE UPDATE ON public.predictive_alerts
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.users (id, role, full_name)
  VALUES (
    NEW.id,
    CASE
      WHEN (NEW.raw_user_meta_data->>'role') IN ('admin', 'supervisor', 'technician', 'viewer')
      THEN (NEW.raw_user_meta_data->>'role')
      ELSE 'technician'
    END,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email)
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

CREATE OR REPLACE FUNCTION public.update_elevator_cabin_occupancy(p_elevator_id uuid, p_occupancy numeric)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.elevators
  SET cabin_occupancy_percentage = p_occupancy,
      cabin_occupancy_updated_at = now()
  WHERE id = p_elevator_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.acknowledge_predictive_alert(p_alert_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.predictive_alerts
  SET
    acknowledged = true,
    acknowledged_by = auth.uid(),
    acknowledged_at = now()
  WHERE id = p_alert_id
    AND NOT acknowledged;
END;
$$;

REVOKE ALL ON FUNCTION public.update_elevator_cabin_occupancy(uuid, numeric) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.acknowledge_predictive_alert(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_elevator_cabin_occupancy(uuid, numeric) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.acknowledge_predictive_alert(uuid) TO authenticated, service_role;

-- =============================================================================
-- 3. RLS
-- =============================================================================

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.elevators ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.work_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.maintenance_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.iot_telemetry_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.predictive_alerts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS users_select_own_or_elevated ON public.users;
CREATE POLICY users_select_own_or_elevated ON public.users FOR SELECT
  USING (
    auth.uid() = id
    OR public.current_user_role() IN ('admin', 'supervisor', 'viewer')
  );

DROP POLICY IF EXISTS users_update_own_profile ON public.users;
CREATE POLICY users_update_own_profile ON public.users FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS elevators_select_authenticated ON public.elevators;
CREATE POLICY elevators_select_authenticated ON public.elevators FOR SELECT
  USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS elevators_insert_admin_supervisor ON public.elevators;
CREATE POLICY elevators_insert_admin_supervisor ON public.elevators FOR INSERT
  WITH CHECK (public.current_user_role() IN ('admin', 'supervisor'));

DROP POLICY IF EXISTS elevators_update_admin_supervisor ON public.elevators;
CREATE POLICY elevators_update_admin_supervisor ON public.elevators FOR UPDATE
  USING (public.current_user_role() IN ('admin', 'supervisor'))
  WITH CHECK (public.current_user_role() IN ('admin', 'supervisor'));

DROP POLICY IF EXISTS work_orders_select_scope ON public.work_orders;
CREATE POLICY work_orders_select_scope ON public.work_orders FOR SELECT
  USING (
    public.current_user_role() IN ('admin', 'supervisor', 'viewer')
    OR assigned_technician_id = auth.uid()
    OR created_by = auth.uid()
  );

DROP POLICY IF EXISTS work_orders_insert_elevated ON public.work_orders;
CREATE POLICY work_orders_insert_elevated ON public.work_orders FOR INSERT
  WITH CHECK (
    public.current_user_role() IN ('admin', 'supervisor')
    OR (
      public.current_user_role() = 'technician'
      AND assigned_technician_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS work_orders_update_scope ON public.work_orders;
CREATE POLICY work_orders_update_scope ON public.work_orders FOR UPDATE
  USING (
    public.current_user_role() IN ('admin', 'supervisor')
    OR assigned_technician_id = auth.uid()
  )
  WITH CHECK (
    public.current_user_role() IN ('admin', 'supervisor')
    OR assigned_technician_id = auth.uid()
  );

DROP POLICY IF EXISTS maintenance_reports_select_scope ON public.maintenance_reports;
CREATE POLICY maintenance_reports_select_scope ON public.maintenance_reports FOR SELECT
  USING (
    public.current_user_role() IN ('admin', 'supervisor')
    OR technician_id = auth.uid()
  );

DROP POLICY IF EXISTS maintenance_reports_insert_technician ON public.maintenance_reports;
CREATE POLICY maintenance_reports_insert_technician ON public.maintenance_reports FOR INSERT
  WITH CHECK (technician_id = auth.uid());

DROP POLICY IF EXISTS maintenance_reports_update_own_draft ON public.maintenance_reports;
CREATE POLICY maintenance_reports_update_own_draft ON public.maintenance_reports FOR UPDATE
  USING (technician_id = auth.uid())
  WITH CHECK (technician_id = auth.uid());

DROP POLICY IF EXISTS iot_logs_select_scope ON public.iot_telemetry_logs;
CREATE POLICY iot_logs_select_scope ON public.iot_telemetry_logs FOR SELECT
  USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS predictive_select_scope ON public.predictive_alerts;
CREATE POLICY predictive_select_scope ON public.predictive_alerts FOR SELECT
  USING (auth.role() = 'authenticated');

-- =============================================================================
-- 4. Realtime (yeniden çalıştırılabilir)
-- =============================================================================

DO $pub$
BEGIN
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.iot_telemetry_logs;
  EXCEPTION
    WHEN duplicate_object THEN NULL;
    WHEN OTHERS THEN
      IF SQLERRM NOT LIKE '%already member%' THEN RAISE; END IF;
  END;
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.elevators;
  EXCEPTION
    WHEN duplicate_object THEN NULL;
    WHEN OTHERS THEN
      IF SQLERRM NOT LIKE '%already member%' THEN RAISE; END IF;
  END;
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.predictive_alerts;
  EXCEPTION
    WHEN duplicate_object THEN NULL;
    WHEN OTHERS THEN
      IF SQLERRM NOT LIKE '%already member%' THEN RAISE; END IF;
  END;
END
$pub$;

COMMENT ON TABLE public.iot_telemetry_logs IS 'Sensör telemetrisi; Realtime INSERT dinleme.';
COMMENT ON TABLE public.predictive_alerts IS 'Kestirimci bakım uyarıları.';
COMMENT ON COLUMN public.maintenance_reports.ts_en_13015_form IS 'TS EN 13015 periyodik bakım formu (jsonb).';
