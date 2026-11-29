#!/usr/bin/env bash
set -euo pipefail

# Uso: ./test.sh clab-ospf-frr
PREFIX="${1:-}"

if [[ -z "${PREFIX}" ]]; then
  echo "ERRO: informe o prefixo do laboratorio como primeiro argumento." >&2
  echo "Uso: $0 <prefixo>  (ex.: $0 clab-ospf-frr)" >&2
  exit 1
fi

R1="${PREFIX}-r1"
PC1="${PREFIX}-pc1"
NEIGHBOR="2.2.2.2"
MAX_TENTATIVAS=15
INTERVALO=2

echo "Prefixo do laboratorio: ${PREFIX}"
echo "Aguardando vizinho OSPF ${NEIGHBOR} atingir o estado Full em ${R1}..."

estado=""
for (( tentativa = 1; tentativa <= MAX_TENTATIVAS; tentativa++ )); do
  estado="$(sudo docker exec "${R1}" vtysh -c 'show ip ospf neighbor' 2>/dev/null \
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
  echo "Debug: sudo docker exec ${R1} vtysh -c 'show ip ospf neighbor'" >&2
  exit 1
fi

echo "Validando conectividade de ${PC1} para 10.0.2.10..."
if ! sudo docker exec "${PC1}" ping -c 4 10.0.2.10; then
  echo "FALHA: ping de ${PC1} para 10.0.2.10 nao obteve resposta." >&2
  exit 1
fi

echo "SUCESSO: OSPF Full e ping pc1 -> pc2 concluidos."
