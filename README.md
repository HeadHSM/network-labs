# network-labs

Monorepo de laboratórios de redes e infraestrutura construído com **Containerlab**, **Docker**, **FRRouting (FRR)** e **GNU Make**. O objetivo é fornecer cenários reproduzíveis, versionados e prontos para demonstração em portfólio.

Cada laboratório vive em `labs/<domínio>/<número>-<nome>/` e é orquestrado por um único `Makefile` na raiz. O prefixo dos containers é sempre derivado do campo `name:` do `topo.clab.yml`, evitando nomes duplicados e hardcode.

## Catálogo de laboratórios

| Laboratório | Domínio | Protocolos / Stack | Nós | Status |
| --- | --- | --- | --- | --- |
| [01-ospf-frr](labs/routing/01-ospf-frr/README.md) | Routing | OSPFv2, FRR, Containerlab, Docker | r1, r2 (FRR); pc1, pc2 (Alpine) | Pronto |

## Pré-requisitos

- Linux com Docker Engine em execução e permissão via `sudo`;
- Containerlab (`containerlab version`) e GNU Make (`make --version`);
- Bash, `awk`, `grep` e `find` (python3 com PyYAML é útil para validar o YAML);
- Rede Docker livre para `172.30.30.0/24` e `3fff:172:30:30::/64`. O lab usa a rede dedicada `clab-mgmt` justamente para não colidir com as faixas já usadas pelo Docker (`172.17.0.0/16` a `172.21.0.0/16`).

Instalação do Containerlab, caso seja necessária:

```bash
curl -sL https://containerlab.dev/setup | sudo -E bash -s "all"
```

## Comandos do Makefile

Todos os comandos são executados na raiz do repositório. O laboratório padrão é `routing/01-ospf-frr`; use `LAB=<categoria>/<nome>` para selecionar outro.

| Comando | O que faz |
| --- | --- |
| `make help` | Lista os alvos com descrição e mostra o `LAB` padrão. |
| `make list` | Lista os labs que possuem `topo.clab.yml` no formato `categoria/nome-do-lab`. |
| `make check-lab` | Valida se a topologia selecionada existe antes de qualquer operação. |
| `make up LAB=routing/01-ospf-frr` | Sobe o lab com `sudo containerlab deploy`. |
| `make redeploy LAB=routing/01-ospf-frr` | Recria os containers da topologia selecionada. |
| `make status LAB=routing/01-ospf-frr` | Mostra o estado dos nós com `containerlab inspect`. |
| `make cli LAB=routing/01-ospf-frr NODE=r1` | Abre `vtysh`, `bash` ou `sh` no nó (detecção automática). |
| `make test LAB=routing/01-ospf-frr` | Executa o `test.sh` do lab passando o prefixo correto. |
| `make down LAB=routing/01-ospf-frr` | Destroi o lab e remove artefatos de runtime (`--cleanup`). |
| `make fix-perms LAB=routing/01-ospf-frr` | Restaura o dono de `configs/` ao usuário atual após um `wr` no FRR. |

Exemplos completos com o laboratório padrão:

```bash
# Descobrir o que existe
make help
make list

# Subir, inspecionar e acessar
make check-lab
make up
make status
make cli NODE=r1
make cli NODE=pc1

# Validacao automatizada
make test

# Salvar configuracao no FRR e normalizar permissoes no host
# dentro do vtysh: r1# wr
make fix-perms

# Encerrar
make down
```

Para um laboratório diferente do padrão, repita `LAB=...` em todos os comandos:

```bash
make up LAB=routing/01-ospf-frr
make cli LAB=routing/01-ospf-frr NODE=r2
make test LAB=routing/01-ospf-frr
make down LAB=routing/01-ospf-frr
```

O parâmetro `NODE` é usado apenas por `make cli`.

## Estrutura do repositório

```text
network-labs/
├── .gitignore
├── Makefile                       # unico ponto de entrada (help, list, up, down, cli, test, ...)
├── README.md
├── shared/
│   └── frr/
│       ├── daemons                 # modelo: zebra, ospfd, bgpd, bfdd, staticd
│       └── vtysh.conf              # service integrated-vtysh-config
└── labs/
    └── routing/
        └── 01-ospf-frr/
            ├── README.md
            ├── topo.clab.yml       # name: ospf-frr -> prefixo clab-ospf-frr
            ├── test.sh             # espera OSPF Full e valida ping pc1 -> pc2
            ├── docs/
            │   └── .gitkeep
            └── configs/
                ├── r1/
                │   ├── daemons
                │   ├── vtysh.conf
                │   └── frr.conf
                └── r2/
                    ├── daemons
                    ├── vtysh.conf
                    └── frr.conf
```

`shared/frr/` é o modelo comum de configuração. Cada nó FRR monta o seu diretório `configs/<nó>` em `/etc/frr`, mantendo tudo versionado e isolado por nó.

## Convenções

- O prefixo dos containers é sempre `clab-<name>`, com `<name>` lido de `topo.clab.yml`.
- Use `wr` dentro do `vtysh` para persistir mudanças. Como os arquivos vêm do host, o root do container pode alterar o dono deles; rode `make fix-perms` em seguida.
- Diretórios de runtime (`clab-*`), capturas (`*.pcap`, `*.pcapng`) e logs (`*.log`) são ignorados pelo Git.

## Licença

Uso livre para estudos e demonstração em portfólio.
