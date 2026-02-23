# K3s Microservices Orchestrator

This project demonstrates a robust, automated deployment of a microservices architecture using **K3s** (a lightweight Kubernetes distribution) on a multi-node cluster managed by **Vagrant**.

## Architecture Overview

### Kubernetes (K8s) Architecture
Kubernetes is an open-source container orchestration platform that automates the deployment, scaling, and management of containerized applications. Key components include:
- **Control Plane (Master):** Manages the cluster, schedules workloads, and maintains the desired state.
- **Worker Nodes (Agents):** Run the actual containerized applications (Pods).
- **Pods:** The smallest deployable units in K8s, which can contain one or more containers.
- **Services:** Provide stable networking for Pods.
- **HPA (Horizontal Pod Autoscaler):** Automatically scales the number of Pod replicas based on observed CPU utilization.

### What is K3s?
**K3s** is a highly available, certified Kubernetes distribution designed for production workloads in resource-constrained environments (Edge, IoT, CI, Development). It is:
- **Lightweight:** Packaged as a single binary (~100MB).
- **Efficient:** Optimized for low-memory usage by replacing heavy components (like etcd) with lighter alternatives (like SQLite) for smaller clusters.
- **Simple:** Includes everything you need to run Kubernetes (Helm controller, Local storage provider, Traefik ingress).

---

## Infrastructure & Setup

This project uses **Vagrant** to spin up two Ubuntu 24.04 Virtual Machines:
1.  **Master (192.168.56.10):** Runs the K3s Server (Control Plane).
2.  **Slave (192.168.56.11):** Runs the K3s Agent (Worker Node).

### Networking & Storage
- **Private Network:** A dedicated subnet (`192.168.56.0/24`) for inter-node communication.
- **Shared Folder:** `./k3s_share` is mounted to `/mnt/shared` on both VMs to securely exchange the K3s cluster token and kubeconfig.
- **Persistent Storage:** Uses K3s's built-in `local-path` storage class for database persistence.

---

## Getting Started

### Prerequisites
- [Vagrant](https://www.vagrantup.com/downloads)
- [VirtualBox](https://www.virtualbox.org/wiki/Downloads)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)

### Deployment Steps

The `orchestrator.sh` script automates the entire lifecycle:

1.  **Create the Infrastructure:**
    ```bash
    ./orchestrator.sh create
    ```
    This initializes the Vagrant VMs and installs K3s.

2.  **Start the Cluster & Deploy Apps:**
    ```bash
    ./orchestrator.sh start
    ```
    This copies the kubeconfig to your local machine (`~/.kube/config`) and applies all manifests in order:
    - **Secrets & ConfigMaps:** Base configurations.
    - **Databases:** PostgreSQL (Billing) and RabbitMQ.
    - **Applications:** API Gateway, Billing, and Inventory apps.
    - **Scaling:** HPA policies.

3.  **Manage the Infrastructure:**
    - `sudo ./orchestrator.sh stop`: Suspend the VMs.
    - `sudo ./orchestrator.sh resume`: Resume the VMs.

---

## Application Stack

| Service | Description | Type | Exposure |
| :--- | :--- | :--- | :--- |
| **API Gateway** | Entry point for the system, handles routing and RabbitMQ messaging. | Deployment | Nordpor (Port 30000) |
| **Billing App** | Processes billing information. | Deployment | ClusterIP |
| **Inventory App** | Manages product/item inventory. | Deployment | ClusterIP |
| **Billing Database**| PostgreSQL instance for billing data. | StatefulSet | ClusterIP |
| **RabbitMQ** | Message broker for asynchronous communication. | Deployment | ClusterIP |

### Auto-Scaling
The **API Gateway** and **Inventory App** are configured with **HPA**, which allows them to scale from **1 to 3 replicas** automatically when CPU utilization exceeds **60%**.

---

## Monitoring
Once started, you can monitor the cluster status using:
```bash
kubectl get nodes
kubectl get pods -A
kubectl get hpa
```
