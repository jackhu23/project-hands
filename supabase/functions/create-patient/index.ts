import { createPatient } from "../_shared/handlers.ts";
import { supabaseBackend } from "../_shared/supabase_backend.ts";

Deno.serve((req) => createPatient(req, supabaseBackend()));
