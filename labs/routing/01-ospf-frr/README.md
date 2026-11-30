# 01-ospf-frr — OSPFv2 com FRRouting

## Objetivo

Montar um domínio OSPFv2 de área única (Area 0) com dois roteadores FRR (`r1`, `r2`) e dois hosts Alpine (`pc1`, `pc2`), validando a adjacência ponto a ponto, a instalação dinâmica das rotas no kernel e a conectividade fim a fim sem rotas estáticas nos roteadores.

O laboratório aplica boas práticas de portfólio: topologia declarativa, configuração versionada por nó, validação automatizada em três etapas e orquestração centralizada no `Makefile` da raiz.

## Topologia

```text
    [pc1] --(eth1)----(eth1)-- [r1] --(eth2)----(eth1)-- [r2] --(eth2)----(eth1)-- [pc2]
     Alpine                FRR                    FRR                    Alpine
     10.0.1.10      10.0.1.1 / 10.0.12.1   10.0.12.2 / 10.0.2.1      10.0.2.10
                         -- OSPF Area 0 (point-to-point) --

    Rede de gerencia (eth0 de todos os nos): clab-mgmt / 172.30.30.0/24
```

## Endereçamento IP

| Nó  | Interface   | IP                                           | Gateway / função                                              |
| --- | ----------- | -------------------------------------------- | ------------------------------------------------------------- |
| r1  | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo Containerlab) | gerência via `clab-mgmt`                                      |
| r1  | eth1        | 10.0.1.1/24                                  | gateway da rede do `pc1` (OSPF Area 0, `passive`)             |
| r1  | eth2        | 10.0.12.1/30                                 | link ponto a ponto com `r2` (OSPF Area 0, `point-to-point`)   |
| r2  | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo Containerlab) | gerência via `clab-mgmt`                                      |
| r2  | eth1        | 10.0.12.2/30                                 | link ponto a ponto com `r1` (OSPF Area 0, `point-to-point`)   |
| r2  | eth2        | 10.0.2.1/24                                  | gateway da rede do `pc2` (OSPF Area 0, `passive`)             |
| pc1 | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo Containerlab) | gerência via `clab-mgmt`                                      |
| pc1 | eth1        | 10.0.1.10/24                                 | rota `10.0.0.0/8 via 10.0.1.1` (default da `eth0` preservada) |
| pc2 | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo Containerlab) | gerência via `clab-mgmt`                                      |
| pc2 | eth1        | 10.0.2.10/24                                 | rota `10.0.0.0/8 via 10.0.2.1` (default da `eth0` preservada) |

## Configuração dos roteadores

- `r1`: `router-id 1.1.1.1`, `eth1 10.0.1.1/24` (`ip ospf area 0` + `ip ospf passive`) e `eth2 10.0.12.1/30` (`ip ospf area 0` + `ip ospf network point-to-point`).
- `r2`: `router-id 2.2.2.2`, `eth1 10.0.12.2/30` (`ip ospf area 0` + `ip ospf network point-to-point`) e `eth2 10.0.2.1/24` (`ip ospf area 0` + `ip ospf passive`).
- O modo `point-to-point` no link `/30` elimina a eleição desnecessária de DR/BDR e acelera a convergência para `Full/-`; `ip ospf passive` nas LANs evita o envio de Hellos para os hosts.
- Apenas os daemons necessários (`zebra`, `ospfd` e `staticd`) ficam habilitados em `daemons`, com `vtysh_enable=yes`. O `vtysh.conf` define `service integrated-vtysh-config`, consolidando o estado em `frr.conf`.
- Cada roteador monta o diretório completo `./configs/<no>:/etc/frr`, evitando o erro _Device or resource busy_ ao executar `wr` no FRR.

## Deploy, acesso e validação

Execute na raiz do repositório (o usuário deve pertencer ao grupo `docker` para os alvos `cli` e `test`):

```bash
# 1. Subir o laboratorio
make up LAB=routing/01-ospf-frr

# 2. Conferir o estado dos nos
make status LAB=routing/01-ospf-frr

# 3. Acessar o FRR de r1 (deteccao automatica: vtysh)
make cli LAB=routing/01-ospf-frr NODE=r1

# 4. Dentro do vtysh, verificar vizinhos, interfaces e rotas
show ip ospf neighbor
show ip ospf interface brief
show ip route

# 5. Persistir alteracoes, se houver
wr
exit

# 6. Apos 'wr', normalizar a propriedade dos arquivos no host
make fix-perms LAB=routing/01-ospf-frr

# 7. Validacao automatizada (OSPF Full/-, rotas na FIB e ping pc1 -> pc2)
make test LAB=routing/01-ospf-frr

# 8. Acessar um host e validar manualmente
make cli LAB=routing/01-ospf-frr NODE=pc1
ping -c 4 10.0.2.10

# 9. Encerrar e limpar
make down LAB=routing/01-ospf-frr
```

## Validação automatizada

`test.sh` recebe o prefixo `clab-ospf-frr`, calculado pelo `Makefile` a partir do campo `name` da topologia, e executa três verificações sequenciais:

1. **Plano de controle (OSPF):** consulta `show ip ospf neighbor` em `r1` a cada 2 segundos (até 50 segundos / 25 tentativas) até o vizinho `2.2.2.2` atingir o estado `Full/*` (`Full/-` no link ponto a ponto).
2. **Plano de dados (FIB):** aguarda a instalação efetiva das rotas OSPF na tabela do kernel de ambos os roteadores (`10.0.2.0/24 via 10.0.12.2` em `r1` e `10.0.1.0/24 via 10.0.12.1` em `r2`), eliminando condições de corrida entre o `ospfd` e o `zebra`.
3. **Conectividade fim a fim:** executa `ping -c 4 -W 2 10.0.2.10` a partir de `pc1`, falhando com código diferente de zero em caso de perda total.

Execução direta a partir da raiz do repositório (equivalente ao `make test`):

```bash
./labs/routing/01-ospf-frr/test.sh clab-ospf-frr
```
