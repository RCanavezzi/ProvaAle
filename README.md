
# Projeto: Deploy Condicional com Healthcheck

Este projeto implementa uma infraestrutura onde o serviço web (Nginx) aguarda condicionalmente o serviço de banco de dados (PostgreSQL) se tornar saudável (`healthy`) antes de iniciar.

## CLI de Operação (Subida e Monitoramento)

Para garantir que a stack suba corretamente sem erros de dependência, utilize os seguintes comandos no terminal, no mesmo diretório do arquivo `docker-compose.yml`:

### 1. Subir o ambiente em segundo plano (Detached Mode)
Execute o comando abaixo. Ele fará o *build* da imagem do Nginx com o *curl* e iniciará os serviços em segundo plano:
```bash
docker compose up -d --build
```
*Nota técnica:* Ao rodar este comando, você notará que o contêiner `web` ficará com o status de `Created` e aguardará até que o `db` saia do status `(health: starting)` para `(healthy)`. Somente depois disso o `web` mudará para `Started`.

### 2. Monitorar os logs em tempo real
Para acompanhar o que está acontecendo nos serviços simultaneamente (especialmente para ver a inicialização do banco), execute:
```bash
docker compose logs -f
```
*(Para sair da visualização dos logs, pressione `Ctrl + C`).*

---

## Evidências Containers
Após aguardar alguns segundos para a stack subir completamente, executei o comando para listar os contêineres ativos e conferir o status de saúde:
```bash
docker compose ps
```
**(O print com a saída deste comando está em anexo no e-mail: `evidencia_containers.png`)**
*Neste print, é possível validar que o serviço `db` consta como `(healthy)` e o serviço `web` consta como `Up`.*

---

## Evidências Comunicação
Para provar que os contêineres estão na mesma rede e se comunicam via resolução de nome (DNS interno), acessei o contêiner de aplicação e disparei pacotes contra o banco de dados:
```bash
docker compose exec web ping -c 4 db
```
**(O print com a saída deste comando está em anexo no e-mail: `evidencia_comunicacao.png`)**
*O print comprova a transmissão e o recebimento de pacotes (0% packet loss) entre o Nginx e o PostgreSQL.*

---

## Limpeza do Ambiente
Para encerrar a operação, parar os serviços e destruir contêineres, redes e volumes nomeados (para evitar cobranças e perda de espaço), utilize o script de limpeza criado na raiz do projeto:

1. Dê permissão de execução ao script (caso necessário):
```bash
chmod +x cleanup.sh
```
2. Execute o script:
```bash
./cleanup.sh
```

Alternativamente, o comando manual correspondente à limpeza total é:
```bash
docker compose down -v
```


## Respostas: Questões Teóricas

**1**
* **`interval`**: É o tempo de espera entre cada execução do teste de saúde (ex: a cada 10 segundos).
* **`timeout`**: É o tempo máximo que o comando de teste pode demorar para responder. Se o teste não retornar sucesso dentro desse tempo, contabiliza como falha.
* **`retries`**: É o número de falhas consecutivas permitidas antes que o Container Engine mude o status definitivo do contêiner para `unhealthy` (não saudável).
* **Como impede falhas:** O Container Engine utiliza essas métricas para classificar o contêiner no status `starting` durante o boot. Somente após o teste passar com sucesso, ele muda para `healthy`. Regras de roteamento (como Load Balancers) ou orquestração (como o `depends_on` configurado com `service_healthy`) só liberam o envio de requisições web ou a subida de serviços dependentes quando esse status `healthy` é alcançado, garantindo que ninguém acesse um sistema que ainda está carregando.

**2**
* **Justificativa:** Aplicações pesadas levam um tempo considerável para alocar memória, carregar dependências ou restaurar dados do disco antes de estarem prontas para responder a testes de saúde. O `start_period` serve como um "período de carência" (grace period) onde falhas no healthcheck não são contabilizadas para o limite de `retries`.
* **Consequência se ignorado:** Se ignorarmos essa diretiva, o Engine começará a testar o contêiner imediatamente. Em alta carga, a inicialização é ainda mais lenta; assim, o contêiner atingirá o limite de falhas (`retries`) antes mesmo de terminar o boot. O orquestrador o classificará como `unhealthy` e o matará/reiniciará repetidamente em um loop infinito, impedindo que a aplicação fique online.

**3**
* **`docker compose logs <nome-do-serviço>` (ou `docker logs`)**: Revela a saída padrão (stdout/stderr) dos processos internos. É fundamental para identificar erros de aplicação, como senhas de banco incorretas, falta de variáveis de ambiente ou exceções (stack traces) de código que impediram a subida.
* **`docker compose inspect <nome-do-serviço>` (ou `docker inspect`)**: Retorna um JSON com as configurações de baixo nível do contêiner. Durante uma falha, revela o "Exit Code" exato (ex: Erro 137 para falta de memória), os detalhes das últimas execuções e falhas do Healthcheck, e valida se os volumes e redes foram montados nos caminhos corretos.
* **`docker stats`**: Exibe o consumo de recursos (CPU, RAM, Network I/O) em tempo real. É crucial para diagnosticar se a falha de inicialização está ocorrendo por estrangulamento de infraestrutura, como um contêiner atingindo 100% do limite de sua memória e sendo morto pelo sistema operacional (OOM Killed).
```