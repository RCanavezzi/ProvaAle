#!/bin/bash
echo "Iniciando Limpeza do Ambiente"

docker compose down -v

echo "Ambiente limpo com sucesso!"