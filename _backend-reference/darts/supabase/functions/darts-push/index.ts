import { createClient } from "npm:@supabase/supabase-js@2";
import webPush from "npm:web-push@3.6.7";

const environment = (key: string) => {
  const value = Deno.env.get(key);
  if (!value) throw new Error("Missing configuration for " + key);
  return value;
};

type PushJob = {
  id: number;
  endpoint: string;
  p256dh: string;
  auth_secret: string;
  title: string;
  body: string;
  route: string;
  lease_id: string;
};

async function sameSecret(left: string, right: string) {
  const encoder = new TextEncoder();
  const [a, b] = await Promise.all([left, right].map(value =>
    crypto.subtle.digest("SHA-256", encoder.encode(value)).then(hash => new Uint8Array(hash))
  ));
  return a.reduce((difference, byte, index) => difference | (byte ^ b[index]), 0) === 0;
}

Deno.serve(async request => {
  if (request.method !== "POST") return new Response(null, {status:405});
  try {
    if (!await sameSecret(request.headers.get("x-darts-push-secret") ?? "", environment("DARTS_PUSH_SECRET"))) {
      return new Response(null, {status:401});
    }
    const db = createClient(environment("SUPABASE_URL"),environment("SUPABASE_SERVICE_ROLE_KEY"), {
      auth:{persistSession:false}
    });
    webPush.setVapidDetails(environment("DARTS_PUSH_SUBJECT"),environment("DARTS_PUSH_PUBLIC_KEY"),environment("DARTS_PUSH_PRIVATE_KEY"));
    const {data,error} = await db.rpc("v7_push_claim");
    if (error) throw error;

    const jobs: PushJob[] = data ?? [];
    let bookkeepingErrors = 0;
    for (let offset=0; offset<jobs.length; offset+=10) {
      await Promise.all(jobs.slice(offset,offset+10).map(async job => {
        let outcome = "sent";
        try {
          await webPush.sendNotification(
            {endpoint:job.endpoint,keys:{auth:job.auth_secret,p256dh:job.p256dh}},
            JSON.stringify({title:job.title,body:job.body,route:job.route,tag:"darts-"+job.id}),
            {TTL:3600,timeout:7000}
          );
        } catch (error) {
          const code = (error as {statusCode?:number}).statusCode;
          outcome = code === 404 || code === 410 ? "gone"
            : !code || [401,403,408,429].includes(code) || code >= 500 ? "retry" : "failed";
        }
        const {error: finishError} = await db.rpc("v7_push_finish",{p_id:job.id,p_lease:job.lease_id,p_outcome:outcome});
        if (finishError) bookkeepingErrors++;
      }));
    }
    return Response.json({claimed:jobs.length,bookkeepingErrors},{status:bookkeepingErrors ? 500 : 200});
  } catch (error) {
    console.error("Darts push dispatch failed", (error as {code?:string}).code ?? "configuration or connection");
    return Response.json({error:"Push dispatch failed"},{status:500});
  }
});
