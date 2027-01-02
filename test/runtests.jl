using Test
using Preferences: set_preferences!

set_preferences!(
    "AirspeedVelocity",
    "instability_check" => "error",
    "instability_check_codegen_level" => "min";
    force=true,
)

using AirspeedVelocity

using TestItems: @testitem
using TestItemRunner

@run_package_tests

@testitem "Test run benchmarking" begin
    using AirspeedVelocity

    script_dir = mktempdir()
    output_dir = mktempdir()
    script = joinpath(script_dir, "bench.jl")
    open(script, "w") do io
        write(
            io,
            """
        using BenchmarkTools
        using SymbolicRegression

        @assert PACKAGE_VERSION in (v"0.15.3", v"0.16.2")

        const SUITE = BenchmarkGroup()
        SUITE["eval_tree_array"] = begin
            b = BenchmarkGroup()
            options = Options(; binary_operators=[+, -, *], unary_operators=[cos])
            x, y = Node(; feature=1), Node(; feature=2)
            tree = x + cos(3.2f0 * y)

            X = randn(Float32, 2, 10)
            f() = eval_tree_array(tree, X, options)
            b["eval_10"] = @benchmarkable f() evals=1 samples=100

            X2 = randn(Float32, 2, 20)
            f2() = eval_tree_array(tree, X2, options)
            f2() # warmup
            b["eval_20"] = @benchmarkable f2() evals=1 samples=100

            b
        end
        """,
        )
    end

    results = benchmark(
        "SymbolicRegression", ["v0.15.3", "v0.16.2"]; script=script, output_dir=output_dir
    )
    @test length(results) == 2
    @test "SymbolicRegression@v0.15.3" in keys(results)
    @test "SymbolicRegression@v0.16.2" in keys(results)
    @test length(
        results["SymbolicRegression@v0.15.3"]["data"]["eval_tree_array"]["data"]["eval_10"]["times"],
    ) == 100
    @test length(
        results["SymbolicRegression@v0.16.2"]["data"]["eval_tree_array"]["data"]["eval_10"]["times"],
    ) == 100

    # Create plots:
    combined_results = load_results(
        "SymbolicRegression", ["v0.15.3", "v0.16.2"]; input_dir=output_dir
    )
    plots = combined_plots(combined_results; npart=1)
    @test length(plots) == 3
    plots = combined_plots(combined_results; npart=2)
    @test length(plots) == 2
end

@testitem "Ensure Transducers.jl has its Project.toml copied" begin
    using AirspeedVelocity

    tmpdir = mktempdir()
    script = joinpath(tmpdir, "bench.jl")
    open(script, "w") do io
        write(io, """
            using BenchmarkTools
            using Transducers

            const SUITE = BenchmarkGroup()
            function f()
                return 1:3 |> Map(x -> 2x) |> collect
            end
            SUITE["simple"] = @benchmarkable f()
        """ |> s -> replace(s, r"^\s+" => ""))
    end

    # Test with CLI version:
    output_dir = mktempdir()
    benchpkg(
        "Transducers";
        rev="v0.4.50,v0.4.70",
        script=script,
        tune=true,
        output_dir=output_dir,
    )
    @test isfile(joinpath(output_dir, "results_Transducers@v0.4.50.json"))
    @test isfile(joinpath(output_dir, "results_Transducers@v0.4.70.json"))
end

