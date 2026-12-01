# The signature of a model: a SHA-256 of its configs.

# TODO: for now, assume that all configs change the model. Put the keys that do not here,
# by section, for example "training" => ["compile_train_step"]
const IGNORED = Dict{String, Vector{String}}()

# Formatters: value to text. 1 and 1.0 must give the same text, YAML files mix them
function format_value(x::Integer)::String
    return string(x)
end

function format_value(x::AbstractFloat)::String
    if isinteger(x) && abs(x) < 2.0^53
        return string(Int(x))
    else
        return string(Float64(x))
    end
end

# With quotes, or "true" and true would give the same text
function format_value(x::AbstractString)::String
    return string('"', escape_string(x), '"')
end

function format_value(x::AbstractVector)::String
    return string('[', join(format_value.(x), ','), ']')
end

# Add the line "name=value" to `lines`
function add_lines!(lines, name, value)::Vector{String}
    push!(lines, "$name=$(format_value(value))\n")
    return lines
end

# Names are not quoted. Without this, "a.b" looks like b inside a
function check_name(name)
    occursin(r"^[\w-]+\z", name) || error("The name $(repr(name)) can have only letters, numbers, _ and -")
    return nothing
end

# An empty dictionary has no lines, so it would look like a missing one
function check_not_empty(name, config::AbstractDict)
    isempty(config) && error("$name is empty")
    return nothing
end

# Add a line for each value in `config`, also in the dictionaries inside it
function add_section!(lines, name, config::AbstractDict)::Vector{String}
    for (key, value) in config
        check_name(key)
        if value isa AbstractDict
            check_not_empty("$name.$key", value)
            add_section!(lines, "$name.$key", value)
        else
            add_lines!(lines, "$name.$key", value)
        end
    end
    return lines
end

# The text that `signature` hashes
function configs_to_text(configs::AbstractDict)::String
    lines = String[]
    for (section, config) in configs
        check_name(section)
        check_not_empty(section, config)
        ignored = get(IGNORED, section, String[])
        add_section!(lines, section, filter(p -> first(p) ∉ ignored, config))
    end
    # dictionaries have no fixed order, and here the order of it will
    # matter for the hashing algorithm, so make sure its sorted!
    # `sort!` does an alphabetical sort, maybe at some point we need another type
    return join(sort!(lines))
end

# Return the signature of the configs in the files `paths`. Different configs have
# different signatures. The order of the paths has no effect.
function signature(paths::AbstractVector{<:AbstractString})::String
    return bytes2hex(sha256(configs_to_text(load_configs(paths))))
end
