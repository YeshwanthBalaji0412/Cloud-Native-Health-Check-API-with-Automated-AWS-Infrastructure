
const express = require('express');
//importing supertest for API testing
const request = require('supertest');
const healthzRoute = require('../routes/healthzRoute.js');
const { sequelize, HealthCheck } = require('../models/healthz.js');

//initializing the application
const app = express();
app.use(express.json());
app.use('/healthz', healthzRoute);

describe('Healthz API Tests', () => {
  beforeAll(async () => {
    //Reset database before testing and automatically drop tables and create tables
    await sequelize.sync({ force: true });
  });

  afterAll(async () => {
    //closing database after testing
    await sequelize.close();
  });
  //testing 200 OK with GET method
  test('GET method [200 OK]', async () => {
    const response = await request(app).get('/healthz');
    expect(response.status).toBe(200);
    
    const record = await HealthCheck.findOne();
    expect(record).not.toBeNull();
  });

  //testing 405 Method Not Allowed with rest of the methods
  test('POST method [405 Method Not Allowed]', async () => {
    const response = await request(app).post('/healthz');
    expect(response.status).toBe(405);
  });
  
  test('PUT method [405 Method Not Allowed]', async () => {
    const response = await request(app).put('/healthz');
    expect(response.status).toBe(405);
  });

  test('DELETE method [405 Method Not Allowed]', async () => {
    const response = await request(app).delete('/healthz');
    expect(response.status).toBe(405);
  });

  test('OPTIONS method [405 Method Not Allowed]', async () => {
    const response = await request(app).options('/healthz');
    expect(response.status).toBe(405);
  });

  //testing 400 Bad Request GET method with body and query params
  test('GET method with query params [400 Bad Request]', async () => {
    const response = await request(app).get('/healthz?invalid=true');
    expect(response.status).toBe(400);
  });

  test('GET method with request body [400 Bad Request]', async () => {
    const response = await request(app).get('/healthz').send({ key: 'value' });
    expect(response.status).toBe(400);
  });

});