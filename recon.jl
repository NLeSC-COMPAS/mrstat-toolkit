# Read the configs, print them and ask the surrogate-hub for a model.
#
#   julia --project=. recon.jl [CONFIG_DIR]
#
# CONFIG_DIR defaults to config/ next to this file.

using YAML

const CONFIG_DIR = joinpath(@__DIR__, "config")

"Return the configs in `dir`, by file name without the extension."
function load_configs(dir)
    files = filter(endswith(".yaml"), readdir(dir; join = true))
    isempty(files) && error("No .yaml files in $dir")
    return Dict(splitext(basename(file))[1] => YAML.load_file(file) for file in files)
end

"Ask the surrogate-hub for a model that fits `configs`. Return `nothing` if it has none."
function find_surrogate(configs)
    # Placeholder until the surrogate-hub exists (#23)
    @warn "The surrogate-hub does not exist yet, so there is no model"
    return nothing
end

function main(args)
    length(args) <= 1 || error("usage: recon.jl [CONFIG_DIR]")
    configs = load_configs(isempty(args) ? CONFIG_DIR : only(args))
    YAML.write(stdout, configs)
    return find_surrogate(configs)
end

main(ARGS)
