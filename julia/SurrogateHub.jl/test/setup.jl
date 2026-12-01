# Setup test data
const FILES = Dict(
    "data.yaml" => """
        TR_s: 0.00558
        TW_s: 0.0
        wait_spoiling: true
        rf_angle_file: "rf/angle.txt"
        parameter_ranges:
          T1_s: {lower: 0.1, upper: 6.0}
        """,
    "model.yaml" => """
        activation: "relu"
        signal: {rank: 16}
        """,
    "experiment.yaml" => """
        seed: 42
        device: "cuda"
        """,
    "rf/angle.txt" => "1.5\n2\n\n-0.0\n",
)

# Write the files to a new folder. `changes` replaces or adds files.
function write_files(changes::Pair...)
    dir = mktempdir()
    for (name, content) in merge(FILES, Dict(changes...))
        mkpath(dirname(joinpath(dir, name)))
        write(joinpath(dir, name), content)
    end
    return dir
end

# The paths of the YAML files in `dir`
function yaml_files(dir)
    return filter(endswith(".yaml"), readdir(dir; join = true))
end
