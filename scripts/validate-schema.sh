#!/usr/bin/env bash
# PostgreSQL descartável via Podman rootless; nunca usa DATABASE_URL do host.
set -euo pipefail

if [[ "${1:-}" != "--inside" ]]; then
    root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
    image=docker.io/library/postgres@sha256:cd0e9518bda5f2ea667ff84d22795d089720c883f288e215d97ce57437e8ef37
    if [[ $# -ne 1 ]]; then
        echo "Uso: bash scripts/validate-schema.sh <diretorio-novo-de-evidencias>" >&2
        exit 2
    fi
    if [[ "$(podman info --format '{{.Host.Security.Rootless}}')" != true ]]; then
        echo "É necessário Podman rootless funcional." >&2
        exit 1
    fi
    mkdir -- "$1"
    output=$(cd -- "$1" && pwd)
    container_name="sales-coach-validate-$(date +%s)-$$"
    cleanup_container() {
        rc=$?
        trap - EXIT
        if [[ -s "$output/container.cid" ]]; then
            cid=$(cat "$output/container.cid")
            if podman container exists "$cid"; then
                podman rm -f -v "$cid" >/dev/null || rc=1
            fi
        fi
        # --rm pode remover também o cidfile; o nome único permite confirmar.
        if podman container exists "$container_name"; then
            echo "TEARDOWN_CONTAINER=FAIL" | tee -a "$output/execution.txt"
            rc=1
        else
            exists_rc=$?
            if [[ $exists_rc -eq 1 ]]; then
                echo "TEARDOWN_CONTAINER=OK" | tee -a "$output/execution.txt"
            else
                echo "TEARDOWN_CONTAINER=UNKNOWN" | tee -a "$output/execution.txt"
                rc=1
            fi
        fi
        exit "$rc"
    }
    trap cleanup_container EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    {
        date -u '+UTC=%Y-%m-%dT%H:%M:%SZ'
        podman --version
        echo "IMAGE=$image"
        echo "BASE=$(git -C "$root" rev-parse HEAD)"
        sha256sum "$root/scripts/validate-schema.sh"
        sha256sum "$root"/sql/{schema,verify,inspect,verify_gaps}.sql
        podman run --rm --name "$container_name" --cidfile "$output/container.cid" \
            --network none --user postgres --entrypoint bash \
            -v "$root/sql:/input:ro" \
            -v "$root/scripts/validate-schema.sh:/validate-schema.sh:ro" \
            "$image" /validate-schema.sh --inside
    } 2>&1 | tee "$output/execution.txt"
    exit 0
fi

# Este ramo só deve ser chamado pelo contentor criado acima.
work=$(mktemp -d /tmp/sales-coach-validation.XXXXXX)
cleanup_cluster() {
    rc=$?
    trap - EXIT
    if [[ $rc -ne 0 && -f "$work/server.txt" ]]; then
        cat "$work/server.txt"
    fi
    if [[ -f "$work/data/postmaster.pid" ]]; then
        pg_ctl -D "$work/data" -m fast -w stop || rc=1
    fi
    if [[ ! -f "$work/data/postmaster.pid" ]]; then
        rm -rf -- "$work"
        if [[ ! -e "$work" ]]; then
            echo "TEARDOWN_CLUSTER=OK"
        else
            rc=1
        fi
    else
        echo "TEARDOWN_CLUSTER=FAIL"
        rc=1
    fi
    exit "$rc"
}
trap cleanup_cluster EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
initdb -D "$work/data" --username=sales_coach_test \
    --auth-local=trust --auth-host=reject --encoding=UTF8 --locale=C
mkdir "$work/socket"
pg_ctl -D "$work/data" -l "$work/server.txt" \
    -o "-c listen_addresses='' -k $work/socket -p 55432" -w start
export PGHOST="$work/socket" PGPORT=55432 PGUSER=sales_coach_test
createdb sales_coach_test
export PGDATABASE=sales_coach_test
psql=(psql -X -A -v ON_ERROR_STOP=1)
version=$("${psql[@]}" -Atc 'SHOW server_version_num')
if [[ $version -lt 160000 ]]; then
    echo "PostgreSQL 16+ obrigatório; encontrado $version" >&2
    exit 1
fi
"${psql[@]}" -c 'SELECT version(), current_user, current_database();'
"${psql[@]}" -c 'SHOW listen_addresses;' -c 'SHOW port;'

echo "RUN=1"
"${psql[@]}" -f /input/schema.sql
"${psql[@]}" -f /input/verify.sql
"${psql[@]}" -f /input/inspect.sql > "$work/catalog-first.txt"
echo "CATALOG_BEGIN"
cat "$work/catalog-first.txt"
echo "CATALOG_END"
"${psql[@]}" -f /input/verify_gaps.sql

# A instalação única tem de recusar uma base já instalada.
if "${psql[@]}" -v VERBOSITY=verbose -f /input/schema.sql > "$work/reapply.txt" 2>&1; then
    echo "ERRO: reaplicação indevida do schema aceite" >&2
    exit 1
else
    rc=$?
    cat "$work/reapply.txt"
    [[ $rc -eq 3 ]]
    grep -q '42P06' "$work/reapply.txt"
    echo "REAPPLY=EXPECTED_FAILURE exit=$rc SQLSTATE=42P06"
fi

# Repetibilidade significa reinstalar numa base NOVA, não reaplicar o DDL.
dropdb sales_coach_test
createdb sales_coach_test
echo "RUN=2"
"${psql[@]}" -f /input/schema.sql
"${psql[@]}" -f /input/verify.sql
"${psql[@]}" -f /input/verify_gaps.sql
"${psql[@]}" -f /input/inspect.sql > "$work/catalog-second.txt"
cmp "$work/catalog-first.txt" "$work/catalog-second.txt"
echo "CATALOG_REPEAT=IDENTICAL"
echo "VALIDATION=PASS"
