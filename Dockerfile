# The build runs once, on the platform of the builder. The result is static files.
FROM --platform=$BUILDPLATFORM docker.io/nixos/nix:2.36.1 AS build
WORKDIR /book
COPY . .
RUN nix --extra-experimental-features "nix-command flakes" develop path:. -c just build

FROM docker.io/joseluisq/static-web-server:2.44.4
COPY --from=build /book/build/public /public
ENV SERVER_PORT=8080 \
    SERVER_ROOT=/public
EXPOSE 8080
