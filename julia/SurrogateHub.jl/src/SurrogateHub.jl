module SurrogateHub

using SHA: sha256
using YAML: YAML

include("configs.jl")
include("signature.jl")

# A model that is ready to be used. `path` is the folder of its bundle.
struct Found
    path::String
    family::String
    version::VersionNumber
end

# No model is ready. `reason` is a text for a person.
struct NotFound
    reason::String
end

"""
    find(hub, configs) -> Union{Found, NotFound}

Look in the folder `hub` for a model that fits `configs`, a dictionary of the config
sections (`"data"`, `"model"`, ...). The hub decides which values matter. It never
trains a model and never writes to `hub`.
"""
function find(hub::AbstractString, configs::AbstractDict)
    #==================================================#
    # Placeholder: the matching is not implemented yet #
    #        >> do the magic matching here <<
    #==================================================#
    # return NotFound("No model for these configs")
    return Found(joinpath(hub, "fisp600-rank16"), "fisp600-rank16", v"0.1.0-beta.1")
end

end
