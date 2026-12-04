{ config, pkgs }:
let
  secrets = config.age.secrets;
in
pkgs.writeShellApplication {
  name = "immich-compose";
  runtimeInputs = [ pkgs.docker-compose ];
  runtimeEnv = {
    COMPOSE_PROJECT_NAME = "immich";
    COMPOSE_FILE = "${./config}/docker-compose.yaml";
    COMPOSE_ENV_FILES = secrets.immich-database-env.path;
  };
  text = ''exec docker-compose "$@"'';
}