@testitem "Test getting script" begin
    using AirspeedVelocity

    include("utils.jl")

    tmpdir = mktempdir()
    script_path, project_toml = AirspeedVelocity.Utils._get_script(;
        package_name="Convex", benchmark_on="v0.13.1"
    )

    script_downloaded = open(script_path, "r") do io
        read(io, String)
    end

    # Compare against truth:
    truth = """
    using Pkg
    tempdir = mktempdir()
    Pkg.activate(tempdir)
    Pkg.develop(PackageSpec(path=joinpath(@__DIR__, "..")))
    Pkg.add(["BenchmarkTools", "PkgBenchmark", "MathOptInterface"])
    Pkg.resolve()

    using Convex: Convex, ProblemDepot
    using BenchmarkTools
    using MathOptInterface
    const MOI = MathOptInterface
    const MOIU = MOI.Utilities

    const SUITE = BenchmarkGroup()

    problems =  [
                    "constant_fix!_with_complex_numbers",
                    "affine_dot_multiply_atom",
                    "affine_hcat_atom",
                    "affine_trace_atom",
                    "exp_entropy_atom",
                    "exp_log_perspective_atom",
                    "socp_norm_2_atom",
                    "socp_quad_form_atom",
                    "socp_sum_squares_atom",
                    "lp_norm_inf_atom",
                    "lp_maximum_atom",
                    "sdp_and_exp_log_det_atom",
                    "sdp_norm2_atom",
                    "sdp_lambda_min_atom",
                    "sdp_sum_largest_eigs",
                    "mip_integer_variables",
                ]

    SUITE["formulation"] = ProblemDepot.benchmark_suite(problems) do problem
        model = MOIU.MockOptimizer(MOIU.Model{Float64}())
        Convex.load_MOI_model!(model, problem)
    end
    """
    @test script_downloaded ≈ truth
end

@testitem "Test table generation" begin
    using AirspeedVelocity
    using OrderedCollections: OrderedDict

    include("utils.jl")

    combined_results = OrderedDict(
        "v1" => OrderedDict(
            "bench1" => Dict(
                "median" => 1.2e9,
                "75" => 1.3e9,
                "25" => 1.1e9,
                "memory" => 1e1,
                "allocs" => 1,
            ),
            "bench2" => Dict(
                "median" => 0.2e6,
                "75" => 0.3e6,
                "25" => 0.1e6,
                "memory" => 1024 / 10,
                "allocs" => 1e6,
            ),
            #= We leave out bench3 as a test =#
        ),
        "v2" => OrderedDict(
            "bench1" => Dict(
                "median" => 1.2e10,
                "75" => 1.3e10,
                "25" => 1.1e10,
                "memory" => 1024,
                "allocs" => 2,
            ),
            "bench2" => Dict(
                "median" => 0.2e5,
                "75" => 0.3e5,
                "25" => 0.1e5,
                "memory" => 1024 * 10,
                "allocs" => 3,
            ),
            "bench3" => Dict(
                "median" => 0.2e5,
                "75" => 0.3e5,
                "25" => 0.1e5,
                "memory" => 1024^2 / 10,
                "allocs" => 4,
            ),
        ),
    )

    truth = """
    |        | v1           | v2         | v1 / v2     |
    |:-------|:------------:|:----------:|:-----------:|
    | bench1 | 1.2 ± 0.2 s  | 12 ± 2 s   | 0.1 ± 0.024 |
    | bench2 | 0.2 ± 0.2 ms | 20 ± 20 μs | 10 ± 14     |
    | bench3 |              | 20 ± 20 μs |             |
    """
    @test truth ≈ create_table(combined_results)

    truth = """
    |        | v1                 | v2                | v1 / v2 |
    |:-------|:------------------:|:-----------------:|:-------:|
    | bench1 | 1  allocs: 10 B    | 2  allocs: 1 kB   | 0.00977 |
    | bench2 | 1 M allocs: 0.1 kB | 3  allocs: 10 kB  | 0.01    |
    | bench3 |                    | 4  allocs: 0.1 MB |         |
    """
    @test truth ≈ create_table(
        combined_results; formatter=AirspeedVelocity.TableUtils.format_memory, key="memory"
    )

    tmpdir = mktempdir()
    results_fname = joinpath(tmpdir, "results_TestPackage@v1.json")

    open(results_fname, "w") do io
        write(
            io,
            """{"tags":[],"data":{"findall":{"tags":[],"data":{"base": {"times":[1, 2, 3]},"xf-array":{"times":[5, 5, 5, 5, 5]},"xf-iter":{"times":[9, 9, 10, 11, 11]}}}}}""",
        )
    end

    original_stdout = stdout

    (rd, wr) = redirect_stdout()
    benchpkgtable("TestPackage"; rev="v1", input_dir=tmpdir)
    redirect_stdout(original_stdout)

    close(wr)
    s = read(rd, String)

    truth = """
    |                  | v1        |
    |:-----------------|:---------:|
    | findall/base     | 2 ± 1 ns  |
    | findall/xf-array | 5 ± 0 ns  |
    | findall/xf-iter  | 10 ± 2 ns |"""

    @test truth ≈ s
