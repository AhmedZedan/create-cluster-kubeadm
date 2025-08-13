# Kubernetes apt repository setup (v1.33)

These instructions will help you install Kubernetes v1.33 components (`kubeadm`, `kubelet`, and `kubectl`) on a Debian/Ubuntu system.  
**Run these steps on all hosts.**

---

## 1. Update apt and install required packages

```bash
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl gpg
```

---

## 2. Add the Kubernetes signing key

```bash
sudo mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.33/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
```

> **Note:**  
> On Debian <12 or Ubuntu <22.04, `/etc/apt/keyrings` may not exist and should be created as shown above.

---

## 3. Add the Kubernetes apt repository

```bash
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.33/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list
```

---

## 4. Install Kubernetes components

```bash
sudo apt-get update
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl
```

---

## 5. (Optional) Enable the kubelet service

```bash
sudo systemctl enable --now kubelet
```

---

## 6. Prepare hosts for cluster creation

- **Install a container runtime** (e.g., containerd, CRI-O) on all hosts.
- **Configure network prerequisites**.

---

## 7. Enable IPv4 packet forwarding and kernel modules

Load and persist required kernel modules
```bash
# Persist across reboots
sudo tee /etc/modules-load.d/k8s.conf >/dev/null <<'EOF'
overlay
br_netfilter
EOF

# Load now
sudo modprobe overlay
sudo modprobe br_netfilter

# Confirm it's loaded
lsmod | grep br_netfilter || echo "br_netfilter not loaded"
```

Configure sysctls
```bash
sudo tee /etc/sysctl.d/k8s.conf >/dev/null <<'EOF'
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF

# Apply all sysctl configs
sudo sysctl --system
```

Verify:

```bash
sudo sysctl net.bridge.bridge-nf-call-iptables
sudo sysctl net.bridge.bridge-nf-call-ip6tables
sudo sysctl net.ipv4.ip_forward
```

---

## 8. Install containerd

```bash
sudo apt update
sudo apt install -y containerd
```

---

## 9. Check cgroup driver

```bash
ps -p 1
```

---

## 10. Configure the kubelet cgroup driver

> **Note:**  
> In v1.22 and later, if the user does not set the `cgroupDriver` field under `KubeletConfiguration`, kubeadm defaults it to `systemd`.

Example config:

```yaml
# kubeadm-config.yaml
kind: ClusterConfiguration
apiVersion: kubeadm.k8s.io/v1beta4
kubernetesVersion: v1.21.0
---
kind: KubeletConfiguration
apiVersion: kubelet.config.k8s.io/v1beta1
cgroupDriver: systemd
```

Initialize with config:

```bash
kubeadm init --config kubeadm-config.yaml
```

---

## 11. Configure the systemd cgroup driver for containerd

**Containerd versions 1.x:**

```
[plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc]
  ...
  [plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc.options]
    SystemdCgroup = true
```

**Containerd versions 2.x:**

```
[plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc]
  ...
  [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc.options]
    SystemdCgroup = true
```

Edit config:

```bash
sudo mkdir -p /etc/containerd
containerd config default | sed 's/SystemdCgroup = false/SystemdCgroup = true/' | sudo tee /etc/containerd/config.toml
```

Verify:

```bash
cat /etc/containerd/config.toml | grep -i SystemdCgroup
```

Restart containerd:

```bash
sudo systemctl start containerd
sudo systemctl enable containerd
```

---

## 12. Initialize your control-plane node

open port 6443

sudo ufw allow 6443/tcp

Example:

```bash
sudo kubeadm init \
  --pod-network-cidr=10.244.0.0/16 \
  --apiserver-advertise-address=172.31.30.12 --upload-certs\
  --control-plane-endpoint=172.31.30.12:6443 \
  --upload-certs
```

---

## 13. Post-init steps

Set up kubeconfig for your user:

```bash
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

If root:

```bash
export KUBECONFIG=/etc/kubernetes/admin.conf
```

---

## 14. Deploy a pod network (Flannel example)

```bash
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
```

If using a custom podCIDR, download and edit the manifest:

```bash
wget https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
# Edit kube-flannel.yml to match your podCIDR
```

---

## 15. Join additional nodes

Join control-plane nodes:

```bash
kubeadm join <control-plane-endpoint> --token <token> \
  --discovery-token-ca-cert-hash <hash> \
  --control-plane --certificate-key <key>
```

Join worker nodes:

```bash
kubeadm join <control-plane-endpoint> --token <token> \
  --discovery-token-ca-cert-hash <hash>
```

