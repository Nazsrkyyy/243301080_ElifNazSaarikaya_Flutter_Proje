-- Saha mobil uygulama: anon / authenticated ile okuma-yazma (mevcut politikaların üstüne).
-- Supabase Dashboard → Authentication → Providers → Anonymous sign-ins: AÇIK olmalı.

DROP POLICY IF EXISTS elevators_saha_select ON public.elevators;
CREATE POLICY elevators_saha_select ON public.elevators
  FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS elevators_saha_insert ON public.elevators;
CREATE POLICY elevators_saha_insert ON public.elevators
  FOR INSERT TO anon, authenticated WITH CHECK (true);

DROP POLICY IF EXISTS elevators_saha_update ON public.elevators;
CREATE POLICY elevators_saha_update ON public.elevators
  FOR UPDATE TO anon, authenticated
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS work_orders_saha_select ON public.work_orders;
CREATE POLICY work_orders_saha_select ON public.work_orders
  FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS work_orders_saha_insert ON public.work_orders;
CREATE POLICY work_orders_saha_insert ON public.work_orders
  FOR INSERT TO anon, authenticated WITH CHECK (true);

DROP POLICY IF EXISTS work_orders_saha_update ON public.work_orders;
CREATE POLICY work_orders_saha_update ON public.work_orders
  FOR UPDATE TO anon, authenticated
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS maintenance_reports_saha_select ON public.maintenance_reports;
CREATE POLICY maintenance_reports_saha_select ON public.maintenance_reports
  FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS maintenance_reports_saha_insert ON public.maintenance_reports;
CREATE POLICY maintenance_reports_saha_insert ON public.maintenance_reports
  FOR INSERT TO anon, authenticated WITH CHECK (true);

DROP POLICY IF EXISTS maintenance_reports_saha_update ON public.maintenance_reports;
CREATE POLICY maintenance_reports_saha_update ON public.maintenance_reports
  FOR UPDATE TO anon, authenticated
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS predictive_alerts_saha_select ON public.predictive_alerts;
CREATE POLICY predictive_alerts_saha_select ON public.predictive_alerts
  FOR SELECT TO anon, authenticated USING (true);
