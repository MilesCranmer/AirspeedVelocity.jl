using AirspeedVelocity
using OrderedCollections: OrderedDict
using Pkg
using Documenter
using Documenter: Remotes

# First, we copy README.md to index.md,
# replacing <README> in _index.md with the contents of README.md:

# In-page link and video compatibility with Documenter.jl
# e.g., linkify("[see this](#this-is-a-heading)") == "[see this](#This-is-a-Heading)"
# if the README has a heading "This is a Heading".
github_anchor(heading) = replace(lowercase(heading), r"[^\w\- ]" => "", ' ' => '-')
documenter_anchor(heading) = replace(heading, '`' => "", ' ' => '-')
const ANCHORS = Dict(
    github_anchor(m[1]) => documenter_anchor(m[1]) for
    m in eachmatch(r"^#+ +(.+?) *$"m, read("README.md", String))
)
linkify(line) = replace(line, r"(?<=\]\(#)[^)]+(?=\))" => anchor -> ANCHORS[anchor])
isvideo(line) = contains("AirspeedVelocity.jl/assets")(line)
function video(line)
    """```@raw html
    <video src="$(line)" controls="controls" muted="muted"></video>
    ```"""
end

open("docs/src/index.md", "w") do io
    for line in eachline("docs/src/_index.md")
        if occursin(r"<README>", line)
            for rline in eachline("README.md")
                if isvideo(rline)
                    println(io, video(rline))
                else
                    println(io, linkify(rline))
                end
            end
        else
            println(io, line)
        end
    end
end

DocMeta.setdocmeta!(
    AirspeedVelocity,
    :DocTestSetup,
    :(using AirspeedVelocity);
    recursive = true,
)

makedocs(;
    modules = [AirspeedVelocity],
    authors = "Miles Cranmer <miles.cranmer@gmail.com>",
    repo = Remotes.GitHub("MilesCranmer", "AirspeedVelocity.jl"),
    sitename = "AirspeedVelocity.jl",
    format = Documenter.HTML(;
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://astroautomata.com/AirspeedVelocity.jl/stable",
        edit_link = "master",
        assets = String[],
    ),
    pages = ["Home" => "index.md", "API" => "api.md"],
    warnonly = true,
)

deploydocs(; repo = "github.com/MilesCranmer/AirspeedVelocity.jl", devbranch = "master")
