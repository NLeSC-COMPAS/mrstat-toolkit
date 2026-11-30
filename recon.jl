# Read the configs and print them.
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

function main(args)
    length(args) <= 1 || error("usage: recon.jl [CONFIG_DIR]")
    return YAML.write(stdout, load_configs(isempty(args) ? CONFIG_DIR : only(args)))
end

main(ARGS)
