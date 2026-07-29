CreateConVar(
    "dpa_sv_enabled",
    "1",
    bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY),
    "Enable Dynamic Prop Ambience for clients."
)
