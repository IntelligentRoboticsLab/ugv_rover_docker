# UGV Rover maintenance

This repository contains the Docker and Ansible configuration used to maintain the course rovers.

## Docker

Run the Docker commands from the `docker` directory:

```bash
cd docker
```

Build the ROS 2 image:

```bash
sudo docker build -t custom-container .
```

Start the container and supply the ROS 2 domain ID for the student group:

```bash
ROS_DOMAIN_ID=42 docker compose up -d
```

Replace `42` with the group's domain ID. Devices that need to communicate with each other must use the same ID. Use a different ID to separate groups on the same network.

If Docker requires administrator privileges, use:

```bash
sudo ROS_DOMAIN_ID=42 docker compose up -d
```

Connect to the rover from another computer on the network:

```bash
ssh -X -p 23 root@<rover-ip>
```

Stop the container:

```bash
docker compose down
```

## Ansible

Run the Ansible commands from the repository root. The inventory describes the available rovers.

Initialize a rover's Wi-Fi connection:

```bash
ansible-playbook -i inventory playbooks/init.yml --limit initial -e "ssid=<wifi-name> psk=<wifi-password>" -K
```

Set rover hostnames using the names in the inventory:

```bash
ansible-playbook -i inventory playbooks/set_hostname.yml --limit rovers -K
```
