
# syntax=docker/dockerfile:1-labs

FROM ubuntu:25.04 AS base

# Avoid interactive prompts during build
ARG DEBIAN_FRONTEND=noninteractive

# Update and upgrade, install all base dependencies in one layer
RUN apt update && apt upgrade -y && \
    apt install -y --no-install-recommends \
      apt-utils \
      dialog \
      ca-certificates \
      curl \
      gnupg \
      software-properties-common \
      wget \
      clang-19 \
      gcc-15 \
      g++-15 \
      libarchive-dev \
      libbrotli-dev \
      libcap-dev \
      libcli11-dev \
      libgmp-dev \
      libtbb-dev \
      libzstd-dev && \
    rm -rf /var/lib/apt/lists/*

# Copy build scripts
COPY scripts/ubuntu-build/ /opt

# Install custom dependencies/tools
RUN /opt/install-boost.sh && \
    /opt/install-tools.sh && \
    /opt/install-deps.sh


FROM base AS build_and_test

# Set working directory for clarity
WORKDIR /src

# Copy source code
COPY . /src

ARG CC
ARG CXX
ARG CMAKE_BUILD_TYPE

# Configure, build, and test
RUN CC=${CC:?} CXX=${CXX:?} CMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE:?} CFLAGS="-march=haswell" CXXFLAGS="-march=haswell" ASMFLAGS="-march=haswell" ./scripts/configure.sh
RUN ./scripts/build.sh
# security=insecure for tests which use io_uring
RUN --security=insecure CC=${CC:?} CXX=${CXX:?} CMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE:?} ./scripts/test.sh


FROM base AS build_and_test_vm

WORKDIR /src
COPY . /src

ARG CC
ARG CXX
ARG CMAKE_BUILD_TYPE
ARG SKIP_LLVM_TESTS
ARG TOOLCHAIN

RUN CC=${CC:?} CXX=${CXX:?} CMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE:?} CMAKE_TOOLCHAIN_FILE=category/core/toolchains/${TOOLCHAIN:?}.cmake ./scripts/configure.sh
RUN cmake build -DMONAD_COMPILER_TESTING=On -DMONAD_COMPILER_LLVM=On
RUN ./scripts/vm/build-tests.sh
RUN SKIP_LLVM_TESTS=${SKIP_LLVM_TESTS:?} ./scripts/vm/test.sh


FROM base AS code_quality

WORKDIR /src
COPY . /src

# Run code quality checks
RUN CMAKE_TOOLCHAIN_FILE=category/core/toolchains/gcc-avx2.cmake cmake -S . -B build           \
  -DMONAD_COMPILER_BENCHMARKS=On  \
  -DMONAD_COMPILER_LLVM=On        \
  -DMONAD_COMPILER_TESTING=On     \
  -DCMAKE_BUILD_TYPE=Debug        \
  -DCMAKE_C_COMPILER=clang-19     \
  -DCMAKE_CXX_COMPILER=clang++-19
RUN ./scripts/check-clang-tidy.sh


FROM base AS vm_fuzz

RUN apt update && apt install -y --no-install-recommends tmux && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . /src

RUN CMAKE_TOOLCHAIN_FILE=category/core/toolchains/gcc-avx2.cmake cmake -S . -B build \
  -GNinja \
  -DCMAKE_BUILD_TYPE=Release \
  -DMONAD_COMPILER_LLVM=Off \
  -DMONAD_COMPILER_TESTING=On \
  -DCMAKE_C_COMPILER=clang-19 \
  -DCMAKE_CXX_COMPILER=clang++-19
RUN cmake --build build -t monad-compiler-fuzzer
RUN ./scripts/vm/ci-fuzzer.sh
