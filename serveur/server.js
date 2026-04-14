const express = require('express');
const cors = require('cors');
const axios = require('axios');

const app = express();
const PORT = 3000;

app.use(cors());

// SAP BASE URL
const BASE_URL =
  'http://vm-prod-01.dqugz4bgvi2uzkerhsruzyhhgh.fx.internal.cloudapp.net:8800';

// MODELES
app.get('/api/modeles', async (req, res) => {
  try {
    const response = await axios.get(
      `${BASE_URL}/zs4track/zs4track_global/ZS4TRACK?sap-client=500&SECTION=MODELE`
    );
    res.json(response.data);
  } catch (error) {
    console.error(error.message);
    res.status(500).json({ error: 'Erreur MODELES' });
  }
});

// COMMANDES
app.get('/api/commandes', async (req, res) => {
  try {
    const response = await axios.get(
      `${BASE_URL}/zs4track/zs4track_global/ZS4TRACK?sap-client=500&SECTION=CMD`
    );
    res.json(response.data);
  } catch (error) {
    console.error(error.message);
    res.status(500).json({ error: 'Erreur COMMANDES' });
  }
});

// DETAIL COMMANDE
app.get('/api/detail/:id', async (req, res) => {
  try {
    const id = req.params.id;
    const response = await axios.get(
      `${BASE_URL}/zdata_cmd/ZCMD?sap-client=500&CMD=${id}`
    );
    res.json(response.data);
  } catch (error) {
    console.error(error.message);
    res.status(500).json({ error: 'Erreur DETAIL' });
  }
});

// HISTORIQUE COMMANDE
app.get('/api/historique/:id', async (req, res) => {
  try {
    const id = req.params.id;
    const response = await axios.get(
      `${BASE_URL}/zdata_cmd/ZCMD?sap-client=500&HISTORIQUE_CMD=${id}`
    );
    res.json(response.data);
  } catch (error) {
    console.error(error.message);
    res.status(500).json({ error: 'Erreur HISTORIQUE' });
  }
});

app.listen(PORT, () => {
  console.log(`Server running on http://localhost:${PORT}`);
});