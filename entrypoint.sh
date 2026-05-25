

set -e

# Support both unified DATABASE_CREDENTIALS (user:pass) and split parameters
DB_USER="${DATABASE_CREDENTIALS_USERNAME}"
DB_PASS="${DATABASE_CREDENTIALS_PASSWORD}"
DB_NAME="${DATABASE_DB:-${DATABASE_NAME:-easydb}}"

if [ -z "$DB_USER" ] && [ -n "$DATABASE_CREDENTIALS" ]; then
    DB_USER=$(echo "$DATABASE_CREDENTIALS" | cut -d: -f1)
    DB_PASS=$(echo "$DATABASE_CREDENTIALS" | cut -d: -f2)
fi

export DATABASE_CREDENTIALS_USERNAME="$DB_USER"
export DATABASE_CREDENTIALS_PASSWORD="$DB_PASS"
export DATABASE_DB="$DB_NAME"
export DATABASE_CREDENTIALS="${DB_USER}:${DB_PASS}"
export DATABASE_NAME="$DB_NAME"

if [ -n "$REDIS_URL" ]; then
    export REDIS_HOST=$(echo "$REDIS_URL" | cut -d: -f1)
    export REDIS_PORT=$(echo "$REDIS_URL" | cut -d: -f2)
fi

echo "========================================"
echo "  🚀 EasyDispatch Container Starting"
echo "  ENV         : ${ENV:-production}"
echo "  DB Host     : ${DATABASE_HOSTNAME}"
echo "  DB Name     : ${DATABASE_DB}"
echo "  Redis Host  : ${REDIS_HOST}"
echo "  Kafka       : ${KAFKA_BOOTSTRAP_SERVERS}"
echo "========================================"


echo ""
echo "⏳ Waiting for PostgreSQL at ${DATABASE_HOSTNAME}:${DATABASE_PORT:-5432}..."

RETRIES=0
MAX_RETRIES=30

until python -c "
import psycopg2, os, sys
try:
    conn = psycopg2.connect(
        host=os.environ['DATABASE_HOSTNAME'],
        port=int(os.environ.get('DATABASE_PORT', 5432)),
        dbname=os.environ['DATABASE_DB'],
        user=os.environ['DATABASE_CREDENTIALS_USERNAME'],
        password=os.environ['DATABASE_CREDENTIALS_PASSWORD'],
        connect_timeout=3
    )
    conn.close()
    sys.exit(0)
except Exception as e:
    print(f'  Not ready: {e}', flush=True)
    sys.exit(1)
" 2>&1; do
    RETRIES=$((RETRIES+1))
    if [ "$RETRIES" -ge "$MAX_RETRIES" ]; then
        echo "❌ PostgreSQL not available after $MAX_RETRIES attempts. Exiting."
        exit 1
    fi
    echo "  ⏳ Attempt $RETRIES/$MAX_RETRIES — retrying in 5s..."
    sleep 5
done

echo "✅ PostgreSQL is ready!"

echo ""
echo "🗄️  Initializing database schema..."
python -m dispatch.cli database init && echo "✅ Database initialized!" \
    || echo "⚠️  DB init skipped — may already be initialized"


echo ""
echo "🌐 Starting EasyDispatch on port 8000..."
exec python -m dispatch.cli server start --host 0.0.0.0 --port 8000 dispatch.main:app
