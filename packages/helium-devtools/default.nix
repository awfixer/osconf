{
  lib,
  python3Packages,
  fetchFromGitHub,
}:

let
  # nixpkgs ships mcp 2.x, which removed FastMCP. This tree is still the v1 API
  # (mcp<2 in pyproject.toml). Pin the last 1.x release until that migration.
  mcp1 = python3Packages.buildPythonPackage rec {
    pname = "mcp";
    # update: skip
    version = "1.30.0";
    pyproject = true;

    src = fetchFromGitHub {
      owner = "modelcontextprotocol";
      repo = "python-sdk";
      tag = "v${version}";
      hash = "sha256-EkmTqsK+vBJcURuwFkhtNJMFgtzgw/7Cd+Fpav4P/ko=";
    };

    build-system = with python3Packages; [
      hatchling
      uv-dynamic-versioning
    ];

    dependencies =
      with python3Packages;
      [
        anyio
        httpx
        httpx-sse
        pydantic
        starlette
        python-multipart
        sse-starlette
        pydantic-settings
        uvicorn
        jsonschema
        pyjwt
        typing-extensions
        typing-inspection
      ]
      ++ pyjwt.optional-dependencies.crypto;

    pythonImportsCheck = [ "mcp" ];
    doCheck = false;
  };

  # Run tests with an interpreter that has the package's runtime deps importable.
  pythonForTests = python3Packages.python.withPackages (
    ps: [
      ps.pytest
      ps.pytest-asyncio
      ps.aiohttp
      mcp1
      ps.uvicorn
      ps.starlette
    ]
  );
in
python3Packages.buildPythonApplication rec {
  pname = "helium-devtools";
  version = "0.1.0";
  src = ./.;
  pyproject = true;

  nativeBuildInputs = [ python3Packages.setuptools ];

  propagatedBuildInputs = [
    python3Packages.aiohttp
    mcp1
    python3Packages.uvicorn
    python3Packages.starlette
  ];

  nativeCheckInputs = with python3Packages; [
    pytestCheckHook
    pytest-asyncio
    pythonForTests
  ];

  pytestFlags = [ "tests" ];

  # pytestCheckHook uses the unwrapped python. Run the same tests with
  # pythonForTests so imports resolve.
  dontUsePytestCheck = true;
  installCheckPhase = ''
    runHook preCheck
    ${pythonForTests.interpreter} -m pytest tests
    runHook postCheck
  '';


  meta = {
    description = "Helium extension bridge, CDP shim, and MCP server";
    mainProgram = "helium-devtools";
  };
}
