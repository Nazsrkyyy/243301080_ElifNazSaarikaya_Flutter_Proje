-- Aşama 5: Periyodik bakım süreleri + rapor sonrası otomatik güncelleme
-- =============================================================================

ALTER TABLE public.elevators
  ADD COLUMN IF NOT EXISTS last_periodic_inspection_at timestamptz,
  ADD COLUMN IF NOT EXISTS next_periodic_inspection_due_at timestamptz,
  ADD COLUMN IF NOT EXISTS periodic_inspection_interval_months integer NOT NULL DEFAULT 12
    CHECK (periodic_inspection_interval_months > 0 AND periodic_inspection_interval_months <= 120);

CREATE INDEX IF NOT EXISTS idx_elevators_next_inspection
  ON public.elevators (next_periodic_inspection_due_at)
  WHERE next_periodic_inspection_due_at IS NOT NULL;

COMMENT ON COLUMN public.elevators.last_periodic_inspection_at IS 'Son TS EN 13015 / periyodik bakım raporu zamanı (maintenance_reports tetikler).';
COMMENT ON COLUMN public.elevators.next_periodic_inspection_due_at IS 'Bir sonraki periyodik bakım hedef tarihi.';
COMMENT ON COLUMN public.elevators.periodic_inspection_interval_months IS 'İki periyodik bakım arasındaki ay sayısı (varsayılan 12).';

-- Rapor kaydı girilince asansör satırındaki süreleri güncelle (RLS: SECURITY DEFINER).
CREATE OR REPLACE FUNCTION public.bump_elevator_periodic_after_report()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  m integer;
BEGIN
  SELECT periodic_inspection_interval_months
  INTO m
  FROM public.elevators
  WHERE id = NEW.elevator_id;

  IF NOT FOUND THEN
    RETURN NEW;
  END IF;

  IF m IS NULL OR m < 1 THEN
    m := 12;
  END IF;

  UPDATE public.elevators
  SET
    last_periodic_inspection_at = NEW.submitted_at,
    next_periodic_inspection_due_at = NEW.submitted_at + (m * interval '1 month'),
    updated_at = now()
  WHERE id = NEW.elevator_id;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tr_maintenance_reports_bump_inspection ON public.maintenance_reports;
CREATE TRIGGER tr_maintenance_reports_bump_inspection
  AFTER INSERT ON public.maintenance_reports
  FOR EACH ROW
  EXECUTE FUNCTION public.bump_elevator_periodic_after_report();

REVOKE ALL ON FUNCTION public.bump_elevator_periodic_after_report() FROM PUBLIC;
