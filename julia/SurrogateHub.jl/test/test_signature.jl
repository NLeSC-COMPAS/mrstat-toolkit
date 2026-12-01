using SurrogateHub: IGNORED, configs_to_text, format_value, load_configs, signature

# helpers ===============================================================
# Write the test configs (FILES in setup.jl) to a temporary folder, and return their
# signature. With a `file` and a `change`, replace a text in that file first, to see if the
# signature changes. FILES itself does not change.
#
#   signature_of_test_configs()                               # the configs as they are
#   signature_of_test_configs("model.yaml", "relu" => "gelu") # gelu in place of relu
function signature_of_test_configs(
        file::Union{String, Nothing} = nothing,
        change::Union{Pair{String, String}, Nothing} = nothing,
    )::String
    if file === nothing
        dir = write_files()
    else
        # Without this, a test could pass because nothing changed
        occursin(first(change), FILES[file]) || error("$file does not have the text: $(first(change))")
        dir = write_files(file => replace(FILES[file], change))
    end
    return signature(yaml_files(dir))
end
# ======================================================================

@testset "Writing a config value as text" begin
    @testset "1 and 1.0 give the same text" begin
        @test format_value(64) == "64"
        @test format_value(64.0) == "64"
    end

    @testset "0.0 and -0.0 give the same text" begin
        @test format_value(0.0) == "0"
        @test format_value(-0.0) == "0"
    end

    @testset "Other numbers, texts, true and lists" begin
        @test format_value(0.00558) == "0.00558"
        @test format_value(1.0e300) == "1.0e300"
        @test format_value("relu") == "relu"
        @test format_value(true) == "true"
        @test format_value([1.5, 2.0]) == "[1.5,2]"
    end

    @testset "An empty value gives an error" begin
        @test_throws MethodError format_value(nothing)
    end
end

@testset "Making the signature" begin
    @testset "The configs become one line for each value, in alphabetical order" begin
        configs = load_configs(yaml_files(write_files()))
        @test configs_to_text(configs) == """
            data.TR_s=0.00558
            data.TW_s=0
            data.parameter_ranges.T1_s.lower=0.1
            data.parameter_ranges.T1_s.upper=6
            data.rf_angle=[1.5,2,0]
            data.rf_angle_file=rf/angle.txt
            data.wait_spoiling=true
            experiment.device=cuda
            experiment.seed=42
            model.activation=relu
            model.signal.rank=16
            """
    end

    @testset "The signature is the SHA-256 of these lines" begin
        # From the sha256sum command. If it changes, earlier models are not found any more.
        @test signature_of_test_configs() == "c7ba5793130f15cdb12608628e8fd7ecbc9b85e926aa598586917b320d8d746c"
    end
end

@testset "The signature stays the same if" begin
    expected = signature_of_test_configs()

    @testset "1.0 is written as 0" begin
        @test signature_of_test_configs("data.yaml", "TW_s: 0.0" => "TW_s: 0") == expected
    end

    @testset "the keys in a file have another order" begin
        @test signature_of_test_configs("model.yaml", FILES["model.yaml"] => "signal: {rank: 16}\nactivation: \"relu\"\n") == expected
    end

    @testset "the files have another order" begin
        @test signature(reverse(yaml_files(write_files()))) == expected
    end

    @testset "a key in IGNORED has another value" begin
        IGNORED["experiment"] = ["device"]
        try
            @test signature_of_test_configs("experiment.yaml", "cuda" => "cpu") == signature_of_test_configs()
        finally
            delete!(IGNORED, "experiment")
        end
    end
end

@testset "The signature changes if" begin
    expected = signature_of_test_configs()

    @testset "a value changes: $old to $new in $file" for (file, old, new) in (
            ("data.yaml", "TR_s: 0.00558", "TR_s: 0.00559"),
            ("data.yaml", "upper: 6.0", "upper: 5.0"),
            ("data.yaml", "wait_spoiling: true", "wait_spoiling: false"),
            ("model.yaml", "relu", "gelu"),
            ("model.yaml", "rank: 16", "rank: 32"),
            ("experiment.yaml", "seed: 42", "seed: 43"),
        )
        @test signature_of_test_configs(file, old => new) != expected
    end

    @testset "a file has a new key" begin
        @test signature_of_test_configs("model.yaml", "activation" => "new: 1\nactivation") != expected
    end

    @testset "there is a new config file" begin
        @test signature(yaml_files(write_files("testing.yaml" => "n_runs: 20\n"))) != expected
    end

    @testset "a number in the RF file changes, but not its path" begin
        @test signature_of_test_configs("rf/angle.txt", "1.5\n2\n" => "1.5\n2.000001\n") != expected
    end

    @testset "the numbers in the RF file have another order" begin
        @test signature_of_test_configs("rf/angle.txt", "1.5\n2\n" => "2\n1.5\n") != expected
    end

    @testset "a key that is not in IGNORED changes, next to one that is" begin
        IGNORED["experiment"] = ["device"]
        try
            @test signature_of_test_configs("experiment.yaml", "seed: 42" => "seed: 43") != signature_of_test_configs()
        finally
            delete!(IGNORED, "experiment")
        end
    end
end