end

@testitem "Test table generation with fixed time units" begin
    using AirspeedVelocity
    using OrderedCollections: OrderedDict

    # test data with a range of time scales
    combined_results = OrderedDict(
        "v1" => OrderedDict(
            "fast_bench" => Dict(
                "median" => 100.0,  # 100 ns
                "75" => 120.0,
                "25" => 80.0,
            ),
            "medium_bench" => Dict(
                "median" => 1.5e6,  # 1.5 ms
                "75" => 1.6e6,
                "25" => 1.4e6,
            ),
            "slow_bench" => Dict(
                "median" => 2.0e9,  # 2 s
                "75" => 2.2e9,
                "25" => 1.8e9,
            ),
            "time_to_load" => Dict(
                "median" => 5.0e9,  # 5 s - should always use auto unit
                "75" => 5.5e9,
                "25" => 4.5e9,
            ),
        ),
    )

    # automatic units (default behavior)
    table_auto = create_table(combined_results; add_ratio_col=false)
    @test occursin("0.1 ± 0.04 μs", table_auto)  # fast_bench in μs (auto-selected)
    @test occursin("1.5 ± 0.2 ms", table_auto)   # medium_bench in ms
    @test occursin("2 ± 0.4 s", table_auto)      # slow_bench in s
    @test occursin("5 ± 1 s", table_auto)        # time_to_load in s (auto)

    # (time_unit, expected_fast, expected_medium, expected_slow)
    test_cases = [
        (:ms, "0.0001 ± 4e-05 ms", "1.5 ± 0.2 ms", "2e+03 ± 4e+02 ms"),
        (:us, "0.1 ± 0.04 μs", "1.5e+03 ± 2e+02 μs", "2e+06 ± 4e+05 μs"),
        (:ns, "100 ± 40 ns", "1.5e+06 ± 2e+05 ns", "2e+09 ± 4e+08 ns"),
        (:s, "1e-07 ± 4e-08 s", "0.0015 ± 0.0002 s", "2 ± 0.4 s"),
    ]

    @testset "time_unit=$(t_unit)" for (
        t_unit, expected_fast, expected_medium, expected_slow
    ) in test_cases
        table = create_table(combined_results; add_ratio_col=false, time_unit=t_unit)
        @test occursin(expected_fast, table)    # fast_bench
        @test occursin(expected_medium, table)  # medium_bench
        @test occursin(expected_slow, table)    # slow_bench
        # time_to_load should always remain "5 ± 1 s" regardless of time_unit
        @test occursin("5 ± 1 s", table)        # time_to_load always uses auto unit
    end

    # test that invalid time unit throws an error
    @test_throws ErrorException AirspeedVelocity.Utils.get_time_unit_scale("invalid_unit")
    @test AirspeedVelocity.Utils.get_time_unit_scale("μs") ==
        AirspeedVelocity.Utils.get_time_unit_scale("us")
end

