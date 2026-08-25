# UGV rover maintenance

This repository resets and prepares the Waveshare course rovers. Ansible cleans
the Jetson and Docker supplies the shared ROS 2 Humble environment.

The clean workspace comes directly from
[IntelligentRoboticsLab/ugv_ws](https://github.com/IntelligentRoboticsLab/ugv_ws).
For reproducible restores it is pinned to
[commit `2c3d7e7`](https://github.com/IntelligentRoboticsLab/ugv_ws/commit/2c3d7e7c14bd6365cde3de23302212af574ff3e3).
There is no local workspace backup.

## Before connecting the robots

Install Ansible on a Linux or WSL computer. Check the hostnames and IP addresses
in `ansible/inventory`. Each rover also has its own `ros_domain_id` there. Add
`-k` to a command when SSH password authentication is needed and `-K` when the
rover asks for its sudo password.

The reset and Docker build need internet access on the rover for GitHub, Ubuntu,
ROS and Python packages.

## Prepare one rover

Run commands from the repository root and start with one rover.

The `init` inventory entry is only a temporary bootstrap connection for whichever
factory-reset rover is connected directly to the computer:

```ini
init ansible_host=192.168.50.5 ansible_user=jetson
```

If necessary, configure the initial Wi-Fi connection:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/init.yml \
  --limit initial -e "ssid=<wifi-name> psk=<wifi-password>" -k -K
```

This configures Wi-Fi, removes AccessPopup without waiting for the old
connection, and schedules a reboot. It deliberately does not assign a rover
number, machine name or ROS domain ID.

After the rover joins the normal Wi-Fi, give it a fixed address in the router
and add its permanent identity to the inventory. For example:

```ini
rover-14 ansible_host=<fixed-ip> ansible_user=jetson ros_domain_id=14
```

The Ubuntu machine name is set to the same permanent name: `rover-14`.

Set its hostname from the inventory:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/set_hostname.yml \
  --limit rover-14 -k -K
```

When all permanent inventory entries are ready and all rovers are powered on,
the same step can target the complete lab group:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/set_hostname.yml \
  --limit rovers_robolab -k -K
```

Inspect the Jetson, Docker, NVIDIA runtime and attached devices:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/preflight.yml \
  --limit rover-14 -k -K
```

Pay particular attention to the reported JetPack/L4T version. The Docker base
image must be compatible with the NVIDIA software installed on the rover. The
default can be changed in `ansible/group_vars/all.yml` or with
`-e docker_base_image=<image>`.

## Reset the student workspace

First run the safe audit. It only lists what would be removed:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/reset_rover.yml \
  --limit rover-01 -k -K
```

Review the list, then confirm the reset:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/reset_rover.yml \
  --limit rover-01 -e confirm_reset=RESET -k -K
```

The confirmed reset permanently deletes the previous `ugv_ws` and every
unexpected top-level folder shown by the audit. It validates the pinned Git
commit and tree before deletion, then installs that clean checkout. This is
intended to prevent new groups from recovering earlier student solutions. A
confirmed reset also reapplies the machine name from the inventory, so
`rover-14` remains `rover-14`. It also removes Waveshare's legacy
`docker-ugv-1` container and `custom-container` image so they cannot occupy SSH
port 23 or retain an older workspace.

## Deploy, build and verify

Build and deploy the Docker image. Choose a container root password:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/deploy_docker.yml \
  --limit rover-01 -e "docker_root_password=<password>" -k -K
```

This also creates `/home/jetson/ugv_rover_docker/.env` on the rover. Its
`ROS_DOMAIN_ID` comes from that rover's entry in `ansible/inventory`. Deployment
also removes the known legacy Waveshare container and image as a safety check.

Start the container and build `ugv_ws`:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/build_workspace.yml \
  --limit rover-01 -k -K
```

Run the checks again at any time:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/verify_rover.yml \
  --limit rover-01 -k -K
```

The inventory currently assigns the rover number as the ROS domain ID, for
example `rover-01` uses `1` and `rover-13` uses `13`. Valid IDs are 0 through
232.

After testing the steps separately, the complete destructive restore is:

```bash
ansible-playbook -i ansible/inventory ansible/playbooks/restore_rover.yml \
  --limit rover-01 -e confirm_restore=RESTORE \
  -e "docker_root_password=<password>" -k -K
```

Do not run the complete restore for the fleet until one rover has passed the
preflight, build and verification steps.

## Manual Docker use

On a rover with a clean `/home/jetson/ugv_ws`:

```bash
cd docker
sudo docker build --build-arg ROOT_PASSWORD=<password> -t ugv-rover-ros:humble .
printf 'ROS_DOMAIN_ID=42\n' > .env
docker compose up -d
docker compose exec ugv /usr/local/bin/build_workspace.sh
docker compose exec ugv /usr/local/bin/verify_rover.sh
```

The Compose mount maps `/home/jetson/ugv_ws` on the rover to
`/home/ws/ugv_ws` in the container. Connect over SSH with:

```bash
ssh -X -p 23 root@<rover-ip>
```

Stop it with `docker compose down`.
