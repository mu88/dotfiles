# check=skip=InvalidDefaultArgInFrom

# Packages a customized OpenCode server with developer tools and the profile from mu88/dotfiles.
ARG OPENCODE_BASE

# Install the shared skills once on the builder platform.
FROM --platform=${BUILDPLATFORM} ghcr.io/anomalyco/opencode:${OPENCODE_BASE} AS skills
RUN apk add --no-cache ca-certificates github-cli powershell
COPY Scripts/Install-SharedSkills.ps1 /tmp/Install-SharedSkills.ps1
RUN --mount=type=secret,id=github_token,env=GH_TOKEN,required=true \
    pwsh -NoProfile -NonInteractive -File /tmp/Install-SharedSkills.ps1 -Path /opt/opencode/skills \
    && mkdir -p /opt/opencode/licenses \
    && gh api -H 'Accept: application/vnd.github.raw+json' 'repos/github/gh-stack/contents/LICENSE?ref=main' > /opt/opencode/licenses/gh-stack.LICENSE \
    && gh api -H 'Accept: application/vnd.github.raw+json' 'repos/dotnet/skills/contents/LICENSE?ref=main' > /opt/opencode/licenses/dotnet-skills.LICENSE

FROM ghcr.io/anomalyco/opencode:${OPENCODE_BASE}

LABEL org.opencontainers.image.source="https://github.com/mu88/dotfiles"

# Install the tools, verify the RTK download, and check that each executable starts.
ARG OPENCODE_BASE
ARG RTK_VERSION
ARG GH_STACK_VERSION
RUN apk add --no-cache ca-certificates git github-cli powershell \
    && download_dir=$(mktemp -d) \
    && cd "$download_dir" \
    && archive="rtk-$(apk --print-arch)-unknown-linux-musl.tar.gz" \
    && release="https://github.com/rtk-ai/rtk/releases/download/${RTK_VERSION}" \
    && wget -q "${release}/${archive}" \
    && wget -q "${release}/checksums.txt" \
    && grep -F "  ${archive}" checksums.txt > rtk.sha256 \
    && sha256sum -c rtk.sha256 \
    && tar -xzf "$archive" rtk LICENSE LICENSE-ENGINE \
    && install -m 755 rtk /usr/local/bin/rtk \
    && install -Dm 644 LICENSE /opt/opencode/licenses/rtk.LICENSE \
    && install -Dm 644 LICENSE-ENGINE /opt/opencode/licenses/rtk.LICENSE-ENGINE \
    && cd / \
    && rm -r "$download_dir" \
    && gh extension install github/gh-stack --pin "$GH_STACK_VERSION" \
    && test "$(opencode --version)" = "opencode v${OPENCODE_BASE%%@*}" \
    && git --version \
    && gh --version \
    && pwsh --version \
    && rtk hook opencode --help

# Point OpenCode and RTK at the same profile; keep the npm cache writable on a read-only root.
ENV MU88_DOTFILES=/opt/dotfiles
ENV OPENCODE_CONFIG_DIR=${MU88_DOTFILES}/AI/OpenCode
ENV OPENCODE_CONFIG=${OPENCODE_CONFIG_DIR}/server-profile.json
ENV npm_config_cache=/tmp/opencode-npm

# Add server instructions and bundled skills; disable Binlog MCP without the .NET SDK.
ENV OPENCODE_CONFIG_CONTENT='{"instructions":["{env:OPENCODE_CONFIG_DIR}/server.instructions.md"],"skills":["/opt/opencode/skills"],"mcp":{"servers":{"binlog":{"type":"local","command":[],"disabled":true}}}}'
COPY AI/OpenCode/container/server.instructions.md ${OPENCODE_CONFIG_DIR}/server.instructions.md
COPY --from=skills /opt/opencode/skills/ /opt/opencode/skills/
COPY --from=skills /opt/opencode/licenses/ /opt/opencode/licenses/

# Keep repositories and worktrees under the workspace mount.
ENV LOCAL_DEV_DIR=/workspace
WORKDIR ${LOCAL_DEV_DIR}

# Apply the shared GitHub configuration only under the GitHub workspace.
COPY Git/.gitconfig-github ${MU88_DOTFILES}/Git/.gitconfig-github
RUN git config --system --add "includeIf.gitdir:${LOCAL_DEV_DIR}/GitHub/.path" "$MU88_DOTFILES/Git/.gitconfig-github"

# Preserve the relative paths of the server files from this checkout.
COPY AI/OpenCode/opencode.json ${OPENCODE_CONFIG}
COPY AI/Shared/ ${MU88_DOTFILES}/AI/Shared/
COPY AI/OpenCode/prompts/ ${OPENCODE_CONFIG_DIR}/prompts/
COPY AI/OpenCode/plugins/rtk/ ${OPENCODE_CONFIG_DIR}/plugins/rtk/
COPY AI/OpenCode/opencode-quota/settings.jsonc ${OPENCODE_CONFIG_DIR}/opencode-quota/
