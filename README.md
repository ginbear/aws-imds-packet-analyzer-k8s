# AWS IMDS Packet Analyzer for Kubernetes

Kubernetes DaemonSet deployment for [aws-imds-packet-analyzer](https://github.com/aws/aws-imds-packet-analyzer).

This tool helps you identify IMDSv1 usage on EKS nodes, useful when migrating from Amazon Linux 2 to Amazon Linux 2023 or enforcing IMDSv2.

## Prerequisites

- EKS cluster (AL2 or AL2023 nodes)
- Docker (for building images)
- AWS CLI configured with ECR access

## Quick Start

### 1. Build and Push Docker Image

```bash
# Clone this repository
git clone https://github.com/ginbear/aws-imds-packet-analyzer-k8s.git
cd aws-imds-packet-analyzer-k8s

# Build and push to ECR (uses your default AWS credentials)
chmod +x build.sh
./build.sh
```

The script builds two images:
- `al2023` tag: For Amazon Linux 2023 nodes
- `al2` tag: For Amazon Linux 2 nodes

#### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `AWS_REGION` | `ap-northeast-1` | AWS region for ECR |
| `AWS_ACCOUNT_ID` | Auto-detected | Your AWS account ID |
| `IMAGE_NAME` | `aws-imds-packet-analyzer` | ECR repository name |
| `PLATFORM` | `linux/amd64` | Target platform (`linux/arm64` for Graviton) |

### 2. Deploy DaemonSet

```bash
# Copy example and customize
cp -r manifests/example manifests/my-cluster

# Edit kustomization.yaml to set your ECR image
vim manifests/my-cluster/kustomization.yaml

# Deploy
kubectl apply -k manifests/my-cluster
```

### 3. Verify Deployment

```bash
# Check DaemonSet status
kubectl get daemonset aws-imds-packet-analyzer

# Check pods
kubectl get pods -l app=aws-imds-packet-analyzer

# View logs
kubectl logs -l app=aws-imds-packet-analyzer --tail=100
```

## Viewing IMDS Access Logs

IMDS access logs are written to `/var/log/imds/imds-trace.log` on each node.

```bash
# View logs from a pod
kubectl exec -it <POD_NAME> -- cat /var/log/imds/imds-trace.log

# Or SSH to node
ssh <NODE> "sudo cat /var/log/imds/imds-trace.log"
```

## Security Considerations

This tool requires elevated privileges to run eBPF programs:

- `privileged: true` - Required for eBPF
- `hostNetwork: true` - To monitor network packets
- `hostPID: true` - To get process information
- `SYS_ADMIN`, `NET_ADMIN`, `BPF` capabilities

**Warning**: These permissions allow access to all network traffic on the node. Use only for investigation and remove promptly after analysis.

## Cleanup

```bash
kubectl delete -k manifests/my-cluster
```

## Troubleshooting

### Pod fails to start

1. Check kernel version (eBPF requires recent kernels):
   ```bash
   kubectl debug node/<NODE_NAME> -it --image=busybox -- uname -r
   ```

2. Check pod events:
   ```bash
   kubectl describe pod <POD_NAME>
   ```

### No logs generated

IMDS might not be accessed. Test with:
```bash
kubectl run test-imds --image=amazonlinux:2023 --rm -it -- \
  curl http://169.254.169.254/latest/meta-data/
```

## References

- [aws-imds-packet-analyzer](https://github.com/aws/aws-imds-packet-analyzer) - Original tool by AWS
- [IMDSv2 Migration Guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-instance-metadata-service.html)

## License

MIT License - See [LICENSE](LICENSE) for details.
