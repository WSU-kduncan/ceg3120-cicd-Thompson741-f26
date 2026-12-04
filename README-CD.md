Continuous Deployment

The goal of this project is to have automatic deployments of updated Docker images to an AWS instance using Github webhooks.

Github actions builds and pushes the docker images to dockerhub, while a listener on the instance gets notifications and runs a script to update the container.


