#!/bin/bash
set -e

# pull latest image
docker pull jackthompson/ceg3120-cicd:latest

# remove existing container
docker stop ceg3120-web
docker rm ceg3120-web

# start updated container
docker run -d --name ceg3120-web -p 80:80 --restart unless-stopped jackthompson/ceg3120-cicd:latest