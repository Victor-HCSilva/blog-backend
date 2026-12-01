# Variáveis
PYTHON = python
MANAGE = src/manage.py
VENV_DIR = .venv
PIP = $(VENV_DIR)/bin/pip

# Para Windows, use:
# PYTHON = python
# MANAGE = src\manage.py
# VENV_DIR = .venv
# PIP = $(VENV_DIR)\Scripts\pip.exe

.PHONY: help install venv activate dev stop runserver makemigrations migrate createsuperuser test recommendation-test populate-publications delete-populated-publications collectstatic lint clean

SEED_USER_ID ?=

# Regra padrão: exibe ajuda se nenhum comando for especificado
help:
	@echo "Comandos Django comuns para o projeto:"
	@echo ""
	@echo "  make help             - Exibe esta mensagem de ajuda."
	@echo "  make install          - Instala as dependências (cria venv se não existir)."
	@echo "  make venv             - Cria o amb'iente virtual."
	@echo "  make activate         - Ativa o ambiente virtual (para uso manual)."
	@echo "  make dev              - Inicia API, interface e túnel ngrok."
	@echo "  make stop             - Derruba os containers do ambiente de desenvolvimento."
	@echo "  make runserver        - Inicia o servidor de desenvolvimento Django."
	@echo "  make makemigrations   - Cria novas migrações."
	@echo "  make migrate          - Aplica as migrações ao banco de dados."
	@echo "  make createsuperuser  - Cria um superusuário Django."
	@echo "  make test             - Executa os testes do projeto."
	@echo "  make recommendation-test - Executa o teste do motor de recomendação."
	@echo "  make populate-publications SEED_USER_ID=1 - Carrega publicações de exemplo no Docker."
	@echo "  make delete-populated-publications SEED_USER_ID=1 - Remove as publicações de exemplo."
	@echo "  make collectstatic    - Coleta arquivos estáticos."
	@echo "  make lint             - Executa um linter (ex: flake8, black)."
	@echo "  make clean            - Remove arquivos temporários e o ambiente virtual."

# Cria o ambiente virtual
venv:
	@echo "Criando ambiente virtual..."
	$(PYTHON) -m venv $(VENV_DIR)

# Ativa o ambiente virtual (para uso manual, não para ser usado diretamente dentro do make)
activate:
	@echo "Para ativar o ambiente virtual manualmente, use:"
	@echo "source $(VENV_DIR)/bin/activate (Linux/macOS)"
	@echo "$(VENV_DIR)\\Scripts\\activate (Windows)"

dev:
	@command -v ngrok >/dev/null || (echo "ngrok não encontrado; instale e configure o ngrok antes de executar make dev." && exit 1)
	docker compose -f .docker/docker-compose.yml up --build -d
	@echo "Aguardando a interface e a API ficarem prontas..."
	@attempt=0; until curl --fail --silent --output /dev/null http://127.0.0.1:6662/api/publications; do \
		attempt=$$((attempt + 1)); \
		if [ $$attempt -ge 60 ]; then echo "A interface/API não respondeu em 120 segundos."; exit 1; fi; \
		sleep 2; \
	done
	ngrok http 6662

stop:
	docker compose -f .docker/docker-compose.yml down

# Instala as dependências
install: venv
	@echo "Instalando dependências..."
	$(PIP) install -r requirements.txt

# Inicia o servidor de desenvolvimento
runserver:
	@echo "Iniciando servidor de desenvolvimento..."
	$(VENV_DIR)/bin/$(PYTHON) $(MANAGE) runserver

# Cria as migrações
makemigrations:
	@echo "Criando migrações..."
	$(VENV_DIR)/bin/$(PYTHON) $(MANAGE) makemigrations

# Aplica as migrações
migrate:
	@echo "Aplicando migrações..."
	$(VENV_DIR)/bin/$(PYTHON) $(MANAGE) migrate

# Cria um superusuário
createsuperuser:
	@echo "Criando superusuário..."
	$(VENV_DIR)/bin/$(PYTHON) $(MANAGE) createsuperuser

# Executa os testes
test:
	@echo "Executando testes..."
	$(VENV_DIR)/bin/$(PYTHON) $(MANAGE) test

recommendation-test:
	@echo "Testando recomendações para o perfil de usuário de exemplo..."
	PYTHONPATH=src $(VENV_DIR)/bin/$(PYTHON) -m engine_recommendation.test.test_recommendation

populate-publications:
	@test -n "$(SEED_USER_ID)" || (echo "Informe SEED_USER_ID com o id de um usuário existente." && exit 2)
	docker compose -f .docker/docker-compose.yml exec -T api python scripts/populate_publications.py --user-id $(SEED_USER_ID)

delete-populated-publications:
	@test -n "$(SEED_USER_ID)" || (echo "Informe SEED_USER_ID com o id do autor das publicações de exemplo." && exit 2)
	docker compose -f .docker/docker-compose.yml exec -T api python scripts/delete_populated_publications.py --user-id $(SEED_USER_ID)

# Coleta arquivos estáticos
collectstatic:
	@echo "Coletando arquivos estáticos..."
	$(VENV_DIR)/bin/$(PYTHON) $(MANAGE) collectstatic --noinput

# Executa um linter (ex: flake8) - Exemplo
lint:
	@echo "Executando linter (Flake8)..."
	$(VENV_DIR)/bin/flake8 src/

# Limpa arquivos temporários e o ambiente virtual
clean:
	@echo "Limpando arquivos temporários e ambiente virtual..."
	rm -rf $(VENV_DIR)
	find . -type f -name "*.pyc" -delete
	find . -type d -name "__pycache__" -delete
	find . -type d -name ".pytest_cache" -delete
	find . -type d -name ".mypy_cache" -delete