@testitem "Test table sorting" begin
    using AirspeedVelocity
    using OrderedCollections: OrderedDict
    using JSON3: JSON3

    bench(median, memory) = Dict("median" => median, "memory" => memory, "allocs" => 1)

    # test data where sorting the formatted values would give the wrong order
    combined_results = OrderedDict(
        "v1" => OrderedDict(
            "a_same" => bench(2.0e3, 100),
            "b_only_v1" => bench(5.0e3, 100),
            "c_faster" => bench(1.0e9, 100),
            "d_slower" => bench(30.0, 400),
            "time_to_load" => bench(1.0e8, 100),
        ),
        "v2" => OrderedDict(
            "a_same" => bench(2.0e3, 200),
            "c_faster" => bench(1.0e6, 100),
            "d_slower" => bench(300.0, 100),
            "e_only_v2" => bench(1.0, 100),
            "time_to_load" => bench(1.0e9, 100),
        ),
    )

    function row_names(table)
        rows = split(strip(table), "\n")[3:end]
        return [String(strip(split(row, "|")[2])) for row in rows]
    end
    order(; kws...) = row_names(create_table(combined_results; kws...))

    by_name = ["a_same", "b_only_v1", "c_faster", "d_slower", "e_only_v2", "time_to_load"]
    @test order() == by_name
    @test order(; sort_by=:name) == by_name

    # Worst regression first:
    by_ratio = ["d_slower", "a_same", "c_faster", "b_only_v1", "e_only_v2", "time_to_load"]
    @test order(; sort_by=:ratio) == by_ratio
    @test order(; sort_by=:ratio, add_ratio_col=false) == by_ratio

    # Largest first:
    @test order(; sort_by=1) ==
        ["c_faster", "b_only_v1", "a_same", "d_slower", "e_only_v2", "time_to_load"]
    @test order(; sort_by=2) ==
        ["c_faster", "a_same", "d_slower", "e_only_v2", "b_only_v1", "time_to_load"]

    # Sort by memory instead of time:
    @test order(; sort_by=:ratio, key="memory") ==
        ["a_same", "c_faster", "d_slower", "b_only_v1", "e_only_v2", "time_to_load"]

    # Sort by worst ratio between neighbouring revisions:
    three_revs = OrderedDict(
        "v1" => OrderedDict(
            "a_faster" => bench(100.0, 0),
            "b_fixed" => bench(100.0, 0),
            "c_slower" => bench(100.0, 0),
            "d_not_in_v2" => bench(100.0, 0),
            "e_only_v1" => bench(100.0, 0),
        ),
        "v2" => OrderedDict(
            "a_faster" => bench(90.0, 0),
            "b_fixed" => bench(300.0, 0),
            "c_slower" => bench(110.0, 0),
        ),
        "v3" => OrderedDict(
            "a_faster" => bench(80.0, 0),
            "b_fixed" => bench(100.0, 0),
            "c_slower" => bench(120.0, 0),
            "d_not_in_v2" => bench(200.0, 0),
        ),
    )
    @test row_names(create_table(three_revs; sort_by=:ratio)) ==
        ["b_fixed", "d_not_in_v2", "c_slower", "a_faster", "e_only_v1"]

    # Should only change the order of the rows:
    sorted_lines(; kws...) = sort(split(create_table(combined_results; kws...), "\n"))
    @test sorted_lines(; sort_by=:ratio) == sorted_lines()

    # Error cases
    @test_throws ArgumentError create_table(combined_results; sort_by=:unknown)
    @test_throws ArgumentError create_table(combined_results; sort_by=0)
    @test_throws ArgumentError create_table(combined_results; sort_by=3)
    only_v1 = OrderedDict("v1" => combined_results["v1"])
    @test_throws ArgumentError create_table(only_v1; sort_by=:ratio)

    # Test with CLI version:
    tmpdir = mktempdir()
    for (rev, a, b) in (("v1", 10, 10), ("v2", 10, 20))
        data = Dict("a" => Dict("times" => [a]), "b" => Dict("times" => [b]))
        open(joinpath(tmpdir, "results_TestPackage@$rev.json"), "w") do io
            JSON3.write(io, Dict("data" => data))
        end
    end
    function cli_order(; kws...)
        output = joinpath(tmpdir, "table.md")
        open(output, "w") do io
            redirect_stdout(io) do
                benchpkgtable("TestPackage"; rev="v1,v2", input_dir=tmpdir, kws...)
            end
        end
        return row_names(read(output, String))
    end
    @test cli_order() == ["a", "b"]
    @test cli_order(; sort="ratio") == ["b", "a"]
    @test cli_order(; sort="2") == ["b", "a"]
    @test_throws ArgumentError cli_order(; sort="unknown")
end

