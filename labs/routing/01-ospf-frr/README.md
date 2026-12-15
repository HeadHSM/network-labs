# 01 - OSPF com FRR

Dois roteadores trocam as rotas de suas LANs por OSPFv2, e o pc1 alcança o pc2 sem rotas estáticas nos roteadores.

## Topologia

```text
pc1 ---------- r1 ---------- r2 ---------- pc2
  10.0.1.0/24    10.0.12.0/30   10.0.2.0/24
```

| Nó  | eth1         | eth2         | Router ID |
| --- | ------------ | ------------ | --------- |
| pc1 | 10.0.1.10/24 | -            | -         |
| r1  | 10.0.1.1/24  | 10.0.12.1/30 | 1.1.1.1   |
| r2  | 10.0.12.2/30 | 10.0.2.1/24  | 2.2.2.2   |
| pc2 | 10.0.2.10/24 | -            | -         |

Todos os roteadores estão na área 0. A `eth0` de cada nó é a rede de gerência do Containerlab.

## Como rodar

Na raiz do repositório:

```bash
make up LAB=routing/01-ospf-frr
make test LAB=routing/01-ospf-frr
make down LAB=routing/01-ospf-frr
```

## O que observar

Abra o r1 com `make cli LAB=routing/01-ospf-frr NODE=r1`:

- `show ip ospf neighbor`: o r2 deve estar em `Full/-`.
- `show ip route ospf`: a rede `10.0.2.0/24` chega via `10.0.12.2`.

No pc1, `ping 10.0.2.10` deve responder.

## Conceitos

- **Ponto a ponto:** com só dois roteadores no link, não há eleição de DR/BDR, e a convergência é mais rápida.
- **Interface passiva:** a LAN é anunciada, mas não envia Hello, pois não há roteador nela.
- **Bind do diretório inteiro:** `configs/<nó>` é montado em `/etc/frr` porque montar só o `frr.conf` causa _Device or resource busy_ ao salvar com `wr`.
- **Rota `10.0.0.0/8` nos PCs:** usada no lugar da default para preservar o acesso pela rede de gerência (`eth0`).
