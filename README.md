# CEG3120 - CI/CD Project
Course work for CEG 3120 at Wright State University, Department of Computer Science and Engineering

## Project Overview

This repository has my CI and CD projects. These projects automate building docker images, sending them to dockerhub, and deploying new containers to an AWS instance.

## Repository Contents

- web-content/ - Website files.
- Dockerfile - Instructions for making docker image.
- .github/workflows/ - Github actions workflow config.
- deployment/ - Deployment script, webhook config, and service file.
- images/ - Project screenshots and proof.

## Continuous Integration - Project 6

[README-CI.md](README-CI.md)

Documents docker setup, github actions, dockerhub, automated image builds, and versioning.

## Continuous Deployment - Project 7

[README-CD.md](README-CD.md)

Documents AWS EC2 setup, docker deployment, automated container updates, github webhooks, and systemd service configuration.
