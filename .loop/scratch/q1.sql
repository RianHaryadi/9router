select length(docker_compose_raw), length(docker_compose),
       position('fork.18' in docker_compose_raw) as raw_pos,
       position('fork.18' in docker_compose) as parsed_pos
from services where id=27;
