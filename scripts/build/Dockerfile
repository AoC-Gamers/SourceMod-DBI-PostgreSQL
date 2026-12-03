FROM debian:bookworm-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e
RUN dpkg --add-architecture i386 && apt-get update && apt-get install -y --no-install-recommends g++-multilib make perl libssl-dev:i386 bzip2 binutils patch zip && rm -rf /var/lib/apt/lists/*
WORKDIR /src
