# 01-ospf-frr — OSPFv2 com FRRouting

## Objetivo

Montar um domínio OSPF de área única (Area 0) com dois roteadores FRR (`r1`, `r2`) e dois hosts Alpine (`pc1`, `pc2`), validando que as rotas são aprendidas dinamicamente e que o tráfego entre as redes dos hosts é entregue sem rotas estáticas nos roteadores.

O laboratório também demonstra boas práticas de portfólio: topologia declarativa, configuração versionada por nó, validação automatizada e comandos de orquestração centralizados no `Makefile` da raiz.

## Topologia

```text
    [pc1] --(eth1)----(eth1)-- [r1] --(eth2)----(eth1)-- [r2] --(eth2)----(eth1)-- [pc2]
     Alpine                FRR                    FRR                    Alpine
     10.0.1.10      10.0.1.1 / 10.0.12.1   10.0.12.2 / 10.0.2.1      10.0.2.10
                              -- OSPF Area 0 --

    Rede de gerencia (eth0 de todos os nos): clab-mgmt / 172.30.30.0/24
```

Versão vetorial do diagrama: `docs/topology.svg` (referência pronta: `![Topologia do lab](docs/topology.svg)`). Exporte o SVG a partir deste diagrama antes de publicar o repositório — o diretório `docs/` já está versionado com `.gitkeep`.

## Endereçamento IP

| Nó | Interface | IP | Gateway / função |
| --- | --- | --- | --- |
| r1 | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo containerlab) | gerência via `clab-mgmt` |
| r1 | eth1 | 10.0.1.1/24 | gateway da rede do pc1 |
| r1 | eth2 | 10.0.12.1/30 | link ponto a ponto com r2 (OSPF Area 0) |
| r2 | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo containerlab) | gerência via `clab-mgmt` |
| r2 | eth1 | 10.0.12.2/30 | link ponto a ponto com r1 (OSPF Area 0) |
| r2 | eth2 | 10.0.2.1/24 | gateway da rede do pc2 |
| pc1 | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo containerlab) | gerência via `clab-mgmt` |
| pc1 | eth1 | 10.0.1.10/24 | rota `10.0.0.0/8 via 10.0.1.1` (default da eth0 preservada) |
| pc2 | eth0 (mgmt) | 172.30.30.0/24 (atribuído pelo containerlab) | gerência via `clab-mgmt` |
| pc2 | eth1 | 10.0.2.10/24 | rota `10.0.0.0/8 via 10.0.2.1` (default da eth0 preservada) |

## Configuração dos roteadores

- `r1`: `router-id 1.1.1.1`, `eth1 10.0.1.1/24`, `eth2 10.0.12.1/30`, ambas com `ip ospf area 0`.
- `r2`: `router-id 2.2.2.2`, `eth1 10.0.12.2/30`, `eth2 10.0.2.1/24`, ambas com `ip ospf area 0`.
- Os daemons `zebra`, `ospfd`, `bgpd`, `bfdd` e `staticd` estão habilitados; `vtysh.conf` usa `service integrated-vtysh-config`, de modo que todo o estado gravado vai para `frr.conf`.
- Cada nó monta `./configs/<no>:/etc/frr` (o diretório inteiro, e não arquivos isolados). Isso evita o erro *Device or resource busy* ao executar `wr` dentro do FRR.

## Deploy, acesso e validação

Execute na raiz do repositório:

```bash
# 1. Subir o laboratorio
make up LAB=routing/01-ospf-frr

# 2. Conferir o estado dos nos
make status LAB=routing/01-ospf-frr

# 3. Acessar o FRR de r1 (deteccao automatica: vtysh)
make cli LAB=routing/01-ospf-frr NODE=r1

# 4. Dentro do vtysh, verificar o vizinho e as rotas
show ip ospf neighbor
show ip route

# 5. Persistir alteracoes, se houver
wr
exit

# 6. Apos 'wr', normalizar a propriedade dos arquivos no host
make fix-perms LAB=routing/01-ospf-frr

# 7. Validacao automatizada (espera Full + ping pc1 -> 10.0.2.10)
make test LAB=routing/01-ospf-frr

# 8. Acessar um host e validar manualmente
make cli LAB=routing/01-ospf-frr NODE=pc1
ping -c 4 10.0.2.10

# 9. Encerrar e limpar
make down LAB=routing/01-ospf-frr
```

## Validação automatizada

`test.sh` recebe o prefixo `clab-ospf-frr`, calculado pelo `Makefile` a partir do campo `name` da topologia. O script:

1. consulta `show ip ospf neighbor` em `r1` a cada 2 segundos, por até 30 segundos;
2. considera sucesso quando `2.2.2.2` aparece com estado `Full/*`;
3. executa `ping -c 4 10.0.2.10` a partir de `pc1`, retornando código diferente de zero se não houver resposta.

Execução direta (equivalente ao `make test`):

```bash
./test.sh clab-ospf-frr
```
