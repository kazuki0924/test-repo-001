# Dev Containers

## Description

The following patterns categorize Dev Containers:
`<scope>-<variant>`

### Scope

The main use cases for that devcontainer.

- `devops`: Designed for platform engineering(e.g. developing terraform, k8s, ansible, bash scripts, GitHub Actions etc.)

### Variant

When you want to create variations per scope for different use cases.

- `sensible`: This is the recommended image for most users
- `slim`: Minimal setup for faster startup and lower resource usage
  - This image helps with testing and debugging lighter-weight devcontainers before testing the large size devcontainer when you experience trouble running any devcontainers

## Security considerations

The devcontainer runs as **root** with **privileged mode** enabled and the Docker socket mounted from the host. This configuration is required for Docker-in-Docker (DinD) workflows (e.g. building container images, running `act` for local GitHub Actions testing).

Be aware of the following implications:

- The container has full access to the host's Docker daemon via the mounted socket
- Privileged mode disables most container isolation features
- Any process inside the container can manage host Docker resources

**Alternatives for restricted environments:**

- Use rootless Docker or [Sysbox](https://github.com/nestybox/sysbox) runtime to avoid privileged mode
- Create a non-root user variant if DinD is not needed (set `DEVCONTAINER_USERNAME` and `DEVCONTAINER_HOME` accordingly)
- Remove the Docker socket mount from `compose.yml` if Docker access is not required

## Custom variants

You can create a git ignored directory to create your own custom devcontainer variant

`.devcontainer/devops-opinionated`, `.devcontainer/devops-personal`, etc.

`.gitignore` ref:

```text
.devcontainer/*opinionated**
.devcontainer/*personal**
```
