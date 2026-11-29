# ==============================================================================
# network-labs - ponto unico de entrada para todos os laboratorios
# Uso: make <alvo> [LAB=routing/01-ospf-frr] [NODE=r1]
# ==============================================================================

.DEFAULT_GOAL := help

LAB ?= routing/01-ospf-frr
LAB_DIR := labs/$(LAB)
TOPO := $(LAB_DIR)/topo.clab.yml

# Nome do laboratorio lido diretamente do campo "name:" da topologia.
LAB_NAME := $(shell awk '/^name:/ { print $$2; exit }' $(TOPO) 2>/dev/null)
PREFIX := clab-$(LAB_NAME)

USER_ID := $(shell id -u)
GROUP_ID := $(shell id -g)

.PHONY: help list check-lab up redeploy down status cli test fix-perms

help: ## Lista os alvos disponiveis e mostra o laboratorio padrao
	@echo "network-labs - laboratorios de redes com Containerlab + FRR"
	@echo
	@echo "Laboratorio padrao: $(LAB)"
	@echo "Topologia:          $(TOPO)"
	@echo "Prefixo:            $(PREFIX)"
	@echo
	@echo "Alvos disponiveis:"
	@grep -hE '^[a-zA-Z][a-zA-Z0-9_-]*:.*## ' $(MAKEFILE_LIST) \
		| sort \
		| awk 'BEGIN { FS = ":.*## " } { printf "  %-12s %s\n", $$1, $$2 }'
	@echo
	@echo "Exemplo: make cli NODE=r1"

list: ## Lista os laboratorios no formato categoria/nome-do-lab
	@find labs -type f -name topo.clab.yml -printf '%h\n' 2>/dev/null \
		| sed 's#^labs/##' \
		| sort

check-lab: ## Valida se a topologia selecionada existe
	@if [ ! -f "$(TOPO)" ]; then \
		echo "ERRO: topologia nao encontrada: $(TOPO)" >&2; \
		echo "Dica: rode 'make list' para ver os laboratorios disponiveis." >&2; \
		exit 1; \
	fi
	@echo "Laboratorio: $(LAB)"
	@echo "Topologia:   $(TOPO)"
	@echo "Prefixo:     $(PREFIX)"

up: check-lab ## Sobe o laboratorio com containerlab deploy
	sudo containerlab deploy -t $(TOPO)

redeploy: check-lab ## Recria os containers da topologia selecionada
	sudo containerlab redeploy -t $(TOPO)

down: check-lab ## Destroi o laboratorio e remove artefatos de runtime
	sudo containerlab destroy -t $(TOPO) --cleanup

status: check-lab ## Mostra o estado dos nos do laboratorio
	sudo containerlab inspect -t $(TOPO)

cli: check-lab ## Abre vtysh, bash ou sh em NODE=<nome>
	@if [ -z "$(NODE)" ]; then \
		echo "ERRO: informe NODE=<nome> (ex.: make cli NODE=r1)" >&2; \
		exit 1; \
	fi
	@if sudo docker exec "$(PREFIX)-$(NODE)" command -v vtysh >/dev/null 2>&1; then \
		echo "Abrindo vtysh em $(PREFIX)-$(NODE)"; \
		sudo docker exec -it "$(PREFIX)-$(NODE)" vtysh; \
	elif sudo docker exec "$(PREFIX)-$(NODE)" command -v bash >/dev/null 2>&1; then \
		echo "Abrindo bash em $(PREFIX)-$(NODE)"; \
		sudo docker exec -it "$(PREFIX)-$(NODE)" bash; \
	else \
		echo "Abrindo sh em $(PREFIX)-$(NODE)"; \
		sudo docker exec -it "$(PREFIX)-$(NODE)" sh; \
	fi

test: check-lab ## Executa o script de validacao do laboratorio
	@if [ ! -f "$(LAB_DIR)/test.sh" ]; then \
		echo "ERRO: script de teste ausente: $(LAB_DIR)/test.sh" >&2; \
		exit 1; \
	fi
	@if [ ! -x "$(LAB_DIR)/test.sh" ]; then \
		echo "ERRO: $(LAB_DIR)/test.sh nao e executavel. Rode: chmod +x $(LAB_DIR)/test.sh" >&2; \
		exit 1; \
	fi
	$(LAB_DIR)/test.sh "$(PREFIX)"

fix-perms: check-lab ## Restaura o dono de configs ao usuario atual apos 'wr' no FRR
	@if [ ! -d "$(LAB_DIR)/configs" ]; then \
		echo "ERRO: diretorio nao encontrado: $(LAB_DIR)/configs" >&2; \
		exit 1; \
	fi
	sudo chown -R $(USER_ID):$(GROUP_ID) "$(LAB_DIR)/configs"
	@echo "Permissoes restauradas: $(LAB_DIR)/configs -> $(USER_ID):$(GROUP_ID)"
