# Pinned to the Node major in .nvmrc. Do not use `lts`: newer LTS majors no longer ship corepack.
ARG NODE_VERSION=22

# Create build stage. It runs on the native platform of the builder: the output is plain JavaScript that works on every
# platform, and the build hangs when it is emulated for arm64.
FROM --platform=$BUILDPLATFORM node:${NODE_VERSION} AS build

ARG APP_VERSION=latest

# Enable corepack and set Yarn as the package manager
RUN corepack enable && corepack prepare yarn@stable --activate

# Copy package.json and yarn.lock files to the working directory
COPY ./package.json /app/
COPY ./yarn.lock /app/
# Copy the rest of the application files to the working directory
COPY . ./app/

# Set the working directory inside the container
WORKDIR /app

# Set environment variable for build
ENV NODE_ENV=production \
    APP_VERSION=${APP_VERSION}

# Install dependencies
RUN yarn install

# Build the application
RUN yarn build

# Create a new stage for the production image
FROM node:${NODE_VERSION}-slim

ARG APP_VERSION

# Set the working directory inside the container
WORKDIR /app

# Copy the output from the build stage to the working directory
COPY --from=build /app/.output ./

# Settings (e.g. players hidden from Plex) are stored here, mount a volume to persist them
RUN mkdir -p /app/config

# Define environment variables
ENV NODE_ENV=production \
    APP_VERSION=${APP_VERSION}

# Expose the port the application will run on
EXPOSE 3000

# Expose UDP port for discovery requests from plex clients in the local network
EXPOSE 32412/udp

# Start the application
CMD ["node","/app/server/index.mjs"]
