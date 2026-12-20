# Guia de Implantação em Servidor — FocusAdapt API

Este guia explica passo a passo como gerar o pacote compilado (caso esteja com o código-fonte) e subir o backend do **FocusAdapt** em um servidor (Linux ou Windows), incluindo banco de dados PostgreSQL, variáveis de ambiente e validação pós-deploy.

---

## 0. Gerando o pacote compilado (`.zip`) — opcional

> **Se você já recebeu o arquivo `focusadapt-api-release.zip` pronto, pule direto para a Seção 1.**

Para compilar o projeto a partir do repositório e gerar o pacote pronto para envio/implantação:

1. **Pré-requisitos na máquina de build:**
   - **Java 21 JDK** instalado (`java -version`);
   - Repositório clonado (o Maven Wrapper `./mvnw` já está incluído, não precisa instalar Maven manualmente).

2. Acesse a pasta do backend (`focus_adapt_api/`) e execute o script de empacotamento:

   - **Windows (PowerShell):**
     ```powershell
     .\package-release.ps1
     ```
     *(Se o PowerShell bloquear a execução de scripts, use `powershell -ExecutionPolicy Bypass -File .\package-release.ps1`.)*

   - **Linux / macOS:**
     ```bash
     chmod +x package-release.sh
     ./package-release.sh
     ```

3. O script compila o `.jar` executável (`mvnw clean package -DskipTests`), reúne todos os arquivos necessários (sem incluir `.env` com segredos) e gera o pacote em:
   ```text
   focus_adapt_api/dist/focusadapt-api-release.zip
   ```

---

## 1. Conteúdo do pacote compilado (`.zip`)

Ao descompactar `focusadapt-api-release.zip`, você terá os seguintes arquivos:

```text
focusadapt-api-release/
├── app.jar               # Aplicação Spring Boot compilada (Java 21)
├── badge-icons/          # Imagens PNG das conquistas/badges servidas pela API
├── .env.prod.example     # Modelo de variáveis de ambiente
├── compose.yaml          # Docker Compose pronto (PostgreSQL 16 + API com app.jar)
├── run-prod.sh           # Script para rodar direto com Java no Linux/macOS
├── run-prod.bat          # Script para rodar direto com Java no Windows
└── DEPLOY.md             # Este guia
```

---

## 2. Pré-requisitos

Escolha **uma** das duas formas de execução:

- **Opção A — Docker Compose (recomendada):**
  - Docker Engine + plugin `docker compose` (v2).
  - Não precisa instalar Java nem PostgreSQL manualmente no servidor.
- **Opção B — Execução direta (sem Docker):**
  - **Java 21** (JRE ou JDK — ex.: Eclipse Temurin 21).
  - **PostgreSQL 16** (ou 14+) instalado e acessível pelo servidor.

Além disso, em ambos os casos é necessário ter uma **chave da API Google Gemini** (`GEMINI_API_KEY`), obtida em https://aistudio.google.com/apikey.

---

## 3. Configuração das variáveis de ambiente (`.env`)

1. Extraia o arquivo ZIP no diretório desejado do servidor (por exemplo, `/opt/focusadapt` no Linux ou `C:\focusadapt` no Windows):

   - **Linux / macOS:**
     ```bash
     mkdir -p /opt/focusadapt
     unzip focusadapt-api-release.zip -d /opt/focusadapt
     cd /opt/focusadapt
     ```
   - **Windows (PowerShell):**
     ```powershell
     Expand-Archive -Path .\focusadapt-api-release.zip -DestinationPath C:\focusadapt
     cd C:\focusadapt
     ```

2. Crie o arquivo `.env` a partir do modelo:

   ```bash
   cp .env.prod.example .env
   ```

3. Gere uma chave secreta JWT em **Base64 com no mínimo 256 bits** (obrigatório — o sistema decodifica a chave como Base64):

   - **Linux / macOS / Git Bash:**
     ```bash
     openssl rand -base64 48
     ```
   - **Windows (PowerShell):**
     ```powershell
     [Convert]::ToBase64String((1..48 | ForEach-Object { Get-Random -Maximum 256 }))
     ```

