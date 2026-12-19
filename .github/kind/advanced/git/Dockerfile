FROM alpine:3.22
RUN apk add --no-cache git git-daemon
USER 10001:10001
WORKDIR /tmp
CMD ["sh", "-ec", "tar xzf /src/git.tar.gz && exec git -c safe.directory=/tmp/kubecafe.git daemon --reuseaddr --export-all --base-path=/tmp --port=9418 /tmp/kubecafe.git"]
