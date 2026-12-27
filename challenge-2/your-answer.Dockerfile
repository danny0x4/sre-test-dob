# Challenge 2: web service image that serves index.html
FROM nginx:1.25-alpine

# Replace default page with the provided welcome page
COPY index.html /usr/share/nginx/html/index.html

# nginx listens on port 80 inside the container
EXPOSE 80
