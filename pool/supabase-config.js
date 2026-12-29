// Pool Sparring Matches gebruikt dezelfde centrale Supabase-auth als Bal Enzo Darts.
const SUPABASE_URL = "https://yqrmubeihisuasgnvahn.supabase.co";
const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_vxx5T3477wTrysXB2P7Srg_AAgsCASD";
const VAPID_PUBLIC_KEY = "BI35SoGUyZS2jBCfcr5vTtC-8e-G8Vld6XBJ-sljH5yrYT2VALvle2ToHPbf0SUOs6j8ZWqyn4D-SFvW6CaLaFU";
const supabaseClient = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);
