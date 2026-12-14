# Build stage: compile a static Go binary.
FROM golang:1.27.3 AS build
WORKDIR /src
COPY main.go .
RUN CGO_ENABLED=0 GOOS=linux go build -o main main.go

# Final stage: only the static binary on a minimal base (~10MB instead of ~800MB).
FROM gcr.io/distroless/static-debian12
COPY --from=build /src/main /main
EXPOSE 4444
USER nonroot
ENTRYPOINT ["/main"]
