import CheckCircleIcon from "@mui/icons-material/CheckCircle";
import Alert from "@mui/material/Alert";
import Box from "@mui/material/Box";
import CircularProgress from "@mui/material/CircularProgress";
import List from "@mui/material/List";
import ListItem from "@mui/material/ListItem";
import ListItemText from "@mui/material/ListItemText";
import Typography from "@mui/material/Typography";
import { useEffect, useState } from "react";

interface HealthResponse {
  status: string;
  api: string;
  db: string;
  // biome-ignore lint/style/useNamingConvention: API response field name
  db_data: string[];
}

function App() {
  const [health, setHealth] = useState<HealthResponse | null>(null);
  const [error, setError] = useState(false);

  useEffect(() => {
    fetch("/api/health")
      .then((res) => {
        if (!res.ok) {
          throw new Error("response not ok");
        }
        return res.json();
      })
      .then((data: HealthResponse) => {
        setHealth(data);
      })
      .catch(() => {
        setError(true);
      });
  }, []);

  return (
    <Box
      display="flex"
      flexDirection="column"
      alignItems="center"
      justifyContent="center"
      minHeight="100vh"
      gap={2}
    >
      {error && <Alert severity="error">Error: could not reach API</Alert>}
      {!(error || health) && <CircularProgress />}
      {!error && health && (
        <Box
          display="flex"
          flexDirection="column"
          alignItems="center"
          gap={2}
        >
          <Box
            display="flex"
            alignItems="center"
            gap={1}
          >
            <CheckCircleIcon
              color="success"
              fontSize="large"
            />
            <Typography
              variant="h4"
              component="p"
            >
              api is {health.api}
            </Typography>
          </Box>
          <Typography
            variant="h5"
            component="p"
          >
            db data in hoge table:
          </Typography>
          <List>
            {health.db_data?.map((item) => (
              <ListItem key={item}>
                <ListItemText primary={item} />
              </ListItem>
            ))}
          </List>
        </Box>
      )}
    </Box>
  );
}

export default App;
