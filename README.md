# network-labs

Laboratórios de redes com [Containerlab](https://containerlab.dev) e FRRouting, para estudo.

## Labs

| Lab                                               | Tema                             |
| ------------------------------------------------- | -------------------------------- |
| [01-ospf-frr](labs/routing/01-ospf-frr/README.md) | OSPFv2 entre dois roteadores FRR |

## Requisitos

- Linux com Docker (usuário no grupo `docker`) e GNU Make
- [Containerlab](https://containerlab.dev/install/)
- Rede `172.30.30.0/24` livre no Docker

## Uso

```bash
make up              # sobe o lab
make test            # valida
make cli NODE=r1     # abre o terminal do nó
make down            # destrói o lab
```

O padrão é o lab 01. Para outro, use `LAB=`, como em `make up LAB=routing/01-ospf-frr`. Veja todos os comandos com `make help`.

Depois de salvar com `wr` no FRR, rode `make fix-perms` para recuperar a posse dos arquivos em `configs/`.

## Licença

[MIT](LICENSE)
