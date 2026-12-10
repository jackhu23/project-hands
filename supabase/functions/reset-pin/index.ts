import { resetPin } from "../_shared/handlers.ts";
import { supabaseBackend } from "../_shared/supabase_backend.ts";

Deno.serve((req) => resetPin(req, supabaseBackend()));