4. Edite o arquivo `.env` e preencha os valores reais:

   | Variável | Obrigatória | Exemplo / Observação |
   | --- | :---: | --- |
   | `SPRING_PROFILES_ACTIVE` | Sim | `prod` |
   | `PORT` | Não | `8080` (padrão) |
   | `DB_HOST` | Sim | `postgres` (na **Opção A com Docker**) ou `localhost` / IP do banco (na **Opção B sem Docker**) |
   | `DB_PORT` | Não | `5432` (padrão) |
   | `DB_NAME` | Sim | `focusadapt` |
   | `DB_USER` | Sim | `focusadapt_user` |
   | `DB_PASSWORD` | Sim | Senha forte para o PostgreSQL |
   | `JWT_SECRET_KEY` | Sim | Saída do comando `openssl rand -base64 48` |
   | `GEMINI_API_KEY` | Sim | Chave da API do Google Gemini |
   | `BADGE_ICONS_PATH` | Não | `/app/badge-icons/` no Docker ou `./badge-icons/` fora do Docker |

---

## 4. Subindo o sistema

### Opção A: Via Docker Compose (mais simples)

O arquivo `compose.yaml` sobe automaticamente o **PostgreSQL 16** (com volume persistente) e a **FocusAdapt API** usando o `app.jar` já compilado.

1. Confira no `.env` se `DB_HOST=postgres` e `BADGE_ICONS_PATH=/app/badge-icons/`.
2. Suba os containers em segundo plano:

   ```bash
   docker compose up -d
   ```

3. Acompanhe os logs de inicialização:

   ```bash
   docker compose logs -f api
   ```

4. Comandos úteis do dia a dia:
   - Parar sem apagar o banco: `docker compose down`
   - Reiniciar apenas a API: `docker compose restart api`
   - Ver status dos containers: `docker compose ps`

---

### Opção B: Direto no servidor (Java 21 + PostgreSQL, sem Docker)

#### Passo B.1 — Criar o banco e usuário no PostgreSQL

Conecte no PostgreSQL como superusuário (`postgres`) e execute:

```sql
CREATE USER focusadapt_user WITH PASSWORD 'SUA_SENHA_FORTE_AQUI';
CREATE DATABASE focusadapt OWNER focusadapt_user;
GRANT ALL PRIVILEGES ON DATABASE focusadapt TO focusadapt_user;
```

#### Passo B.2 — Ajustar o `.env`

No `.env`, ajuste:

```dotenv
DB_HOST=localhost
BADGE_ICONS_PATH=./badge-icons/
```

#### Passo B.3 — Executar a API

- **Linux / macOS:**
  ```bash
  chmod +x run-prod.sh
  ./run-prod.sh
  ```
- **Windows:**
  ```cmd
  run-prod.bat
  ```

#### Passo B.4 — (Opcional) Rodar como serviço `systemd` no Linux

Para manter a API rodando em segundo plano e reiniciar automaticamente caso o servidor reinicie, crie `/etc/systemd/system/focusadapt-api.service`:

```ini
[Unit]
Description=FocusAdapt API
After=network.target postgresql.service

[Service]
Type=simple
WorkingDirectory=/opt/focusadapt
EnvironmentFile=/opt/focusadapt/.env
ExecStart=/usr/bin/java -XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+UseG1GC -jar /opt/focusadapt/app.jar
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
```

Ative e inicie o serviço:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now focusadapt-api
sudo journalctl -u focusadapt-api -f
```

---

## 5. Verificação pós-deploy

Com a API iniciada, valide os endpoints públicos (no **Windows PowerShell**, use `curl.exe` no lugar de `curl`, pois `curl` é um alias de `Invoke-WebRequest`):

1. **Saúde da aplicação (Health Check):**
   ```bash
   curl http://localhost:8080/api/actuator/health
   # Windows PowerShell: curl.exe http://localhost:8080/api/actuator/health
   ```
   Resposta esperada:
   ```json
   {"status":"UP"}
   ```

2. **Servimento dos ícones de badges:**
   ```bash
   curl -I http://localhost:8080/api/badge-icons/study-plan-1.png
   # Windows PowerShell: curl.exe -I http://localhost:8080/api/badge-icons/study-plan-1.png
   ```
   Resposta esperada: `HTTP/1.1 200` com `Content-Type: image/png`.

3. **Prefixo da API para o aplicativo mobile:**
   - Base URL: `http://<SEU_SERVIDOR>:8080/api/v1` (ou `https://<SEU_DOMINIO>/api/v1` atrás de um proxy reverso).
   - No perfil `prod`, o Swagger UI fica desabilitado por segurança.


---


## 6. (Referência) Subindo direto do código-fonte com Docker

Caso deseje compilar a imagem Docker e subir diretamente a partir do repositório Git (sem usar o ZIP da Seção 0):

```bash
cp .env.prod.example .env.prod
# edite .env.prod com as credenciais reais
docker compose --env-file .env.prod -f compose.prod.yaml up -d --build
```
