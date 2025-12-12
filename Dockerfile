FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Install BCC tools and dependencies
RUN dnf install -y \
    bcc-tools \
    python3 \
    python3-pip \
    kernel-devel \
    kmod \
    xz \
    git \
    && dnf clean all

# Clone aws-imds-packet-analyzer repository
WORKDIR /opt
RUN git clone https://github.com/aws/aws-imds-packet-analyzer.git

# Set working directory
WORKDIR /opt/aws-imds-packet-analyzer

# Create log directory
RUN mkdir -p /var/log/imds

# Run the analyzer
CMD ["python3", "src/imds_snoop.py"]
