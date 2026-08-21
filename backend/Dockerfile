# Build and publish in one image, ship only the runtime.
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

# Restore first so a code-only change reuses the package layer.
COPY Directory.Build.props ./
COPY src/Giftbox.Domain/Giftbox.Domain.csproj src/Giftbox.Domain/
COPY src/Giftbox.Contracts/Giftbox.Contracts.csproj src/Giftbox.Contracts/
COPY src/Giftbox.Application/Giftbox.Application.csproj src/Giftbox.Application/
COPY src/Giftbox.Infrastructure/Giftbox.Infrastructure.csproj src/Giftbox.Infrastructure/
COPY src/Giftbox.Api/Giftbox.Api.csproj src/Giftbox.Api/
RUN dotnet restore src/Giftbox.Api/Giftbox.Api.csproj

COPY . .
RUN dotnet publish src/Giftbox.Api/Giftbox.Api.csproj -c Release -o /app/publish

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app

# The runtime image ships neither wget nor curl, so the HEALTHCHECK below has
# nothing to run without this.
RUN apt-get update     && apt-get install -y --no-install-recommends curl     && rm -rf /var/lib/apt/lists/*

COPY --from=build /app/publish .

# The media volume is mounted here. Creating it in the image with the right
# owner means Docker carries that ownership onto the fresh volume — otherwise
# the unprivileged process cannot write to its own storage.
RUN mkdir -p /data/media && chown -R $APP_UID:$APP_UID /data/media

# Runs unprivileged: a web process has no business being root. The .NET images
# already ship a non-root account for exactly this.
USER $APP_UID

ENV ASPNETCORE_URLS=http://+:8080
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
  CMD ["/bin/sh", "-c", "curl -fsS http://localhost:8080/health || exit 1"]

ENTRYPOINT ["dotnet", "Giftbox.Api.dll"]
