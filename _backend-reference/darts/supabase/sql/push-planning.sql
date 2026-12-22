-- Maak vooraf de Vault secrets darts_push_url en darts_push_secret aan.
-- De URL is de volledige URL van de Edge Function.
SELECT cron.schedule('bal-enzo-darts-push', '* * * * *', $job$
  SELECT net.http_post(
    url := config.url,
    headers := jsonb_build_object('Content-Type','application/json','x-darts-push-secret',config.secret),
    body := '{}'::jsonb,
    timeout_milliseconds := 25000
  )
  FROM (
    SELECT (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name='darts_push_url') AS url,
           (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name='darts_push_secret') AS secret
  ) AS config
  WHERE config.url IS NOT NULL AND config.secret IS NOT NULL;
$job$);