@testitem "Dirty repo with filter" begin
    using AirspeedVelocity
    using Pkg
    using JSON

    # Create a package with a dirty repo:
    tmpdir = mktempdir()
    cd(tmpdir)
    Pkg.generate("TestPackage")
    path = joinpath(tmpdir, "TestPackage")
    run(`git -C "$path" init`)
    # write benchmarks.jl in the package:
    script = joinpath(path, "bench.jl")
    open(joinpath(script), "w") do io
        write(
            io,
            """
            using BenchmarkTools
            using TestPackage
            const SUITE = BenchmarkGroup()
            SUITE["cos"] = @benchmarkable cos(x) setup=(x=rand())
            SUITE["sin"] = @benchmarkable sin(x) setup=(x=rand())
            """,
        )
    end
    # place to store the results:
    results_dir = mktempdir(; cleanup=false)
    # test the dirty repo:
    benchpkg(
        "TestPackage";
        rev="dirty",
        script=script,
        path=path,
        output_dir=results_dir,
        filter="cos",
    )
    @test isfile(joinpath(results_dir, "results_TestPackage@dirty.json"))
    # check that only the cos benchmark was run:
    results = JSON.parsefile(joinpath(results_dir, "results_TestPackage@dirty.json"))
    @test length(keys(results["data"])) == 1
    @test "cos" in keys(results["data"])
end

@testitem "Fill in defaults" begin
    import AirspeedVelocity.Utils: get_package_name_defaults as pkg_defaults

    # Create a temporary directory with a Project.toml
    tmpdir = mktempdir()
    toml_path = joinpath(tmpdir, "Project.toml")
    toml_content = """
    name = "TestPackage"
    """
    write(toml_path, toml_content)

    # Should fill in from file:
    @test pkg_defaults("", "", tmpdir) == ("TestPackage", "", tmpdir)

    # URL and package name
    @test pkg_defaults("TestPackage", "https://github.com/user/repo", "") ==
        ("TestPackage", "https://github.com/user/repo", "")

    # No arguments
    cd(tmpdir) do
        @test pkg_defaults("", "", "") == ("TestPackage", "", ".")
    end

    # Package name, no arguments = leave untouched
    @test pkg_defaults("TestPackage", "", "") == ("TestPackage", "", "")

    # Error cases
    @test_throws ErrorException pkg_defaults("", "https://github.com/user/repo", "")
    @test_throws ErrorException pkg_defaults("", "https://github.com/user/repo", ".")
end

@testitem "Test parse_rev" begin
    using AirspeedVelocity.Utils: parse_rev

    # Setup a temporary directory and initialize a git repository
    tmpdir = mktempdir()
    cd(tmpdir)
    run(`git clone --depth 1 https://github.com/MilesCranmer/AirspeedVelocity.jl .`)

    # Test the parse_rev function
    default_branch = parse_rev("{DEFAULT}", tmpdir)
    @test default_branch == "master"

    other_rev = parse_rev("my-rev", tmpdir)
    @test other_rev == "my-rev"
end

@testset "parse_package_spec" begin
    using Pkg
    using AirspeedVelocity.Utils: parse_package_spec
    @test parse_package_spec("Example") == Pkg.PackageSpec(; name="Example")
    @test parse_package_spec("https://github.com/User/Package.jl") ==
        Pkg.PackageSpec(; url="https://github.com/User/Package.jl")
    @test parse_package_spec(
        "https://github.com/User/Package.jl#deadbeef12341234deadbeef12341234deadbeef"
    ) == Pkg.PackageSpec(;
        url="https://github.com/User/Package.jl",
        rev="deadbeef12341234deadbeef12341234deadbeef",
    )
    @test parse_package_spec("https://github.com/User/Package.jl#v1.0.0") ==
        Pkg.PackageSpec(; url="https://github.com/User/Package.jl", rev="v1.0.0")
    @test parse_package_spec("https://github.com/User/Package.jl@v1.0.0") ==
        Pkg.PackageSpec(; url="https://github.com/User/Package.jl", version="v1.0.0")
    @test parse_package_spec(joinpath(Base.homedir())) ==
        Pkg.PackageSpec(; path=joinpath(Base.homedir()))
    @test parse_package_spec("Package@v1.0.0") ==
        Pkg.PackageSpec(; name="Package", version="v1.0.0")
