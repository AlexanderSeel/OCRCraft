import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Both corners contain navigation controls on small screens.
  devIndicators: false,
  serverExternalPackages: ["@duckdb/node-api", "@github/copilot-sdk"],
  outputFileTracingExcludes: {
    "/*": ["./data/**"],
  },
};

export default nextConfig;
