module.exports = {
  apps: [
    {
      name: "sandpost",
      script: "index.js",
      cwd: "/home/devuser/manymail-sandbox",

      interpreter: "node",
      node_args: "-r dotenv/config",

      exec_mode: "fork",
      instances: 1,

      autorestart: true,
      watch: false,

      min_uptime: "1s",
      max_restarts: Number.MAX_SAFE_INTEGER,

      restart_delay: 0,
      exp_backoff_restart_delay: 0,

      kill_timeout: 1000,

      env: {
        NODE_ENV: "production"
      }
    }
  ]
};
