FROM ghcr.io/immich-app/postgres:17-vectorchord0.4.3@sha256:79b95b795f0911e95ffa4d092a2162c4d81a984d5629bc8f786afe0bc0657671 AS extensions
FROM postgres:17.11-bookworm@sha256:665dc7b37ac52a17e298511414c21d23ffa4e6a6ef6225b3e5d59c7afb35e994

COPY --from=extensions /usr/lib/postgresql/17/lib/vector.so /usr/lib/postgresql/17/lib/vchord.so /usr/lib/postgresql/17/lib/
COPY --from=extensions /usr/share/postgresql/17/extension/vector* /usr/share/postgresql/17/extension/vchord* /usr/share/postgresql/17/extension/

COPY --from=extensions /var/postgresql-conf-tpl/postgresql.ssd.conf /etc/immich-postgresql.conf
RUN sed -i 's|##PGDATA|/var/lib/postgresql/data|g' /etc/immich-postgresql.conf

CMD ["postgres", "-c", "config_file=/etc/immich-postgresql.conf"]
HEALTHCHECK --interval=30s --start-period=60s CMD pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" && [ "$(psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Atc 'SELECT COALESCE(SUM(checksum_failures), 0) FROM pg_stat_database')" = 0 ]
