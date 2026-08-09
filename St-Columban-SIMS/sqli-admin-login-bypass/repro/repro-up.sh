#!/usr/bin/env bash
# Bring up era-appropriate repro stack for St Columban SIMS (ext/mysql => PHP 5.6)
set -euo pipefail
cd "$(dirname "$0")"
export MSYS_NO_PATHCONV=1

docker network create columban-net 2>/dev/null || true
docker rm -f columban-mysql columban-web 2>/dev/null || true

docker run -d --name columban-mysql --network columban-net \
  -e MYSQL_ALLOW_EMPTY_PASSWORD=yes -e MYSQL_DATABASE=columbandb \
  mysql:5.7 >/dev/null

echo "waiting for mysql..."
for i in $(seq 1 60); do
  if docker exec columban-mysql mysqladmin ping -uroot --silent 2>/dev/null; then break; fi
  sleep 2
done

docker exec -i columban-mysql mysql -uroot columbandb < columbans/columbandb.sql
echo "db imported"

docker run -d --name columban-web --network columban-net -p 8080:80 \
  -v "$PWD/columbans:/var/www/html/columbans" php:5.6-apache >/dev/null

for i in $(seq 1 15); do
  if curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/columbans/admin/login.php | grep -q 200; then
    echo "web up: http://localhost:8080/columbans/"; exit 0
  fi
  sleep 2
done
echo "web failed to come up"; exit 1
