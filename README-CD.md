Continuous Deployment

The goal of this project is to have automatic deployments of updated Docker images to an AWS instance using Github webhooks.

Github actions builds and pushes the docker images to dockerhub, while a listener on the instance gets notifications and runs a script to update the container.


## Part 1 - Script a Refresh

### 1. EC2 Instance Details

I used my previous cf template but editied to make my instance.

- AMI: ami-03131b864b200af53
- OS: Amazon Linux 2023
- Instance Type: t2.medium
- CPU: 2 vCPUs
- RAM: 4 GB
- Volume Size: 30 GB gp3
- Elastic IP: 52.203.144.160

#### Security Group Configuration

- Port 22: Allow SSH my IP, Wright State, and the VPC.
- Port 80: Allows all to access website.
- Port 9000: Allows GitHub webhook IPs and my IP to access the listener.

### 2. Docker Setup on EC2

I installed Docker and Git

sudo dnf update -y

sudo dnf install -y git docker

sudo systemctl enable docker

sudo systemctl start docker

sudo usermod -aG docker ec2-user

docker --version

docker ps


### 3. Testing on EC2 Instance

I pulled the latest DockerHub image

docker pull jackthompson/ceg3120-cicd:latest

I started the container

docker run -d --name ceg3120-web -p 80:80 --restart unless-stopped jackthompson/ceg3120-cicd:latest

The -it flags run a container interactively, while -d runs the container in the background. 

I recommend using -d after testing so that the website will continue to run after leaving SSH.

I verified the container was on using docker ps and going to website at http://52.203.144.160.

### 4. Scripting Container Application Refresh

I made a bash script that pulls the latest dockerhub image, removes the old container, and starts a container using the new image.

I tested the script with

docker ps

./CD.sh

docker ps

The ID changes seeing script works.

[CD.sh](deployment/CD.sh)

## Part 2 - Listen

### 1. Configuring a Webhook Listener on EC2

I downloaded and installed it using

cd /tmp

curl -fLO https://github.com/adnanh/webhook/releases/latest/download/webhook-linux-amd64.tar.gz

tar -xzf webhook-linux-amd64.tar.gz

sudo install -m 755 webhook-linux-amd64/webhook /usr/local/bin/webhook

webhook -version

I made hooks.json

The file tells webhook to run /home/ec2-user/CD.sh when a valid payload is received.

It validates X-Hub-Signature-256 header using a secret and checks the github actions workflow completed successfully.

I verified it loaded using

webhook -hooks /etc/webhook/hooks.json -verbose -port 9000

It showed that the redeploy-webhook hook was listening on port 9000.

I looked at webhook logs using

sudo journalctl -u webhook -f

They showed when the payloads were received and if the trigger rules were right and if the deployment script ran.

docker ps was used to see the container id changed after a payload.

[hooks.json](deployment/hooks.json)

### 2. Configuring a Webhook Service on EC2

I created a service file webhook.service

The service runs webhook as ec2-user and loads the hooks.json file and listens on port 9000.

I started the service using

sudo systemctl daemon-reload

sudo systemctl enable webhook

sudo systemctl start webhook

sudo systemctl status webhook

I rebooted the instance and saw the service was still active.

To see that the service was getting payloads and running the script I used

sudo journalctl -u webhook -n 40 --no-pager

docker ps

[webhook.service](deployment/webhook.service)
