# Log the signature of the configs.
#
#   julia --project=. recon.jl

using SurrogateHub: SurrogateHub

const CONFIG_DIR = joinpath(@__DIR__, "config")
const DATA = joinpath(CONFIG_DIR, "data.yaml")
const EXPERIMENT = joinpath(CONFIG_DIR, "experiment.yaml")
const EXPORT = joinpath(CONFIG_DIR, "export.yaml")
const MODEL = joinpath(CONFIG_DIR, "model.yaml")
const TESTING = joinpath(CONFIG_DIR, "testing.yaml")
const TRAINING = joinpath(CONFIG_DIR, "training.yaml")

const CONFIGS = [DATA, EXPERIMENT, EXPORT, MODEL, TESTING, TRAINING]

function main()
    # Not inside @info, because it hides errors
    signature = SurrogateHub.signature(CONFIGS)
    @info "Signature of the configs" signature
    return signature
end

main()
