# =============================================================================
# Base Ubuntu 24.04 Image for OpenFOAM Development
# =============================================================================
# This image provides a clean Ubuntu 24.04 environment similar to a bare-metal
# installation, ready for manual OpenFOAM compilation and case execution.
# =============================================================================

FROM ubuntu:24.04

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Set timezone (can be changed as needed)
ENV TZ=Asia/Shanghai

# Set locale
ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8

# =============================================================================
# System Update and Essential Packages
# =============================================================================
# Note: software-properties-common is removed due to QEMU emulation issues
#       with python3-gi on arm64. You can install it manually on native arm64.
# =============================================================================

# First layer: Update and install base packages
RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
    locales \
    tzdata \
    ca-certificates \
    && \
    # Configure locale
    locale-gen en_US.UTF-8 && \
    update-locale LANG=en_US.UTF-8 && \
    # Configure timezone
    ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && \
    echo $TZ > /etc/timezone && \
    # Clean up
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Second layer: Install development and utility packages
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    # Essential utilities
    curl \
    wget \
    gnupg \
    apt-transport-https \
    # Basic development tools
    build-essential \
    git \
    # Editors
    vim \
    nano \
    # CLI utilities
    less \
    tree \
    htop \
    # Process and system monitoring
    procps \
    # Network utilities
    net-tools \
    iputils-ping \
    dnsutils \
    # Archive utilities
    zip \
    unzip \
    tar \
    gzip \
    bzip2 \
    xz-utils \
    # Shell utilities
    bash-completion \
    sudo \
    && \
    # Clean up
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# =============================================================================
# Create a non-root user (optional but recommended for development)
# =============================================================================
# Note: Ubuntu 24.04 has a default 'ubuntu' user with UID/GID 1000.
#       We remove it first, then create our 'foam' user.
# =============================================================================
ARG USERNAME=foam
ARG USER_UID=1000
ARG USER_GID=1000

RUN userdel -r ubuntu 2>/dev/null || true && \
    groupdel ubuntu 2>/dev/null || true && \
    groupadd --gid $USER_GID $USERNAME && \
    useradd --uid $USER_UID --gid $USER_GID -m -s /bin/bash $USERNAME && \
    echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/$USERNAME && \
    chmod 0440 /etc/sudoers.d/$USERNAME

# =============================================================================
# Copy OpenFOAM source packages to user home directory
# =============================================================================
COPY --chown=$USER_UID:$USER_GID OpenFOAM /home/$USERNAME/OpenFOAM

# =============================================================================
# Set up working directory
# =============================================================================
WORKDIR /home/$USERNAME

# Switch to non-root user
USER $USERNAME

# =============================================================================
# Default command
# =============================================================================
CMD ["/bin/bash"]
