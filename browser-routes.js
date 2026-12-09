// Set node to its exact name in your subscription and protocol to its type.
const accountRoutes = [
  { name: "chrome-secure-socks", port: 17897, node: "SECURE_ACCOUNT_NODE", protocol: "mieru" },
  { name: "chrome-account-1-socks", port: 17898, node: "ACCOUNT_1_NODE", protocol: "mieru" },
  { name: "chrome-account-2-socks", port: 17899, node: "ACCOUNT_2_NODE", protocol: "anytls" },
];

function main(config) {
  const nodes = Array.isArray(config.proxies) ? config.proxies : [];
  const listeners = Array.isArray(config.listeners) ? config.listeners : [];
  const managedNames = new Set(accountRoutes.map(route => route.name));
  const otherListeners = listeners.filter(listener => !managedNames.has(listener.name));

  config.listeners = otherListeners.concat(accountRoutes.map(route => {
    const nodeExists = nodes.some(node =>
      node && node.name === route.node && String(node.type).toLowerCase() === route.protocol
    );

    return {
      name: route.name,
      type: "socks",
      listen: "127.0.0.1",
      port: route.port,
      udp: false,
      proxy: nodeExists ? route.node : "REJECT",
    };
  }));

  return config;
}
