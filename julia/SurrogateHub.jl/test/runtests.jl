using SurrogateHub: SurrogateHub
using Test

include("setup.jl")

@testset "SurrogateHub" begin
    include("test_configs.jl")
    include("test_signature.jl")
end
