# Layanan titik aman (C# / ASP.NET Core 8). Build konteks: ./safepoints
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY SafePoints.Api/SafePoints.Api.csproj SafePoints.Api/
RUN dotnet restore SafePoints.Api/SafePoints.Api.csproj
COPY SafePoints.Api/ SafePoints.Api/
RUN dotnet publish SafePoints.Api/SafePoints.Api.csproj -c Release -o /out --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:8.0
WORKDIR /app
COPY --from=build /out .
# Folder simpanan titik kumpul (volume); dimiliki user non-root.
RUN mkdir /data && chown app /data
# Tanpa root. Hanya dijangkau backend Node di jaringan compose; port tidak dipublikasikan.
USER app
ENV ASPNETCORE_URLS=http://+:5080 DOTNET_EnableDiagnostics=0 DATA_DIR=/data
EXPOSE 5080
ENTRYPOINT ["dotnet", "SafePoints.Api.dll"]
