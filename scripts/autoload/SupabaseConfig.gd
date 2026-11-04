extends Node
## Public client configuration for the Payback Town Supabase project.
## This is the public client key; never put a secret or service-role key here.

const PROJECT_URL := "https://drixbikyahsagpdxbzio.supabase.co"
const ANON_KEY := "sb_publishable_K3hPV9_qI31DwnW9lM37qg_tBIXLl3J"

func is_configured() -> bool:
	return not ANON_KEY.is_empty()
