#!/bin/sh
set -e

BACK_PORT=${PORT:-8000}

echo "======================================================================"
echo " [VENUE INTELLIGENCE CORE] BACK-END API FASTAPI"
echo " -> Documentação Swagger: http://0.0.0.0:$BACK_PORT/docs"
echo " -> API Gateway: http://0.0.0.0:$BACK_PORT/api/v1/..."
echo "======================================================================"

exec uvicorn app.main:app --host 0.0.0.0 --port "$BACK_PORT"
