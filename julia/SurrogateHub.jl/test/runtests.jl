using SurrogateHub: SurrogateHub, Found, NotFound
using Test

@testset "SurrogateHub" begin
    configs = Dict("data" => Dict("TR_s" => 0.00558), "model" => Dict("activation" => "relu"))

    @testset "find returns a model in the hub" begin
        mktempdir() do hub
            answer = SurrogateHub.find(hub, configs)
            @test answer isa Found
            @test dirname(answer.path) == hub
            @test answer.family == "fisp600-rank16"
            @test answer.version == v"0.1.0-beta.1"
        end
    end

    @testset "find does not write to the hub" begin
        mktempdir() do hub
            SurrogateHub.find(hub, configs)
            @test isempty(readdir(hub))
        end
    end

    @testset "NotFound has a reason" begin
        @test NotFound("No model for these configs").reason == "No model for these configs"
    end
end
