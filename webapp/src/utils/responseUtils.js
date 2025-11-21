//setting response headers to prevent caching
function setNoCacheHeaders(res) {
    res.set('Cache-Control', 'no-cache, no-store, must-revalidate');
    res.set('Pragma', 'no-cache');
    res.set('X-Content-Type-Options','nosniff');
  }
  //sends http response with the given status code
  function sendResponse(res, statusCode) {
    res.status(statusCode).send();
  }
  
  module.exports = { setNoCacheHeaders, sendResponse };
  