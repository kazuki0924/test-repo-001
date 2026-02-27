import CssBaseline from "@mui/material/CssBaseline";
import React from "react";
import ReactDom from "react-dom/client";
import App from "./App.tsx";

// biome-ignore lint/style/noNonNullAssertion: root element is guaranteed to exist in index.html
ReactDom.createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <CssBaseline />
    <App />
  </React.StrictMode>,
);
