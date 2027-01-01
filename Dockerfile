# syntax=docker/dockerfile:1

FROM lukemathwalker/cargo-chef:latest-rust-1.101.0@sha256:ef64b0d8a3e4f97cccb76f942ef86714d9296da97fd373a4b9b36acf5775e14d AS chef
ARG EXPECTED_RUST_VERSION=1.101.0
RUN test "$(rustc --version | cut -d ' ' -f 2)" = "$EXPECTED_RUST_VERSION"
WORKDIR /app

FROM chef AS planner
COPY Cargo.toml Cargo.lock ./
COPY src ./src
RUN cargo chef prepare --recipe-path recipe.json

FROM chef AS builder
COPY --from=planner /app/recipe.json ./
RUN --mount=type=cache,target=/usr/local/cargo/registry,sharing=locked \
    --mount=type=cache,target=/app/target,sharing=locked \
    cargo chef cook --release --locked --recipe-path recipe.json

COPY Cargo.toml Cargo.lock ./
COPY src ./src
RUN --mount=type=cache,target=/usr/local/cargo/registry,sharing=locked \
    --mount=type=cache,target=/app/target,sharing=locked \
    cargo build --release --locked --bin rust-bff && \
    cp target/release/rust-bff /bin/rust-bff

FROM gcr.io/distroless/cc-debian13:nonroot@sha256:147226966a55b5d45e282d5c504872f2b0abcc2ef2a3a7eba44f8e175f872bdd AS runtime
WORKDIR /app
COPY --from=builder /bin/rust-bff ./
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/app/rust-bff"]
