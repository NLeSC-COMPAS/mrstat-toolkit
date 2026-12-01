using SurrogateHub: SurrogateHub, Found, NotFound
using Test

include("setup.jl")

@testset "SurrogateHub" begin
    include("test_configs.jl")
    include("test_signature.jl")

    configs = Dict("data" => Dict("TR_s" => 0.00558), "model" => Dict("activation" => "relu"))

    @testset "find returns a model in the hub folder (placeholder, for any configs)" begin
        mktempdir() do hub
            answer = SurrogateHub.find(hub, configs)
            @test answer isa Found
            @test dirname(answer.path) == hub
            @test answer.family == "fisp600-rank16"
            @test answer.version == v"0.1.0-beta.1"
        end
    end

    @testset "find does not write to the hub folder" begin
        mktempdir() do hub
            SurrogateHub.find(hub, configs)
            @test isempty(readdir(hub))
        end
    end

    @testset "NotFound gives the reason" begin
        @test NotFound("No model for these configs").reason == "No model for these configs"
    end
end
