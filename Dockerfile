FROM node:22-bookworm-slim AS unpacked
WORKDIR /source
COPY Nexora-source.zip ./
RUN apt-get update && apt-get install -y --no-install-recommends unzip && unzip -q Nexora-source.zip && rm Nexora-source.zip && rm -rf /var/lib/apt/lists/*

FROM unpacked AS web
WORKDIR /source/src/Nexora.Web
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi
RUN npm run build

FROM mcr.microsoft.com/dotnet/sdk:10.0 AS backend
WORKDIR /source
COPY --from=unpacked /source/ ./
RUN dotnet publish src/Nexora.Api/Nexora.Api.csproj -c Release -o /out

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=backend /out ./
COPY --from=web /source/src/Nexora.Web/dist ./wwwroot
ENV ASPNETCORE_URLS=http://+:8080 \
    ASPNETCORE_ENVIRONMENT=Production \
    NEXORA_DB_PROVIDER=Postgres \
    NEXORA_STORAGE_PROVIDER=Postgres \
    NEXORA_COOKIE_SECURE=true
EXPOSE 8080
ENTRYPOINT ["dotnet","Nexora.Api.dll"]
