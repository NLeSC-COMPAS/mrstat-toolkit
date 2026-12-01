# Read the configs, and the files that they name.

# Read a file with one number on each line
function read_numbers(file)::Vector{Float64}
    lines = strip.(readlines(file))
    return parse.(Float64, filter(!isempty, lines))
end

# Add the values of the files that `config` names, because a file can change and keep its
# path. For example, rf_angle_file gives rf_angle. The paths are relative to `dir`.
function add_file_values!(config::AbstractDict, dir)::AbstractDict
    for key in collect(keys(config))
        if endswith(key, "_file")
            config[chopsuffix(key, "_file")] = read_numbers(joinpath(dir, config[key]))
        end
    end
    return config
end

# Return the configs in the files `paths`, by file name without the extension
function load_configs(paths)::AbstractDict
    configs = Dict{String, Any}()
    for path in paths
        section = splitext(basename(path))[1]
        configs[section] = add_file_values!(YAML.load_file(path), dirname(path))
    end
    return configs
end
