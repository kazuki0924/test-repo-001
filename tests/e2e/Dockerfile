FROM mcr.microsoft.com/playwright:v1.58.2-noble

WORKDIR /app

COPY package.json ./
RUN npm install

COPY playwright.config.ts ./
COPY specs ./specs

CMD ["npx", "playwright", "test"]
