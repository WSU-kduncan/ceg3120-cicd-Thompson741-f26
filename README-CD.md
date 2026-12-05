# Continuous Deployment

## Overview

The goal of this project is to have automatic deployments of updated Docker images to an AWS instance using Github webhooks.

Github actions builds and pushes the docker images to dockerhub, while a listener on the instance gets notifications and runs a script to update the container.

### Tools Used

- Github - Stores project files.
- Github actions - Builds and pushes docker images to dockerhub.
- Dockerhub - Stores docker images.
- AWS - Hosts the website and webhook listener.
- Docker: Runs the website in a container.
- Webhook - Gets and validates payloads from github.

![alt text](images/ThompsonCDDiagram.png)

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

![alt text](images/ThompsonCD1.png)

### 2. Docker Setup on EC2

I installed Docker and Git

- sudo dnf update -y

- sudo dnf install -y git docker

- sudo systemctl enable docker

- sudo systemctl start docker

- sudo usermod -aG docker ec2-user

- docker --version

- docker ps

![alt text](images/ThompsonCD2.png)

### 3. Testing on EC2 Instance

I pulled the latest DockerHub image

- docker pull jackthompson/ceg3120-cicd:latest

I started the container

- docker run -d --name ceg3120-web -p 80:80 --restart unless-stopped jackthompson/ceg3120-cicd:latest

The -it flags run a container interactively, while -d runs the container in the background. 

I recommend using -d after testing so that the website will continue to run after leaving SSH.

I verified the container was on using docker ps and going to website at http://52.203.144.160.

![alt text](images/ThompsonCD3.png)

### 4. Scripting Container Application Refresh

I made a bash script that pulls the latest dockerhub image, removes the old container, and starts a container using the new image.

I tested the script with

- docker ps

- ./CD.sh

- docker ps

The ID changes seeing script works.

![alt text](images/ThompsonCD4.png)

![alt text](images/ThompsonCD5.png)

[CD.sh](deployment/CD.sh)

## Part 2 - Listen

### 1. Configuring a Webhook Listener on EC2

I downloaded and installed it using

- cd /tmp

- curl -fLO https://github.com/adnanh/webhook/releases/latest/download/webhook-linux-amd64.tar.gz

- tar -xzf webhook-linux-amd64.tar.gz

- sudo install -m 755 webhook-linux-amd64/webhook /usr/local/bin/webhook

- webhook -version

I made hooks.json

The file tells webhook to run /home/ec2-user/CD.sh when a valid payload is received.

It validates X-Hub-Signature-256 header using a secret and checks the github actions workflow completed successfully.

I verified it loaded using

- webhook -hooks /etc/webhook/hooks.json -verbose -port 9000

It showed that the redeploy-webhook hook was listening on port 9000.

![alt text](images/ThompsonCD6.png)

I looked at webhook logs using

- sudo journalctl -u webhook -f

They showed when the payloads were received and if the trigger rules were right and if the deployment script ran.

docker ps was used to see the container id changed after a payload.

[hooks.json](deployment/hooks.json)

### 2. Configuring a Webhook Service on EC2

I created a service file webhook.service

The service runs webhook as ec2-user and loads the hooks.json file and listens on port 9000.

I started the service using

- sudo systemctl daemon-reload

- sudo systemctl enable webhook

- sudo systemctl start webhook

- sudo systemctl status webhook

I rebooted the instance and saw the service was still active.

![alt text](images/ThompsonCD7.png)

To see that the service was getting payloads and running the script I used

- sudo journalctl -u webhook -n 40 --no-pager

- docker ps

![alt text](images/ThompsonCD81.png)

![alt text](images/ThompsonCD82.png)

[webhook.service](deployment/webhook.service)

## Part 3 - Send a Payload

### 1. Configuring a GitHub Webhook

I went to the repo and selected settings, webhooks, add webhook.

I used the following

- Payload URL - http://52.203.144.160:9000/hooks/redeploy-webhook
- Content type - application/json
- Secret - the secret used in hooks.json.
- Event - workflow runs
- Active - enabled

I chose workflow_run event so it sends when an actions workflow changes status.

This event instead of push because a push could cause deployment script before actions finishes.

I saw successful delivery by looking at recent deliveries in the webhook settings.

I checked logs on the instance using

- sudo journalctl -u webhook -n 40 --no-pager

- docker ps

It uses a shared secret and the X-Hub-Signature-256 header for payloads from github.

I tested an unauthorized request using

- curl -i -X POST -H "Content-Type: application/json" -H "X-Hub-Signature-256: sha256=invalid" -d '{"action":"completed","workflow_run":{"conclusion":"success","name":"Docker Semantic Versioning"}}' http://52.203.144.160:9000/hooks/redeploy-webhook

The request gave a HTTP 500 error and the logs showed invalid payload signature.

![alt text](images/ThompsonCD9.png)

I chanhed the website and pushed a new tag

Github actions built and pushed the image to dockerhub. The webhook then triggered the script on my instance.

I saw the website updated and the container ID changed without me using the  script.

![alt text](images/ThompsonCD10.png)

![alt text](images/ThompsonCD11.png)

### 2. GitHub Webhooks vs. DockerHub Webhooks

Github webhooks send payloads when some events happen in a repo, like a push or a workflow run. For me deployment happens after the actions workflow completes fully.

Dockerhub webhooks send payloads when an image is pushed to a dockerhub repo.

Github webhooks use shared secrets and a signature to see that a payload is verified.

Dockerhub does not have a signature validation method for repository webhooks.

I used github webhooks because I can have the payload signature and check that the workflow completed before deploying the updated image.

## Resources 

- [Github API metadata](https://api.github.com/meta) - Used to for webhook IP ranges for security group.

- [adnanh/webhook](https://github.com/adnanh/webhook) - Used to download webhook on my instance.

- [Webhook hook examples](https://github.com/adnanh/webhook/blob/master/docs/Hook-Examples.md) - Used as a template for my hooks.json file.

- [Homelab webhook](https://nicholaswilde.io/homelab/tools/webhook/) - Used as a template for my webhook.service file.

- [Lucidchart](https://lucid.co/lucidchart) - Used for the diagram.


