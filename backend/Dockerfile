# Use a lightweight Node.js 20 Alpine image
FROM node:20-alpine

# Set the working directory inside the container
WORKDIR /app

# Copy package.json and package-lock.json first to leverage Docker layer caching
COPY package*.json ./

# Install only production dependencies
RUN npm install --omit=dev

# Copy the rest of the backend source code
COPY . .

# Expose the port your Express app binds to
EXPOSE 8000

# Set default environment variables (these should be overridden in production/Railway)
ENV PORT=8000
ENV NODE_ENV=production

# Start the application natively
CMD ["npm", "start"]