end

@testitem "default_branch()" begin
    @test AirspeedVelocity.Utils.default_branch() == "master"
    run(pipeline(ignorestatus(`git branch master`); stderr=devnull)) # On CI, this branch might not actually exist.
    run(`git branch trunk`)
    @test AirspeedVelocity.Utils.default_branch() == "master" # This requires internet access
    run(`git branch -d trunk`)
    @test AirspeedVelocity.Utils.default_branch() == "master"
    @test AirspeedVelocity.Utils.parse_rev("{DEFAULT}", "unused") == "master"
    @test AirspeedVelocity.Utils.parse_rev("lh/guess-default-branch", "unused") ==
        "lh/guess-default-branch"
end

@testitem "Unregistered extra package in benchmark project" begin
    using AirspeedVelocity
    using Pkg
    using TOML

    mktempdir() do dir
        target = joinpath(dir, "TargetPackage")
        helper = joinpath(dir, "HelperPackage")
        Pkg.generate(target; io=devnull)
        Pkg.generate(helper; io=devnull)
        run(`git -C $helper init -q`)
        run(`git -C $helper add Project.toml src`)
        run(
            `git -C $helper -c user.name=Test -c user.email=test@example.com commit -qm initial`,
        )

        uuid = TOML.parsefile(joinpath(helper, "Project.toml"))["uuid"]
        project = joinpath(dir, "Project.toml")
        write(project, "[deps]\nHelperPackage = \"$uuid\"\n")
        script = joinpath(dir, "bench.jl")
        write(
            script,
            """
            using BenchmarkTools, HelperPackage
            const SUITE = BenchmarkGroup()
            SUITE["helper"] = @benchmarkable identity(HelperPackage) evals=1 samples=1
            """,
        )

        result = benchmark(
            Pkg.PackageSpec(; name="TargetPackage", rev="dirty", path=target);
            output_dir=dir,
            script,
            project_toml=project,
            extra_pkgs=["file://$helper"],
            filter_benchmarks=["helper"],
        )
        @test haskey(result["data"], "helper")
    end
end

@testitem "dev sources" begin
    using AirspeedVelocity
    using Pkg
    using TOML

    tmpdir = mktempdir()
    cd(tmpdir)
    Pkg.generate("TestPackage")
    cd("TestPackage")
    Pkg.activate(".")

    Pkg.generate("Source1")
    Pkg.develop(path = "Source1")
    Pkg.add(url = "https://github.com/JuliaLang/Example.jl", rev = "master")

    proj_file = joinpath(tmpdir, "TestPackage/Project.toml")
    proj = TOML.parsefile(proj_file)
    proj["sources"] = get(proj, "sources", Dict{String, Any}())
    proj["sources"]["Source1"] = Dict("path" => "Source1")
    proj["sources"]["Example"] = Dict("url" => "https://github.com/JuliaLang/Example.jl", "rev" => "master")
    open(proj_file, "w") do io
        TOML.print(io, proj)
    end

    path = joinpath(tmpdir, "TestPackage")
    run(`git init`)
    run(`git add .`)
    run(`git config user.name "user"`)
    run(`git config user.email "user@example.com"`)
    run(`git commit -m "initial"`)
    script = joinpath(path, "bench.jl")

    open(joinpath(script), "w") do io
        write(
            io,
            """
            using BenchmarkTools
            using TestPackage
            const SUITE = BenchmarkGroup()
            SUITE["cos"] = @benchmarkable cos(x) setup=(x=rand())
            SUITE["sin"] = @benchmarkable sin(x) setup=(x=rand())
            """,
        )
    end

    results_dir = mktempdir(; cleanup=false)
    benchpkg(
        "TestPackage";
        rev="master",
        script=script,
        path=path,
        output_dir=results_dir,
    )

    @test isfile(joinpath(results_dir, "results_TestPackage@master.json"))
end
