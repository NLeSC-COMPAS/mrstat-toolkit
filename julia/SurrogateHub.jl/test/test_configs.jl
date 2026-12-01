using SurrogateHub: load_configs

@testset "Loading the config files" begin
    @testset "data.yaml becomes the section data, and so on" begin
        configs = load_configs(yaml_files(write_files()))
        @test Set(keys(configs)) == Set(["data", "model", "experiment"])
        @test configs["model"]["signal"]["rank"] == 16
    end

    @testset "rf_angle_file adds the numbers of its file as rf_angle" begin
        data = load_configs(yaml_files(write_files()))["data"]
        @test data["rf_angle"] == [1.5, 2.0, 0.0]
        @test data["rf_angle_file"] == "rf/angle.txt"
    end

    @testset "The path in rf_angle_file is relative to data.yaml, not to the current folder" begin
        paths = yaml_files(write_files())
        cd(mktempdir()) do
            @test load_configs(paths)["data"]["rf_angle"] == [1.5, 2.0, 0.0]
        end
    end

    @testset "rf_angle_file inside a dictionary is read too" begin
        dir = write_files("data.yaml" => "sequence: {rf_angle_file: rf/angle.txt}\n")
        data = load_configs(yaml_files(dir))["data"]
        @test data["sequence"]["rf_angle"] == [1.5, 2.0, 0.0]
    end

    @testset "rf_angle and rf_angle_file together give an error" begin
        dir = write_files("data.yaml" => "rf_angle: [1]\nrf_angle_file: rf/angle.txt\n")
        @test_throws ErrorException load_configs(yaml_files(dir))
    end

    @testset "Two config files with the same name give an error" begin
        paths = [joinpath(write_files(), "data.yaml"), joinpath(write_files(), "data.yaml")]
        @test_throws ErrorException load_configs(paths)
    end

    @testset "A missing config file gives an error" begin
        @test_throws SystemError load_configs([joinpath(write_files(), "other.yaml")])
    end

    @testset "A missing RF file gives an error" begin
        dir = write_files("data.yaml" => "rf_angle_file: no.txt")
        @test_throws SystemError load_configs(yaml_files(dir))
    end

    @testset "A text in an RF file gives an error" begin
        dir = write_files("rf/angle.txt" => "1.5\nabc\n")
        @test_throws ArgumentError load_configs(yaml_files(dir))
    end
end
