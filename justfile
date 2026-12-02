test: dry
    pytest .tests/unit/
    bats -rT tests/

version-map:
    grep -riHne "version:\s" $(git ls-tree -r HEAD --name-only | grep -v "^\.") 2>/dev/null > .version-map

env:
    find workflow/envs/ -type f -iname "*.yaml" -print0 | xargs -0 -P 1 -I {} sh -c 'conda env create  --solver libmamba --dry-run --prefix "$(mktemp -d)" -f "{}"'

dry:
    snakemake -n --configfile config/config.yaml

# run .github/workflows/ci.yml locally in a container (gh act)
ci_local:
    gh act workflow_dispatch --rm -W .github/workflows/ci.yml

# full check: all tests, then the gh act CI workflow
ci: test ci_local

pre-commit:
    pre-commit run --all-files

pin-env: env
    snakedeploy pin-conda-envs workflow/envs/*.yaml

lint: dry config-validation
    snakemake --lint
    pre-commit run readme-no-local-paths --files README.md
    pre-commit run readme-url-check --files README.md
    snakefmt --check Snakefile
    snakefmt --check workflow/rules/

# validate config files against workflow/schemas/config.schema.yaml (static, no snakemake)
config-validation:
    uvx check-jsonschema --schemafile workflow/schemas/config.schema.yaml \
    config/config.yaml

fmt:
    snakefmt Snakefile
    snakefmt workflow/rules/

# regenerate workflow/rulegraph.svg
chore:
    #!/usr/bin/env bash
    set -euo pipefail
    PYTHONHASHSEED=0 snakemake --rulegraph --forceall | dot -Tsvg >workflow/rulegraph.svg
