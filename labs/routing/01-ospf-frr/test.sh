#!/usr/bin/env bash
set -euo pipefail

# Uso: ./labs/routing/01-ospf-frr/test.sh clab-ospf-frr
PREFIX="${1:-}"

if [[ -z "${PREFIX}" ]]; then
  echo "ERRO: informe o prefixo do laboratorio como primeiro argumento." >&2
  echo "Uso: $0 <prefixo>  (ex.: $0 clab-ospf-frr)" >&2
  exit 1
fi

R1="${PREFIX}-r1"
R2="${PREFIX}-r2"
PC1="${PREFIX}-pc1"
NEIGHBOR="2.2.2.2"
MAX_TENTATIVAS=25
INTERVALO=2

echo "Prefixo do laboratorio: ${PREFIX}"
echo "1/3 Aguardando vizinho OSPF ${NEIGHBOR} atingir o estado Full em ${R1}..."

estado=""
for (( tentativa = 1; tentativa <= MAX_TENTATIVAS; tentativa++ )); do
  estado="$(docker exec "${R1}" vtysh -c 'show ip ospf neighbor' 2>/dev/null \
    | awk -v id="${NEIGHBOR}" '$1 == id { print $3 }' || true)"

  if [[ "${estado}" == Full* ]]; then
    echo "OSPF convergido: ${NEIGHBOR} -> ${estado} (tentativa ${tentativa}/${MAX_TENTATIVAS})"
    break
  fi

  echo "Aguardando OSPF... tentativa ${tentativa}/${MAX_TENTATIVAS} (estado: ${estado:-ausente})"
  sleep "${INTERVALO}"
done

if [[ "${estado}" != Full* ]]; then
  echo "FALHA: vizinho ${NEIGHBOR} nao atingiu o estado Full em ${MAX_TENTATIVAS} tentativas." >&2
  echo "Debug: docker exec ${R1} vtysh -c 'show ip ospf neighbor'" >&2
  exit 1
fi

echo "2/3 Aguardando instalacao das rotas OSPF na FIB do kernel (r1 e r2)..."

rotas_ok=0
rota_r1=""
rota_r2=""
for (( tentativa = 1; tentativa <= MAX_TENTATIVAS; tentativa++ )); do
  rota_r1="$(docker exec "${R1}" ip route 2>/dev/null | grep -E '^10\.0\.2\.0/24 ' || true)"
  rota_r2="$(docker exec "${R2}" ip route 2>/dev/null | grep -E '^10\.0\.1\.0/24 ' || true)"

  if [[ "${rota_r1}" == *"via 10.0.12.2"* && "${rota_r2}" == *"via 10.0.12.1"* ]]; then
    echo "Rotas instaladas na FIB (tentativa ${tentativa}/${MAX_TENTATIVAS}):"
    echo "  r1: ${rota_r1}"
    echo "  r2: ${rota_r2}"
    rotas_ok=1
    break
  fi

  echo "Aguardando FIB... tentativa ${tentativa}/${MAX_TENTATIVAS}"
  sleep "${INTERVALO}"
done

if [[ "${rotas_ok}" -ne 1 ]]; then
  echo "FALHA: rotas OSPF nao foram instaladas no kernel em ${MAX_TENTATIVAS} tentativas." >&2
  echo "  r1 (10.0.2.0/24): ${rota_r1:-ausente}" >&2
  echo "  r2 (10.0.1.0/24): ${rota_r2:-ausente}" >&2
  exit 1
fi

echo "3/3 Validando conectividade de ${PC1} para 10.0.2.10..."
if ! docker exec "${PC1}" ping -c 4 -W 2 10.0.2.10; then
  echo "FALHA: ping de ${PC1} para 10.0.2.10 nao obteve resposta." >&2
  exit 1
fi

echo "SUCESSO: OSPF Full, rotas na FIB e ping pc1 -> pc2 concluidos."