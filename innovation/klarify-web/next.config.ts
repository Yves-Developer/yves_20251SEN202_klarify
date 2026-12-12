import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // node-oracledb runs on the server only and is not bundled
  serverExternalPackages: ["oracledb"],
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
